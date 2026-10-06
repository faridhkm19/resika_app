import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/error/app_exception.dart';
import '../domain/waste_bank_model.dart';
import 'waste_bank_repository.dart';

// Implementasi WasteBankRepository menggunakan Cloud Firestore.
class FirestoreWasteBankRepository implements WasteBankRepository {
  final FirebaseFirestore _firestore;

  FirestoreWasteBankRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<List<WasteBankModel>> getActiveBanks() async {
    try {
      final snap = await _firestore
          .collection('waste_banks')
          .where('is_active', isEqualTo: true)
          .get();
      return snap.docs.map(WasteBankModel.fromFirestore).toList();
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw const PermissionException();
      throw const UnexpectedException();
    } catch (_) {
      throw const UnexpectedException();
    }
  }

  @override
  Stream<List<WasteBankModel>> watchActiveBanks() {
    return _firestore
        .collection('waste_banks')
        .where('is_active', isEqualTo: true)
        .snapshots()
        .map((snap) => snap.docs.map(WasteBankModel.fromFirestore).toList())
        .handleError((error) {
          if (error is FirebaseException && error.code == 'permission-denied') {
            throw const PermissionException();
          }
          throw const UnexpectedException();
        });
  }

  @override
  Future<WasteBankModel?> getBankById(String id) async {
    try {
      final doc = await _firestore.collection('waste_banks').doc(id).get();
      if (!doc.exists) return null;
      return WasteBankModel.fromFirestore(doc);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw const PermissionException();
      if (e.code == 'not-found') return null;
      throw const UnexpectedException();
    } catch (_) {
      throw const UnexpectedException();
    }
  }
}
