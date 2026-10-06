import '../domain/voucher_model.dart';

// Kontrak akses data untuk collection vouchers dan operasi penukaran.
abstract class VoucherRepository {
  // Ambil semua voucher yang aktif dan tersedia.
  Future<List<VoucherModel>> getAvailableVouchers();

  // Tukar voucher dengan ResiCoin. Menggunakan Firestore Transaction.
  // Melempar InsufficientBalanceException jika saldo tidak mencukupi.
  Future<void> redeemVoucher({
    required String userId,
    required String voucherId,
    required int coinCost,
    required String voucherName,
  });
}
