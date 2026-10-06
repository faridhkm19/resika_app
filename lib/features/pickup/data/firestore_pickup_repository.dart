import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/utils/app_enums.dart';
import '../domain/pickup_request_model.dart';
import 'pickup_repository.dart';

// Implementasi PickupRepository menggunakan Cloud Firestore.
class FirestorePickupRepository implements PickupRepository {
  final FirebaseFirestore _firestore;

  FirestorePickupRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<String> createPickupRequest(PickupRequestModel request) async {
    try {
      final data = request.toMap();
      // Timpa timestamp dengan nilai dari server agar tidak bergantung pada jam perangkat
      data['created_at'] = FieldValue.serverTimestamp();
      data['updated_at'] = FieldValue.serverTimestamp();

      final docRef = await _firestore.collection('pickup_requests').add(data);
      return docRef.id;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw const PermissionException();
      throw const UnexpectedException();
    } catch (_) {
      throw const UnexpectedException();
    }
  }

  @override
  Stream<List<PickupRequestModel>> watchUserPickups(String userId) {
    return _firestore
        .collection('pickup_requests')
        .where('user_id', isEqualTo: userId)
        .orderBy('created_at', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(PickupRequestModel.fromFirestore).toList())
        .handleError((error) {
          if (error is FirebaseException && error.code == 'permission-denied') {
            throw const PermissionException();
          }
          throw const UnexpectedException();
        });
  }

  @override
  Stream<List<PickupRequestModel>> watchUserPickupsByStatus(
    String userId,
    PickupStatus status,
  ) {
    return _firestore
        .collection('pickup_requests')
        .where('user_id', isEqualTo: userId)
        .where('status', isEqualTo: status.value)
        .orderBy('created_at', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(PickupRequestModel.fromFirestore).toList())
        .handleError((error) {
          if (error is FirebaseException && error.code == 'permission-denied') {
            throw const PermissionException();
          }
          throw const UnexpectedException();
        });
  }

  @override
  Stream<List<PickupRequestModel>> watchAllPickups() {
    return _firestore
        .collection('pickup_requests')
        .orderBy('created_at', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(PickupRequestModel.fromFirestore).toList())
        .handleError((error) {
          if (error is FirebaseException && error.code == 'permission-denied') {
            throw const PermissionException();
          }
          throw const UnexpectedException();
        });
  }

  @override
  Stream<List<PickupRequestModel>> watchPickupsByStatus(PickupStatus status) {
    return _firestore
        .collection('pickup_requests')
        .where('status', isEqualTo: status.value)
        .orderBy('created_at', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(PickupRequestModel.fromFirestore).toList())
        .handleError((error) {
          if (error is FirebaseException && error.code == 'permission-denied') {
            throw const PermissionException();
          }
          throw const UnexpectedException();
        });
  }

  @override
  Stream<List<PickupRequestModel>> watchTodayPickups() {
    final now = DateTime.now();
    // Awal hari ini (00:00:00)
    final startOfToday = DateTime(now.year, now.month, now.day);
    // Awal hari besok (00:00:00), sebagai batas atas eksklusif
    final startOfTomorrow = DateTime(now.year, now.month, now.day + 1);

    return _firestore
        .collection('pickup_requests')
        .where(
          'scheduled_date',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startOfToday),
        )
        .where(
          'scheduled_date',
          isLessThan: Timestamp.fromDate(startOfTomorrow),
        )
        .orderBy('scheduled_date')
        .snapshots()
        .map((snap) => snap.docs.map(PickupRequestModel.fromFirestore).toList())
        .handleError((error) {
          if (error is FirebaseException && error.code == 'permission-denied') {
            throw const PermissionException();
          }
          throw const UnexpectedException();
        });
  }

  @override
  Future<PickupRequestModel?> getPickupById(String id) async {
    try {
      final doc = await _firestore.collection('pickup_requests').doc(id).get();
      if (!doc.exists) return null;
      return PickupRequestModel.fromFirestore(doc);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw const PermissionException();
      if (e.code == 'not-found') return null;
      throw const UnexpectedException();
    } catch (_) {
      throw const UnexpectedException();
    }
  }

  @override
  Future<void> updatePickupStatus(
    String id,
    PickupStatus newStatus, {
    String? assignedOperatorId,
    String? vehicleType,
  }) async {
    try {
      final Map<String, dynamic> updates = {
        'status': newStatus.value,
        'updated_at': FieldValue.serverTimestamp(),
      };
      if (assignedOperatorId != null) {
        updates['assigned_operator_id'] = assignedOperatorId;
      }
      if (vehicleType != null) {
        updates['vehicle_type'] = vehicleType;
      }
      await _firestore.collection('pickup_requests').doc(id).update(updates);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw const PermissionException();
      if (e.code == 'not-found') throw const NotFoundException('Pesanan pickup');
      throw const UnexpectedException();
    } catch (_) {
      throw const UnexpectedException();
    }
  }

  @override
  Future<void> cancelPickup(String id, {String? cancellationReason}) async {
    try {
      final Map<String, dynamic> updates = {
        'status': PickupStatus.cancelled.value,
        'updated_at': FieldValue.serverTimestamp(),
      };
      if (cancellationReason != null) {
        updates['cancellation_reason'] = cancellationReason;
      }
      await _firestore.collection('pickup_requests').doc(id).update(updates);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw const PermissionException();
      if (e.code == 'not-found') throw const NotFoundException('Pesanan pickup');
      throw const UnexpectedException();
    } catch (_) {
      throw const UnexpectedException();
    }
  }

  @override
  Future<void> markPickupFinished(String id) async {
    try {
      await _firestore.collection('pickup_requests').doc(id).update({
        'status': PickupStatus.finished.value,
        'finished_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw const PermissionException();
      if (e.code == 'not-found') throw const NotFoundException('Pesanan pickup');
      throw const UnexpectedException();
    } catch (_) {
      throw const UnexpectedException();
    }
  }
}
