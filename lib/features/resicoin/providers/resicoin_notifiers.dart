import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/providers/repository_providers.dart';

// Notifier untuk operasi ResiCoin yang memerlukan Firestore Transaction:
// transfer antar pengguna dan penukaran voucher.
class ResiCoinActionsNotifier extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  // Transfer ResiCoin ke pengguna lain secara atomik.
  // Melempar InsufficientBalanceException jika saldo tidak mencukupi.
  Future<void> transfer({
    required String fromUserId,
    required String toUserId,
    required String fromUserName,
    required String toUserName,
    required int amount,
  }) async {
    state = const AsyncLoading();
    try {
      await ref.read(resiCoinRepositoryProvider).transferCoins(
            fromUserId: fromUserId,
            toUserId: toUserId,
            fromUserName: fromUserName,
            toUserName: toUserName,
            amount: amount,
          );
      state = const AsyncData(null);
    } on AppException catch (e) {
      state = AsyncError(e, StackTrace.current);
      rethrow;
    }
  }

  // Tukar voucher dengan ResiCoin menggunakan Firestore Transaction atomik.
  // Melempar InsufficientBalanceException jika saldo tidak mencukupi.
  Future<void> redeemVoucher({
    required String userId,
    required String voucherId,
    required int coinCost,
    required String voucherName,
  }) async {
    state = const AsyncLoading();
    try {
      await ref.read(voucherRepositoryProvider).redeemVoucher(
            userId: userId,
            voucherId: voucherId,
            coinCost: coinCost,
            voucherName: voucherName,
          );
      state = const AsyncData(null);
    } on AppException catch (e) {
      state = AsyncError(e, StackTrace.current);
      rethrow;
    }
  }
  // Proses reward ResiCoin dari penjemputan yang selesai.
  Future<int> earnPickupReward({
    required String requestId,
    required String userId,
  }) async {
    try {
      return await ref.read(resiCoinRepositoryProvider).earnPickupReward(
            requestId: requestId,
            userId: userId,
          );
    } on AppException {
      rethrow;
    }
  }

  // Proses reward ResiCoin dari laporan daur ulang yang disetujui.
  Future<int> earnRecyclingReward({
    required String reportId,
    required String userId,
    required String category,
  }) async {
    try {
      return await ref.read(resiCoinRepositoryProvider).earnRecyclingReward(
            reportId: reportId,
            userId: userId,
            category: category,
          );
    } on AppException {
      rethrow;
    }
  }
}

final resiCoinActionsProvider =
    AsyncNotifierProvider<ResiCoinActionsNotifier, void>(
  ResiCoinActionsNotifier.new,
);
