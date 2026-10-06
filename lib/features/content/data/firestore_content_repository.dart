import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../../core/error/app_exception.dart';
import '../domain/green_tip_model.dart';
import '../domain/level_config_model.dart';
import 'content_repository.dart';

// Implementasi ContentRepository menggunakan Cloud Firestore.
class FirestoreContentRepository implements ContentRepository {
  final FirebaseFirestore _firestore;

  FirestoreContentRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<List<GreenTipModel>> getGreenTips() async {
    try {
      final snap = await _firestore
          .collection('green_tips')
          .where('is_published', isEqualTo: true)
          .orderBy('published_at', descending: true)
          .get();
      return snap.docs.map(GreenTipModel.fromFirestore).toList();
    } on FirebaseException catch (e) {
      debugPrint('Firestore Error di getGreenTips: ${e.message}');
      if (e.code == 'permission-denied') throw const PermissionException();
      throw const UnexpectedException();
    } catch (e) {
      debugPrint('Error di getGreenTips: $e');
      throw const UnexpectedException();
    }
  }

  @override
  Future<GreenTipModel?> getTipById(String id) async {
    try {
      final doc = await _firestore.collection('green_tips').doc(id).get();
      if (!doc.exists) return null;
      return GreenTipModel.fromFirestore(doc);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw const PermissionException();
      if (e.code == 'not-found') return null;
      throw const UnexpectedException();
    } catch (_) {
      throw const UnexpectedException();
    }
  }

  @override
  Future<List<LevelConfigModel>> getLevelConfigs() async {
    try {
      final snap = await _firestore
          .collection('level_config')
          .orderBy('level_number')
          .get();
      return snap.docs.map(LevelConfigModel.fromFirestore).toList();
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw const PermissionException();
      throw const UnexpectedException();
    } catch (_) {
      throw const UnexpectedException();
    }
  }
}
