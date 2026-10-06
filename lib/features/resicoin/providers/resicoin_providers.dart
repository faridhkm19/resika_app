import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/repository_providers.dart';
import '../domain/resicoin_transaction_model.dart';
import '../../auth/providers/auth_providers.dart';
import '../../voucher/domain/used_voucher_model.dart';

// Stream riwayat transaksi ResiCoin milik user yang login.
// Digunakan di ResiCoinScreen untuk menampilkan daftar transaksi.
final userTransactionsProvider =
    StreamProvider<List<ResicoinTransactionModel>>((ref) {
  // Watch auth state — provider ini akan di-rebuild saat user login/logout,
  // sehingga stream lama yang sudah terminate tidak akan "menempel" terus.
  ref.watch(authStateProvider);

  final user = ref.watch(currentUserProvider).valueOrNull;
  if (user == null) return Stream.value([]);
  return ref.watch(resiCoinRepositoryProvider).watchUserTransactions(user.id);
});

// Stream voucher yang sudah ditukar oleh user yang login.
final userUsedVouchersProvider = StreamProvider<List<UsedVoucherModel>>((ref) {
  ref.watch(authStateProvider);

  final user = ref.watch(currentUserProvider).valueOrNull;
  if (user == null) return Stream.value([]);
  return ref.watch(resiCoinRepositoryProvider).watchUserUsedVouchers(user.id);
});

