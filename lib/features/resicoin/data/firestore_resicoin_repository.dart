import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/utils/app_enums.dart';
import '../../voucher/domain/used_voucher_model.dart';
import '../domain/resicoin_transaction_model.dart';
import 'resicoin_repository.dart';

// Implementasi ResiCoinRepository menggunakan Cloud Firestore.
class FirestoreResiCoinRepository implements ResiCoinRepository {
  final FirebaseFirestore _firestore;

  FirestoreResiCoinRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Stream<List<ResicoinTransactionModel>> watchUserTransactions(String userId) {
    // Query berdasarkan user_id (pemilik riwayat) sesuai dengan yang dipakai di screens.
    // Transaksi transfer_in dicatat dengan user_id penerima sehingga tetap muncul.
    return _firestore
        .collection('resicoin_transactions')
        .where('user_id', isEqualTo: userId)
        .orderBy('created_at', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(ResicoinTransactionModel.fromFirestore).toList())
        .handleError((error) {
          if (error is FirebaseException && error.code == 'permission-denied') {
            throw const PermissionException();
          }
          throw const UnexpectedException();
        });
  }

  @override
  Future<String> createTransaction(ResicoinTransactionModel transaction) async {
    try {
      final data = transaction.toMap();
      // Pastikan timestamp berasal dari server
      data['created_at'] = FieldValue.serverTimestamp();

      final docRef = await _firestore.collection('resicoin_transactions').add(data);
      return docRef.id;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw const PermissionException();
      throw const UnexpectedException();
    } catch (_) {
      throw const UnexpectedException();
    }
  }

  @override
  Future<void> transferCoins({
    required String fromUserId,
    required String toUserId,
    required String fromUserName,
    required String toUserName,
    required int amount,
  }) async {
    try {
      final fromRef = _firestore.collection('users').doc(fromUserId);
      final toRef = _firestore.collection('users').doc(toUserId);

      await _firestore.runTransaction((tx) async {
        final fromSnap = await tx.get(fromRef);
        final toSnap = await tx.get(toRef);

        if (!fromSnap.exists) throw const NotFoundException('Akun pengirim');
        if (!toSnap.exists) throw const NotFoundException('Akun penerima');

        final senderBalance = (fromSnap.data()?['resicoin_balance'] as num?)?.toInt() ?? 0;
        if (senderBalance < amount) {
          throw InsufficientBalanceException(senderBalance, amount);
        }

        final receiverBalance = (toSnap.data()?['resicoin_balance'] as num?)?.toInt() ?? 0;

        // Kurangi saldo pengirim
        tx.update(fromRef, {
          'resicoin_balance': senderBalance - amount,
          'updated_at': FieldValue.serverTimestamp(),
        });

        // Tambah saldo penerima
        tx.update(toRef, {
          'resicoin_balance': receiverBalance + amount,
          'updated_at': FieldValue.serverTimestamp(),
        });

        // Catat transaksi keluar untuk pengirim
        final outRef = _firestore.collection('resicoin_transactions').doc();
        tx.set(outRef, {
          'user_id': fromUserId,
          'type': TransactionType.transferOut.value,
          'from_user_id': fromUserId,
          'to_user_id': toUserId,
          'amount': amount,
          'status': TransactionStatus.success.value,
          'created_at': FieldValue.serverTimestamp(),
        });

        // Catat transaksi masuk untuk penerima
        final inRef = _firestore.collection('resicoin_transactions').doc();
        tx.set(inRef, {
          'user_id': toUserId,
          'type': TransactionType.transferIn.value,
          'from_user_id': fromUserId,
          'to_user_id': toUserId,
          'amount': amount,
          'status': TransactionStatus.success.value,
          'created_at': FieldValue.serverTimestamp(),
        });
      });
    } on AppException {
      rethrow;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw const PermissionException();
      throw const UnexpectedException();
    } catch (_) {
      throw const UnexpectedException();
    }
  }

  @override
  Stream<List<UsedVoucherModel>> watchUserUsedVouchers(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('used_vouchers')
        .orderBy('redeemed_at', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(UsedVoucherModel.fromFirestore).toList())
        .handleError((error) {
          if (error is FirebaseException && error.code == 'permission-denied') {
            throw const PermissionException();
          }
          throw const UnexpectedException();
        });
  }

  /// Hitung total koin dari waste_items menggunakan WasteSize enum (sumber kebenaran tunggal).
  /// Mendukung nilai lama ('Kecil'/'Sedang'/'Besar') dan baru ('Small'/'Medium'/'Large').
  int _calcPickupCoins(List<dynamic> wasteItems) {
    int total = 0;
    for (final item in wasteItems) {
      if (item is! Map) continue;
      final sizeStr = (item['size'] as String?) ?? '';
      total += WasteSize.fromString(sizeStr).coins;
    }
    return total;
  }

  @override
  Future<int> earnPickupReward({
    required String requestId,
    required String userId,
  }) async {
    if (requestId.isEmpty || userId.isEmpty) return 0;

    int awarded = 0;

    try {
      await _firestore.runTransaction((tx) async {
        final requestRef  = _firestore.collection('pickup_requests').doc(requestId);
        final requestSnap = await tx.get(requestRef);

        if (!requestSnap.exists) return;

        final data = requestSnap.data()!;

        // Cegah double-award
        final alreadyAwarded = (data['pickup_coin_awarded'] as num?)?.toInt() ?? 0;
        if (alreadyAwarded > 0) {
          awarded = alreadyAwarded;
          return;
        }

        final wasteItems = (data['waste_items'] as List<dynamic>?) ?? [];
        final coins = _calcPickupCoins(wasteItems);
        if (coins <= 0) return;

        final userRef  = _firestore.collection('users').doc(userId);
        final userSnap = await tx.get(userRef);
        final balance  =
            ((userSnap.data() ?? {})['resicoin_balance'] as num?)?.toInt() ?? 0;

        // Update saldo user
        tx.update(userRef, {
          'resicoin_balance': balance + coins,
          'updated_at': FieldValue.serverTimestamp(),
        });

        // Tandai request agar tidak double-award
        tx.update(requestRef, {'pickup_coin_awarded': coins});

        // Catat transaksi earn_pickup
        final txDocRef = _firestore.collection('resicoin_transactions').doc();
        tx.set(txDocRef, {
          'user_id'   : userId,
          'type'      : TransactionType.earnPickup.value,
          'amount'    : coins,
          'status'    : TransactionStatus.completed.value,
          'request_id': requestId,
          'created_at': FieldValue.serverTimestamp(),
        });

        awarded = coins;
      });
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw const PermissionException();
      throw const UnexpectedException();
    } catch (_) {
      throw const UnexpectedException();
    }

    return awarded;
  }

  // ───────────────────────────────────────────────────────────────────────
  // Kalkulasi koin daur ulang berdasarkan level tanaman pengguna
  // ───────────────────────────────────────────────────────────────────────
  int _plantLevel(int total) {
    if (total >= 21) return 5;
    if (total >= 16) return 4;
    if (total >= 11) return 3;
    if (total >= 6)  return 2;
    return 1;
  }

  int _coinsForLevel(int level) => level * 10;

  @override
  Future<int> earnRecyclingReward({
    required String reportId,
    required String userId,
    required String category,
  }) async {
    if (reportId.isEmpty || userId.isEmpty) return 0;

    int awarded = 0;

    try {
      await _firestore.runTransaction((tx) async {
        final reportRef  = _firestore.collection('recycling_reports').doc(reportId);
        final reportSnap = await tx.get(reportRef);
        if (!reportSnap.exists) return;

        final reportData = reportSnap.data()!;
        final alreadyAwarded = (reportData['coin_awarded'] as num?)?.toInt() ?? 0;
        if (alreadyAwarded > 0) { awarded = alreadyAwarded; return; }

        final userRef  = _firestore.collection('users').doc(userId);
        final userSnap = await tx.get(userRef);
        final userData  = userSnap.data() ?? <String, dynamic>{};
        final breakdown = Map<String, dynamic>.from(
          (userData['recycling_breakdown'] as Map?) ?? <String, dynamic>{},
        );
        final balance      = (userData['resicoin_balance'] as num?)?.toInt() ?? 0;
        final currentTotal = breakdown.values.fold<int>(0, (p, v) => p + ((v as num?)?.toInt() ?? 0));
        final level        = _plantLevel(currentTotal);
        final coins        = _coinsForLevel(level);

        breakdown[category] = ((breakdown[category] as num?)?.toInt() ?? 0) + 1;

        tx.update(userRef, {
          'resicoin_balance'   : balance + coins,
          'recycling_breakdown': breakdown,
          'updated_at'         : FieldValue.serverTimestamp(),
        });
        tx.update(reportRef, {
          'coin_awarded': coins,
          'verified_at' : FieldValue.serverTimestamp(),
        });
        final txDoc = _firestore.collection('resicoin_transactions').doc();
        tx.set(txDoc, {
          'user_id'       : userId,
          'type'          : TransactionType.earnRecycling.value,
          'amount'        : coins,
          'status'        : TransactionStatus.completed.value,
          'report_id'     : reportId,
          'category'      : category,
          'level_at_award': level,
          'created_at'    : FieldValue.serverTimestamp(),
        });
        awarded = coins;
      });
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw const PermissionException();
      throw const UnexpectedException();
    } catch (_) {
      throw const UnexpectedException();
    }
    return awarded;
  }
}
