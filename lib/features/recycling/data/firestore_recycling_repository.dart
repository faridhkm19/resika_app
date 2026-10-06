import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/utils/app_enums.dart';
import '../domain/recycling_report_model.dart';
import 'recycling_repository.dart';

// Implementasi RecyclingRepository menggunakan Cloud Firestore.
class FirestoreRecyclingRepository implements RecyclingRepository {
  final FirebaseFirestore _firestore;

  FirestoreRecyclingRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<String> createRecyclingReport(RecyclingReportModel report) async {
    try {
      final data = report.toMap();
      // Gunakan server timestamp agar tidak bergantung pada waktu perangkat
      data['submitted_at'] = FieldValue.serverTimestamp();
      data.remove('verified_at'); // Null dulu saat baru dibuat

      final docRef = await _firestore.collection('recycling_reports').add(data);
      return docRef.id;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw const PermissionException();
      throw const UnexpectedException();
    } catch (_) {
      throw const UnexpectedException();
    }
  }

  @override
  Stream<List<RecyclingReportModel>> watchUserReports(String userId) {
    return _firestore
        .collection('recycling_reports')
        .where('user_id', isEqualTo: userId)
        .orderBy('submitted_at', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(RecyclingReportModel.fromFirestore).toList())
        .handleError((error) {
          if (error is FirebaseException && error.code == 'permission-denied') {
            throw const PermissionException();
          }
          throw const UnexpectedException();
        });
  }

  @override
  Stream<List<RecyclingReportModel>> watchUserReportsByStatus(
    String userId,
    RecyclingVerificationStatus status,
  ) {
    return _firestore
        .collection('recycling_reports')
        .where('user_id', isEqualTo: userId)
        .where('verification_status', isEqualTo: status.value)
        .orderBy('submitted_at', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(RecyclingReportModel.fromFirestore).toList())
        .handleError((error) {
          if (error is FirebaseException && error.code == 'permission-denied') {
            throw const PermissionException();
          }
          throw const UnexpectedException();
        });
  }

  @override
  Stream<List<RecyclingReportModel>> watchPendingReports() {
    return _firestore
        .collection('recycling_reports')
        .where('verification_status', isEqualTo: RecyclingVerificationStatus.pending.value)
        .orderBy('submitted_at', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(RecyclingReportModel.fromFirestore).toList())
        .handleError((error) {
          if (error is FirebaseException && error.code == 'permission-denied') {
            throw const PermissionException();
          }
          throw const UnexpectedException();
        });
  }

  @override
  Stream<List<RecyclingReportModel>> watchAllReports() {
    return _firestore
        .collection('recycling_reports')
        .orderBy('submitted_at', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(RecyclingReportModel.fromFirestore).toList())
        .handleError((error) {
          if (error is FirebaseException && error.code == 'permission-denied') {
            throw const PermissionException();
          }
          throw const UnexpectedException();
        });
  }

  @override
  Future<RecyclingReportModel?> getReportById(String id) async {
    try {
      final doc = await _firestore.collection('recycling_reports').doc(id).get();
      if (!doc.exists) return null;
      return RecyclingReportModel.fromFirestore(doc);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw const PermissionException();
      if (e.code == 'not-found') return null;
      throw const UnexpectedException();
    } catch (_) {
      throw const UnexpectedException();
    }
  }

  @override
  Stream<RecyclingReportModel?> watchReportById(String id) {
    return _firestore
        .collection('recycling_reports')
        .doc(id)
        .snapshots()
        .map((doc) => doc.exists ? RecyclingReportModel.fromFirestore(doc) : null)
        .handleError((error) {
          if (error is FirebaseException && error.code == 'permission-denied') {
            throw const PermissionException();
          }
          throw const UnexpectedException();
        });
  }

  @override
  Future<void> updateReportVerification(
    String id,
    RecyclingVerificationStatus status, {
    String? verifiedBy,
    int? coinAwarded,
    String? rejectionReason,
  }) async {
    try {
      final Map<String, dynamic> updates = {
        'verification_status': status.value,
        'verified_at': FieldValue.serverTimestamp(),
      };

      if (status == RecyclingVerificationStatus.approved) {
        if (verifiedBy != null) updates['verified_by'] = verifiedBy;
        if (coinAwarded != null) updates['coin_awarded'] = coinAwarded;
      } else if (status == RecyclingVerificationStatus.rejected) {
        if (rejectionReason != null) updates['rejection_reason'] = rejectionReason;
        if (verifiedBy != null) updates['verified_by'] = verifiedBy;
      }

      await _firestore.collection('recycling_reports').doc(id).update(updates);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw const PermissionException();
      if (e.code == 'not-found') throw const NotFoundException('Laporan daur ulang');
      throw const UnexpectedException();
    } catch (_) {
      throw const UnexpectedException();
    }
  }
}
