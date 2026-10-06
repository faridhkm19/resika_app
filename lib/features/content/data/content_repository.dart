import '../domain/green_tip_model.dart';
import '../domain/level_config_model.dart';

// Kontrak akses data untuk collection green_tips dan level_config.
// Implementasi konkretnya ada di firestore_content_repository.dart.
abstract class ContentRepository {
  // Ambil semua artikel tips lingkungan yang sudah dipublikasikan.
  Future<List<GreenTipModel>> getGreenTips();

  // Ambil satu artikel berdasarkan ID. Null jika tidak ditemukan.
  Future<GreenTipModel?> getTipById(String id);

  // Ambil semua konfigurasi level daur ulang, diurutkan ascending.
  Future<List<LevelConfigModel>> getLevelConfigs();
}
