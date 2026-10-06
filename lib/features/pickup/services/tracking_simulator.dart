import 'dart:async';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

// Layanan penentuan lokasi dan simulasi pergerakan armada penjemputan
class TrackingSimulator {
  TrackingSimulator._internal();

  static final TrackingSimulator instance = TrackingSimulator._internal();

  final Map<String, Timer> _activeTimers = {};
  final Set<String> _inProcessRequestIds = {};
  StreamSubscription<QuerySnapshot>? _globalSubscription;

  bool get isRunning => _activeTimers.isNotEmpty;
  bool isRunningFor(String reqId) => _activeTimers.containsKey(reqId);


  // Mendengarkan perubahan status penjemputan secara realtime untuk menjalankan simulasi kurir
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
        final wasInProcessDoc = data['was_in_process'] == true;

        if (status == 'in_process') {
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
          if (_activeTimers.containsKey(reqId)) {
            stop(requestId: reqId);
          }

          bool wasInProcess =
              wasInProcessDoc || _inProcessRequestIds.contains(reqId);

          if (!wasInProcess) {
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

          // Reward diproses terpisah oleh UI menggunakan ResiCoinActionsNotifier (resicoin_notifiers.dart)
        } else {
          if (_activeTimers.containsKey(reqId)) {
            stop(requestId: reqId);
          }
        }
      }
    });
  }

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

  // Simulasi perjalanan kurir dari TPS menuju lokasi penjemputan dan kembali
  Future<void> start({
    required String requestId,
    required LatLng destination,
    required LatLng origin,
    int totalSteps = 40,
    int intervalSeconds = 3,
  }) async {
    if (_activeTimers.containsKey(requestId)) return;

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

      if (step > totalSteps * 2) {
        timer?.cancel();
        _activeTimers.remove(requestId);
        try {
          final db = FirebaseFirestore.instance;
          final docRef = db.collection('pickup_requests').doc(requestId);

          final docSnap = await docRef.get();
          if (!docSnap.exists) return;

          final pickupData = docSnap.data()!;
          final currentStatus = pickupData['status'] as String?;

          if (currentStatus != 'in_process') return;

          debugPrint('[TrackingSimulator] Finishing $requestId');

          await db.runTransaction((tx) async {
            final Map<String, Object> pickupUpdates = {
              'status': 'finished',
              'updated_at': FieldValue.serverTimestamp(),
            };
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
        final t = step / totalSteps;
        point = _lerp(origin, destination, t);
      } else {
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

    tick(null);

    final timer = Timer.periodic(Duration(seconds: intervalSeconds), tick);
    _activeTimers[requestId] = timer;
  }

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

  // Mengambil data TPS terdekat berdasarkan jarak lokasi pengguna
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

  static LatLng _lerp(LatLng a, LatLng b, double t) => LatLng(
    a.latitude + (b.latitude - a.latitude) * t,
    a.longitude + (b.longitude - a.longitude) * t,
  );

  // Menghitung jarak antar koordinat dalam km menggunakan rumus Haversine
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
