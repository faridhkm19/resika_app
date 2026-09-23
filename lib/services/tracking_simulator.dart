import 'dart:async';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

// Layanan simulasi lokasi armada
class TrackingSimulator {
  TrackingSimulator._internal();

  // Instansi tunggal layanan
  static final TrackingSimulator instance = TrackingSimulator._internal();

  final Map<String, Timer> _activeTimers = {};
  final Set<String> _inProcessRequestIds = {};
  StreamSubscription<QuerySnapshot>? _globalSubscription;

  bool get isRunning => _activeTimers.isNotEmpty;
  bool isRunningFor(String reqId) => _activeTimers.containsKey(reqId);

  /// Hitung koin dari daftar jenis sampah
  static int calculatePickupCoins(Map<String, dynamic> pickupData) {
    int totalCoins = 0;
    final items = pickupData['waste_items'] as List<dynamic>? ?? [];
    for (final item in items) {
      if (item is Map) {
        final size = item['size'] as String?;
        if (size == 'Kecil' || size == 'Ringan') {
          totalCoins += 10;
        } else if (size == 'Sedang') {
          totalCoins += 20;
        } else if (size == 'Besar' || size == 'Berat') {
          totalCoins += 30;
        }
      }
    }
    if (totalCoins == 0) totalCoins = 20;
    return totalCoins;
  }

  /// Proses pemberian koin ResiCoin untuk penjemputan sampah
  /// (Hanya diberikan jika pesanan PERNAH masuk kondisi in_process / tracker)
  static Future<int> processPickupReward(
    String requestId, [
    Map<String, dynamic>? data,
  ]) async {
    final db = FirebaseFirestore.instance;
    final docRef = db.collection('pickup_requests').doc(requestId);

    Map<String, dynamic>? pickupData = data;
    pickupData ??= (await docRef.get()).data();
    if (pickupData == null) return 0;

    final status = pickupData['status'] as String? ?? '';
    final rewardsCredited = pickupData['rewards_credited'] == true;
    final wasInProcessDoc = pickupData['was_in_process'] == true ||
        instance._inProcessRequestIds.contains(requestId);
    final uid = pickupData['user_id'] as String?;

    final isDoneStatus =
        (status == 'finished' || status == 'success' || status == 'completed');

    if (isDoneStatus && !rewardsCredited && uid != null && uid.isNotEmpty) {
      // Verifikasi apakah pesanan pernah masuk kondisi in_process
      bool verifiedInProcess = wasInProcessDoc;
      if (!verifiedInProcess) {
        try {
          final logs = await docRef.collection('tracking_logs').limit(1).get();
          if (logs.docs.isNotEmpty) verifiedInProcess = true;
        } catch (_) {}
      }

      if (!verifiedInProcess) {
        debugPrint(
          '[TrackingSimulator] Skip reward req=$requestId — tidak pernah masuk kondisi in_process',
        );
        return 0;
      }

      final totalCoins = calculatePickupCoins(pickupData);

      int awarded = 0;
      try {
        await db.runTransaction((tx) async {
          final freshSnap = await tx.get(docRef);
          if (!freshSnap.exists) return;
          final freshData = freshSnap.data()!;
          if (freshData['rewards_credited'] == true) return;

          final userRef = db.collection('users').doc(uid);
          final userSnap = await tx.get(userRef);

          final Map<String, Object> pickupUpdates = {
            'rewards_credited': true,
            'updated_at': FieldValue.serverTimestamp(),
          };

          if (userSnap.exists && totalCoins > 0) {
            final currentBalance =
                (userSnap.data()?['resicoin_balance'] as num?)?.toInt() ?? 0;

            tx.update(userRef, {
              'resicoin_balance': currentBalance + totalCoins,
              'updated_at': FieldValue.serverTimestamp(),
            });

            tx.set(db.collection('resicoin_transactions').doc(), {
              'user_id': uid,
              'type': 'earn_pickup',
              'amount': totalCoins,
              'status': 'completed',
              'request_id': requestId,
              'created_at': FieldValue.serverTimestamp(),
            });

            awarded = totalCoins;
            debugPrint(
              '[TrackingSimulator] ✓ Reward $totalCoins koin dikreditkan ke $uid (req=$requestId)',
            );
          }

          tx.update(docRef, pickupUpdates);
        });
      } catch (e) {
        debugPrint(
          '[TrackingSimulator] Gagal memproses reward pickup $requestId: $e',
        );
      }
      return awarded;
    }
    return 0;
  }

  // Pantau status pesanan secara berkala
  void initGlobalListener() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      FirebaseAuth.instance.authStateChanges().listen((user) {
        if (user != null) {
          initGlobalListener();
        }
      });
      return;
    }

    if (_globalSubscription != null) return;

    _globalSubscription = FirebaseFirestore.instance
        .collection('pickup_requests')
        .where('user_id', isEqualTo: uid)
        .snapshots()
        .listen((snapshot) async {
      for (final doc in snapshot.docs) {
        final reqId = doc.id;
        final data = doc.data();
        final status = data['status'] as String? ?? '';
        final rewardsCredited = data['rewards_credited'] == true;
        final wasInProcessDoc = data['was_in_process'] == true;

        if (status == 'in_process') {
          // Tandai pesanan pernah masuk kondisi in_process (tracker) di memori & Firestore
          _inProcessRequestIds.add(reqId);
          if (!wasInProcessDoc) {
            try {
              FirebaseFirestore.instance
                  .collection('pickup_requests')
                  .doc(reqId)
                  .update({'was_in_process': true});
            } catch (e) {
              debugPrint('[TrackingSimulator] Gagal update was_in_process: $e');
            }
          }

          // Jalankan simulasi jika belum aktif
          if (!_activeTimers.containsKey(reqId)) {
            final rawGeo = data['pickup_location_geopoint'];
            final LatLng dest;
            if (rawGeo is GeoPoint) {
              dest = LatLng(rawGeo.latitude, rawGeo.longitude);
            } else {
              dest = const LatLng(-6.2088, 106.8456);
            }

            final tpsData = await findNearestTpsData(dest);
            final LatLng origin;
            if (tpsData != null && tpsData['location'] is GeoPoint) {
              final geo = tpsData['location'] as GeoPoint;
              origin = LatLng(geo.latitude, geo.longitude);
            } else {
              origin = LatLng(dest.latitude + 0.018, dest.longitude);
            }

            start(
              requestId: reqId,
              destination: dest,
              origin: origin,
              totalSteps: 40,
              intervalSeconds: 3,
            );
          }
        } else if (status == 'finished' ||
            status == 'success' ||
            status == 'completed') {
          // Hentikan timer jika masih berjalan
          if (_activeTimers.containsKey(reqId)) {
            stop(requestId: reqId);
          }

          // Cek apakah pesanan ini pernah masuk kondisi in_process
          bool wasInProcess =
              wasInProcessDoc || _inProcessRequestIds.contains(reqId);

          if (!wasInProcess) {
            // Periksa subcollection tracking_logs sebagai fallback
            try {
              final logs = await FirebaseFirestore.instance
                  .collection('pickup_requests')
                  .doc(reqId)
                  .collection('tracking_logs')
                  .limit(1)
                  .get();
              if (logs.docs.isNotEmpty) {
                wasInProcess = true;
                _inProcessRequestIds.add(reqId);
              }
            } catch (_) {}
          }

          // Hanya berikan reward jika pesanan PERNAH masuk kondisi in_process (tracker)
          if (wasInProcess && !rewardsCredited) {
            await processPickupReward(reqId, data);
          }
        } else {
          // Jika status batal/pending, hentikan timer jika ada
          if (_activeTimers.containsKey(reqId)) {
            stop(requestId: reqId);
          }
        }
      }
    });
  }

  // Memulai simulasi untuk request tertentu berdasarkan ID
  Future<void> startForRequest(String requestId) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('pickup_requests')
          .doc(requestId)
          .get();
          
      if (!doc.exists) return;
      final data = doc.data()!;
      
      final rawGeo = data['pickup_location_geopoint'];
      final LatLng dest;
      if (rawGeo is GeoPoint) {
        dest = LatLng(rawGeo.latitude, rawGeo.longitude);
      } else {
        dest = const LatLng(-6.2088, 106.8456);
      }

      final tpsData = await findNearestTpsData(dest);
      final LatLng origin;
      if (tpsData != null && tpsData['location'] is GeoPoint) {
        final geo = tpsData['location'] as GeoPoint;
        origin = LatLng(geo.latitude, geo.longitude);
      } else {
        origin = LatLng(dest.latitude + 0.018, dest.longitude);
      }

      start(
        requestId: requestId,
        destination: dest,
        origin: origin,
        totalSteps: 40,
        intervalSeconds: 3,
      );
    } catch (e) {
      debugPrint('[TrackingSimulator] Gagal startForRequest: $e');
    }
  }

  // Jalankan perjalanan kurir bolak balik
  Future<void> start({
    required String requestId,
    required LatLng destination,
    required LatLng origin,
    int totalSteps = 40,
    int intervalSeconds = 3,
  }) async {
    if (_activeTimers.containsKey(requestId)) return;

    // Lanjutkan dari posisi log terakhir
    int step = 1;
    try {
      final existingLogs = await FirebaseFirestore.instance
          .collection('pickup_requests')
          .doc(requestId)
          .collection('tracking_logs')
          .get();
      if (existingLogs.docs.isNotEmpty) {
        step = existingLogs.docs.length + 1;
      }
    } catch (_) {}

    Future<void> tick(Timer? timer) async {
      if (!_activeTimers.containsKey(requestId)) {
        timer?.cancel();
        return;
      }

      // Selesaikan pesanan saat kurir tiba kembali
      if (step > totalSteps * 2) {
        timer?.cancel();
        _activeTimers.remove(requestId);
        try {
          final db = FirebaseFirestore.instance;
          final docRef = db.collection('pickup_requests').doc(requestId);

          // Ambil data pesanan untuk proses reward
          final docSnap = await docRef.get();
          if (!docSnap.exists) return;

          final pickupData = docSnap.data()!;
          final currentStatus = pickupData['status'] as String?;

          // Cek status pesanan aktif
          if (currentStatus != 'in_process') return;

          final rewardsCredited = pickupData['rewards_credited'];
          final uid = pickupData['user_id'] as String?;

          // Hitung perolehan koin
          int totalCoins = 0;
          if (uid != null && rewardsCredited != true) {
            final items = pickupData['waste_items'] as List<dynamic>? ?? [];
            for (final item in items) {
              if (item is Map) {
                final size = item['size'] as String?;
                if (size == 'Kecil' || size == 'Ringan') {
                  totalCoins += 10;
                } else if (size == 'Sedang') {
                  totalCoins += 20;
                } else if (size == 'Besar' || size == 'Berat') {
                  totalCoins += 30;
                }
              }
            }
          }

          debugPrint(
            '[TrackingSimulator] Finishing $requestId — uid=$uid coins=$totalCoins',
          );

          // Proses transaksi database
          await db.runTransaction((tx) async {
            // Perbarui status pesanan menjadi selesai
            final Map<String, Object> pickupUpdates = {
              'status': 'finished',
              'updated_at': FieldValue.serverTimestamp(),
            };

            // Tambahkan koin jika belum dikreditkan
            if (uid != null && totalCoins > 0 && rewardsCredited != true) {
              final userRef = db.collection('users').doc(uid);
              final userSnap = await tx.get(userRef);

              if (userSnap.exists) {
                final currentBalance =
                    (userSnap.data()?['resicoin_balance'] as num?)?.toInt() ??
                    0;

                // Perbarui saldo koin pengguna
                tx.update(userRef, {
                  'resicoin_balance': currentBalance + totalCoins,
                  'updated_at': FieldValue.serverTimestamp(),
                });

                // Catat riwayat perolehan koin
                tx.set(db.collection('resicoin_transactions').doc(), {
                  'user_id': uid,
                  'type': 'earn_pickup',
                  'amount': totalCoins,
                  'status': 'completed',
                  'request_id': requestId,
                  'created_at': FieldValue.serverTimestamp(),
                });

                pickupUpdates['rewards_credited'] = true;
                debugPrint(
                  '[TrackingSimulator] ✓ Reward $totalCoins koin dikreditkan ke $uid',
                );
              }
            } else {
              // Tandai status pemberian reward
              pickupUpdates['rewards_credited'] = rewardsCredited ?? false;
            }

            tx.update(docRef, pickupUpdates);
          });
        } catch (e) {
          debugPrint(
            '[TrackingSimulator] Gagal finalisasi pesanan $requestId: $e',
          );
        }
        return;
      }

      LatLng point;
      final bool isReturning = step >= totalSteps;

      if (!isReturning) {
        // Rute perjalanan menuju lokasi penjemputan
        final t = step / totalSteps;
        point = _lerp(origin, destination, t);
      } else {
        // Rute perjalanan kembali ke lokasi awal
        final t = (step - totalSteps) / totalSteps;
        point = _lerp(destination, origin, t);
      }

      step++;

      try {
        await FirebaseFirestore.instance
            .collection('pickup_requests')
            .doc(requestId)
            .collection('tracking_logs')
            .add({
              'vehicle_geopoint': GeoPoint(point.latitude, point.longitude),
              'timestamp': Timestamp.now(),
              'status': isReturning ? 'returning' : 'picking_up',
            });
      } catch (e) {
        debugPrint('[TrackingSimulator] Push langkah $step gagal: $e');
      }
    }

    // Jalankan penandaan awal
    tick(null);

    // Atur interval pembaruan lokasi
    final timer = Timer.periodic(Duration(seconds: intervalSeconds), tick);
    _activeTimers[requestId] = timer;
  }

  // Hentikan penandaan lokasi
  void stop({String? requestId}) {
    if (requestId != null) {
      _activeTimers[requestId]?.cancel();
      _activeTimers.remove(requestId);
    } else {
      for (final timer in _activeTimers.values) {
        timer.cancel();
      }
      _activeTimers.clear();
    }
  }

  // Cari TPS terdekat dari posisi pengguna
  static Future<Map<String, dynamic>?> findNearestTpsData(
    LatLng userLocation,
  ) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('waste_banks')
          .get();

      if (snapshot.docs.isEmpty) return null;

      Map<String, dynamic>? nearestData;
      double nearestDist = double.infinity;

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final geoPoint = data['location'] as GeoPoint?;
        if (geoPoint == null) continue;

        final tpsLatLng = LatLng(geoPoint.latitude, geoPoint.longitude);
        final dist = haversineKm(userLocation, tpsLatLng);

        if (dist < nearestDist) {
          nearestDist = dist;
          nearestData = data;
        }
      }

      return nearestData;
    } catch (e) {
      debugPrint('[TrackingSimulator] Gagal query waste_banks: $e');
      return null;
    }
  }

  // Hitung titik tengah koordinat
  static LatLng _lerp(LatLng a, LatLng b, double t) => LatLng(
    a.latitude + (b.latitude - a.latitude) * t,
    a.longitude + (b.longitude - a.longitude) * t,
  );

  // Hitung jarak koordinat dengan rumus Haversine
  static double haversineKm(LatLng a, LatLng b) {
    const r = 6371.0;
    final dLat = _toRad(b.latitude - a.latitude);
    final dLon = _toRad(b.longitude - a.longitude);
    final h =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(_toRad(a.latitude)) *
            math.cos(_toRad(b.latitude)) *
            math.pow(math.sin(dLon / 2), 2);
    return 2 * r * math.asin(math.sqrt(h));
  }

  static double _toRad(double deg) => deg * math.pi / 180.0;
}
