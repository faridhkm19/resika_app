import '../domain/resicoin_transaction_model.dart';
import '../../voucher/domain/used_voucher_model.dart';

// Kontrak akses data untuk collection resicoin_transactions
// dan subcollection users/{uid}/used_vouchers.
abstract class ResiCoinRepository {
  // Dengarkan semua transaksi ResiCoin milik user secara real-time.
  // Query berdasarkan field user_id untuk riwayat pribadi pengguna.
  Stream<List<ResicoinTransactionModel>> watchUserTransactions(String userId);

  // Buat dokumen transaksi baru. Mengembalikan document ID.
  Future<String> createTransaction(ResicoinTransactionModel transaction);

  // Transfer ResiCoin antar pengguna menggunakan Firestore Transaction atomik.
  // Melempar InsufficientBalanceException jika saldo pengirim tidak mencukupi.
  Future<void> transferCoins({
    required String fromUserId,
    required String toUserId,
    required String fromUserName,
    required String toUserName,
    required int amount,
  });

  // Dengarkan daftar voucher yang sudah ditukar oleh user secara real-time.
  Stream<List<UsedVoucherModel>> watchUserUsedVouchers(String userId);

  // Proses reward ResiCoin untuk laporan daur ulang yang disetujui operator.
  // Menggunakan Firestore Transaction atomik: update saldo + breakdown + catat transaksi.
  // Mengembalikan jumlah koin yang diberikan (0 jika sudah pernah diproses).
  Future<int> earnRecyclingReward({
    required String reportId,
    required String userId,
    required String category,
  });

  // Proses reward ResiCoin untuk pesanan penjemputan yang selesai.
  // Menggunakan Firestore Transaction atomik: update saldo + catat transaksi + cegah double-award.
  // Mengembalikan jumlah koin yang diberikan (0 jika sudah pernah diproses).
  Future<int> earnPickupReward({
    required String requestId,
    required String userId,
  });
}
