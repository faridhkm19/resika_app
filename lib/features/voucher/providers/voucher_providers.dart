import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/repository_providers.dart';
import '../domain/voucher_model.dart';

// Fetch daftar voucher aktif yang tersedia untuk ditukar.
// Digunakan di VoucherScreen.
final availableVouchersProvider = FutureProvider<List<VoucherModel>>((ref) {
  return ref.watch(voucherRepositoryProvider).getAvailableVouchers();
});
