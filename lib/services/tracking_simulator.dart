import 'dart:async';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

// Service simulasi pergerakan armada penjemputan dari TPS ke alamat pengguna
class TrackingSimulator {
  TrackingSimulator._internal();

  // Instance singleton untuk akses terpusat
  static final TrackingSimulator instance = TrackingSimulator._internal();

  final Map<String, Timer> _activeTimers = {};
  StreamSubscription<QuerySnapshot>? _globalSubscription;

  bool get isRunning => _activeTimers.isNotEmpty;
  bool isRunningFor(String reqId) => _activeTimers.containsKey(reqId);

  // Memantau pesanan in_process di background secara global
  void initGlobalListener() {
    if (_globalSubscription != null) return;
    _globalSubscription = FirebaseFirestore.instance
        .collection('pickup_requests')
        .where('status', isEqualTo: 'in_process')
        .snapshots()
        .listen((snapshot) async {
      // Hentikan simulasi untuk pesanan yang sudah selesai atau dibatalkan
      final activeInProcessIds = snapshot.docs.map((d) => d.id).toSet();
      final timersToStop = _activeTimers.keys.where((id) => !activeInProcessIds.contains(id)).toList();
      for (final id in timersToStop) {
        stop(requestId: id);
      }

      // Mulai simulasi untuk pesanan in_process baru
      for (final doc in snapshot.docs) {
        final reqId = doc.id;
        if (_activeTimers.containsKey(reqId)) continue;

        final data = doc.data();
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
    });
  }

  // Menjalankan simulasi pergerakan armada rute bolak-balik
  Future<void> start({
    required String requestId,
    required LatLng destination,
    required LatLng origin,
    int totalSteps      = 40,
    int intervalSeconds = 3,
  }) async {
    if (_activeTimers.containsKey(requestId)) return;

    // Lanjutkan dari posisi langkah log terakhir jika sudah ada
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

      // Selesaikan pesanan jika sudah kembali ke TPS
      if (step > totalSteps * 2) {
        timer?.cancel();
        _activeTimers.remove(requestId);
        try {
          final db = FirebaseFirestore.instance;
          final docRef = db.collection('pickup_requests').doc(requestId);

          // Baca dokumen pickup untuk validasi status dan ambil data reward
          final docSnap = await docRef.get();
          if (!docSnap.exists) return;

          final pickupData    = docSnap.data()!;
          final currentStatus = pickupData['status'] as String?;

          // Hanya proses jika masih in_process
          if (currentStatus != 'in_process') return;

          final rewardsCredited = pickupData['rewards_credited'];
          final uid             = pickupData['user_id'] as String?;

          // ── Hitung reward koin ────────────────────────────────────────────
          int totalCoins = 0;
          if (uid != null && rewardsCredited != true) {
            final items = pickupData['waste_items'] as List<dynamic>? ?? [];
            for (final item in items) {
              if (item is Map) {
                final size = item['size'] as String?;
                if (size == 'Kecil' || size == 'Ringan') totalCoins += 10;
                else if (size == 'Sedang')               totalCoins += 20;
                else if (size == 'Besar' || size == 'Berat') totalCoins += 30;
              }
            }
          }

          debugPrint('[TrackingSimulator] Finishing $requestId — uid=$uid coins=$totalCoins');

          // ── Jalankan Firestore transaction secara atomik ──────────────────
          await db.runTransaction((tx) async {
            // 1. Update status pickup ke finished + tandai reward
            final Map<String, Object> pickupUpdates = {
              'status'    : 'finished',
              'updated_at': FieldValue.serverTimestamp(),
            };

            // 2. Berikan reward hanya jika belum pernah dikreditkan
            if (uid != null && totalCoins > 0 && rewardsCredited != true) {
              final userRef  = db.collection('users').doc(uid);
              final userSnap = await tx.get(userRef);

              if (userSnap.exists) {
                final currentBalance =
                    (userSnap.data()?['resicoin_balance'] as num?)?.toInt() ?? 0;

                // Update saldo user
                tx.update(userRef, {
                  'resicoin_balance': currentBalance + totalCoins,
                  'updated_at'      : FieldValue.serverTimestamp(),
                });

                // Catat transaksi earn_pickup
                tx.set(db.collection('resicoin_transactions').doc(), {
                  'user_id'   : uid,
                  'type'      : 'earn_pickup',
                  'amount'    : totalCoins,
                  'status'    : 'completed',
                  'request_id': requestId,
                  'created_at': FieldValue.serverTimestamp(),
                });

                pickupUpdates['rewards_credited'] = true;
                debugPrint('[TrackingSimulator] ✓ Reward $totalCoins koin dikreditkan ke $uid');
              }
            } else {
              // Jika tidak ada reward, tetap tandai sebagai tidak perlu diproses ulang
              pickupUpdates['rewards_credited'] = rewardsCredited ?? false;
            }

            tx.update(docRef, pickupUpdates);
          });

        } catch (e) {
          debugPrint('[TrackingSimulator] Gagal finalisasi pesanan $requestId: $e');
        }
        return;
      }

      LatLng point;
      final bool isReturning = step >= totalSteps;
      
      if (!isReturning) {
        // Rute berangkat dari TPS menuju lokasi penjemputan
        final t = step / totalSteps;
        point = _lerp(origin, destination, t);
      } else {
        // Rute kembali dari lokasi penjemputan menuju TPS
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
          'timestamp':        Timestamp.now(),
          'status':           isReturning ? 'returning' : 'picking_up',
        });
      } catch (e) {
        debugPrint('[TrackingSimulator] Push langkah $step gagal: $e');
      }
    }

    // Jalankan langkah awal langsung
    tick(null);

    // Jadwalkan langkah berikutnya secara berkala
    final timer = Timer.periodic(Duration(seconds: intervalSeconds), tick);
    _activeTimers[requestId] = timer;
  }

  // Menghentikan timer simulasi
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

  // Mencari TPS terdekat dari koordinat pengguna
  static Future<Map<String, dynamic>?> findNearestTpsData(LatLng userLocation) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('waste_banks')
          .get();

      if (snapshot.docs.isEmpty) return null;

      Map<String, dynamic>? nearestData;
      double  nearestDist = double.infinity;

      for (final doc in snapshot.docs) {
        final data     = doc.data();
        final geoPoint = data['location'] as GeoPoint?;
        if (geoPoint == null) continue;

        final tpsLatLng = LatLng(geoPoint.latitude, geoPoint.longitude);
        final dist      = haversineKm(userLocation, tpsLatLng);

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

  // Interpolasi linier dua titik koordinat
  static LatLng _lerp(LatLng a, LatLng b, double t) => LatLng(
        a.latitude  + (b.latitude  - a.latitude)  * t,
        a.longitude + (b.longitude - a.longitude) * t,
      );

  // Menghitung jarak antara dua koordinat menggunakan rumus Haversine (km)
  static double haversineKm(LatLng a, LatLng b) {
    const r    = 6371.0;
    final dLat = _toRad(b.latitude  - a.latitude);
    final dLon = _toRad(b.longitude - a.longitude);
    final h    = math.pow(math.sin(dLat / 2), 2) +
        math.cos(_toRad(a.latitude)) *
            math.cos(_toRad(b.latitude)) *
            math.pow(math.sin(dLon / 2), 2);
    return 2 * r * math.asin(math.sqrt(h));
  }

  static double _toRad(double deg) => deg * math.pi / 180.0;
}
