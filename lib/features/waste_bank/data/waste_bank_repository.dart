import '../domain/waste_bank_model.dart';

// Kontrak akses data untuk collection waste_banks.
abstract class WasteBankRepository {
  // Ambil semua bank sampah yang aktif (one-time fetch).
  Future<List<WasteBankModel>> getActiveBanks();

  // Dengarkan perubahan daftar bank sampah aktif secara real-time.
  Stream<List<WasteBankModel>> watchActiveBanks();

  // Ambil satu bank sampah berdasarkan ID. Null jika tidak ditemukan.
  Future<WasteBankModel?> getBankById(String id);
}
