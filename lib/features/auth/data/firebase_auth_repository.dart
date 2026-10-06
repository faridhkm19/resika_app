import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/error/app_exception.dart';
import '../domain/user_model.dart';
import 'auth_repository.dart';


// Implementasi AuthRepository menggunakan Firebase Auth dan Cloud Firestore.
class FirebaseAuthRepository implements AuthRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirebaseAuthRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  @override
  Stream<UserModel?> watchCurrentUser() {
    // Gabungkan auth state changes dengan snapshot Firestore user
    return _auth.authStateChanges().asyncExpand((user) {
      if (user == null) return Stream.value(null);
      return _firestore
          .collection('users')
          .doc(user.uid)
          .snapshots()
          .map((doc) {
            if (!doc.exists) return null;
            return UserModel.fromFirestore(doc);
          })
          .handleError((error) {
            // Pada saat logout, permission-denied bisa terjadi sebelum state auth berubah.
            // Jangan lempar exception agar stream tidak berhenti (ter-terminate).
            return null;
          });
    });
  }

  @override
  Stream<String?> watchAuthState() {
    // Emit UID saat user login, null saat logout.
    return _auth.authStateChanges().map((user) => user?.uid);
  }

  @override
  Stream<UserModel?> watchUserById(String uid) {
    // Dengarkan dokumen Firestore user berdasarkan UID secara real-time.
    return _firestore
        .collection('users')
        .doc(uid)
        .snapshots()
        .map((doc) {
          if (!doc.exists) return null;
          return UserModel.fromFirestore(doc);
        })
        .handleError((error) {
          if (error is FirebaseException && error.code == 'permission-denied') {
            throw const PermissionException();
          }
          throw const UnexpectedException();
        });
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return null;
      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (!doc.exists) return null;
      return UserModel.fromFirestore(doc);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw const PermissionException();
      throw const UnexpectedException();
    } catch (_) {
      throw const UnexpectedException();
    }
  }

  @override
  Future<UserModel?> getUserById(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (!doc.exists) return null;
      return UserModel.fromFirestore(doc);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw const PermissionException();
      if (e.code == 'not-found') return null;
      throw const UnexpectedException();
    } catch (_) {
      throw const UnexpectedException();
    }
  }

  @override
  Future<void> updateProfile(String uid, Map<String, dynamic> fields) async {
    try {
      await _firestore.collection('users').doc(uid).update({
        ...fields,
        'updated_at': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw const PermissionException();
      if (e.code == 'not-found') throw const NotFoundException('Profil pengguna');
      throw const UnexpectedException();
    } catch (_) {
      throw const UnexpectedException();
    }
  }

  @override
  Future<UserModel?> searchUserByPhone(String phoneNumber) async {
    try {
      final digits = phoneNumber.replaceAll(RegExp(r'\D'), '');

      // Buat semua variasi format nomor HP Indonesia yang mungkin tersimpan
      final Set<String> variants = {phoneNumber};
      if (digits.isNotEmpty) {
        if (digits.startsWith('62')) {
          final national = digits.substring(2);
          variants.addAll(['+$digits', '0$national', digits]);
        } else if (digits.startsWith('0')) {
          final national = digits.substring(1);
          variants.addAll(['+62$national', '62$national', digits]);
        } else {
          variants.addAll(['+62$digits', '0$digits', '62$digits', digits]);
        }
      }

      final variantList = variants.where((s) => s.isNotEmpty).toList();

      // Coba whereIn dengan semua variasi
      final snap = await _firestore
          .collection('users')
          .where('phone_number', whereIn: variantList)
          .limit(1)
          .get();

      if (snap.docs.isNotEmpty) {
        return UserModel.fromFirestore(snap.docs.first);
      }

      // Fallback: fuzzy match pada 50 user pertama jika angkanya >= 8 digit
      if (digits.length >= 8) {
        final allSnap = await _firestore
            .collection('users')
            .limit(50)
            .get();
        for (final doc in allSnap.docs) {
          final dbPhone = doc.data()['phone_number'] as String? ?? '';
          final dbDigits = dbPhone.replaceAll(RegExp(r'\D'), '');
          if (dbDigits.isNotEmpty &&
              (dbDigits == digits ||
                  dbDigits.endsWith(digits) ||
                  digits.endsWith(dbDigits))) {
            return UserModel.fromFirestore(doc);
          }
        }
      }

      return null;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw const PermissionException();
      throw const UnexpectedException();
    } catch (_) {
      throw const UnexpectedException();
    }
  }

  @override
  Stream<List<UserModel>> watchAllUsers() {
    return _firestore
        .collection('users')
        .orderBy('created_at', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(UserModel.fromFirestore).toList())
        .handleError((error) {
          if (error is FirebaseException && error.code == 'permission-denied') {
            throw const PermissionException();
          }
          throw const UnexpectedException();
        });
  }

  @override
  Future<void> updateFcmToken(String uid, String token) async {
    try {
      await _firestore.collection('users').doc(uid).update({
        'fcm_token': token,
        'updated_at': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw const PermissionException();
      if (e.code == 'not-found') throw const NotFoundException('Profil pengguna');
      throw const UnexpectedException();
    } catch (_) {
      throw const UnexpectedException();
    }
  }
}
