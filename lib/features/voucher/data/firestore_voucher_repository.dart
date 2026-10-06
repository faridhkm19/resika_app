import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/utils/app_enums.dart';
import '../domain/voucher_model.dart';
import 'voucher_repository.dart';

// Implementasi VoucherRepository menggunakan Cloud Firestore.
class FirestoreVoucherRepository implements VoucherRepository {
  final FirebaseFirestore _firestore;

  FirestoreVoucherRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<List<VoucherModel>> getAvailableVouchers() async {
    try {
      final snap = await _firestore
          .collection('vouchers')
          .where('is_active', isEqualTo: true)
          .get();
      return snap.docs.map(VoucherModel.fromFirestore).toList();
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw const PermissionException();
      throw const UnexpectedException();
    } catch (_) {
      throw const UnexpectedException();
    }
  }

  @override
  Future<void> redeemVoucher({
    required String userId,
    required String voucherId,
    required int coinCost,
    required String voucherName,
  }) async {
    try {
      final userRef = _firestore.collection('users').doc(userId);
      final voucherRef = _firestore.collection('vouchers').doc(voucherId);

      await _firestore.runTransaction((tx) async {
        final userSnap = await tx.get(userRef);
        final voucherSnap = await tx.get(voucherRef);

        if (!userSnap.exists) throw const NotFoundException('Pengguna');
        if (!voucherSnap.exists) throw const NotFoundException('Voucher');

        final currentBalance = (userSnap.data()?['resicoin_balance'] as num?)?.toInt() ?? 0;
        if (currentBalance < coinCost) {
          throw InsufficientBalanceException(currentBalance, coinCost);
        }

        // Kurangi saldo pengguna
        tx.update(userRef, {
          'resicoin_balance': currentBalance - coinCost,
          'updated_at': FieldValue.serverTimestamp(),
        });

        // Catat di subcollection used_vouchers
        final usedRef = _firestore
            .collection('users')
            .doc(userId)
            .collection('used_vouchers')
            .doc();
        tx.set(usedRef, {
          'voucher_id': voucherId,
          'voucher_name': voucherName,
          'coin_cost': coinCost,
          'redeemed_at': FieldValue.serverTimestamp(),
          'code': voucherSnap.data()?['code'] ?? '',
        });

        // Catat transaksi ResiCoin
        final txRef = _firestore.collection('resicoin_transactions').doc();
        tx.set(txRef, {
          'user_id': userId,
          'type': TransactionType.redeemVoucher.value,
          'amount': coinCost,
          'related_voucher_id': voucherId,
          'status': TransactionStatus.completed.value,
          'created_at': FieldValue.serverTimestamp(),
        });
      });
    } on AppException {
      // Teruskan AppException yang sudah dibuat (InsufficientBalanceException, dll)
      rethrow;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw const PermissionException();
      throw const UnexpectedException();
    } catch (_) {
      throw const UnexpectedException();
    }
  }
}
