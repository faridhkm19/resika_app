import '../../recycling/domain/recycling_report_model.dart';
import '../../../core/utils/app_enums.dart';

// Kontrak akses data untuk collection recycling_reports.
// Catatan: Logika kalkulasi reward ResiCoin TIDAK ada di sini.
// Reward diproses oleh RecyclingRewardService yang sudah ada.
abstract class RecyclingRepository {
  // Buat dokumen laporan daur ulang baru. Mengembalikan document ID.
  Future<String> createRecyclingReport(RecyclingReportModel report);

  // Dengarkan semua laporan milik user tertentu secara real-time.
  Stream<List<RecyclingReportModel>> watchUserReports(String userId);

  // Dengarkan laporan milik user dengan filter status verifikasi.
  Stream<List<RecyclingReportModel>> watchUserReportsByStatus(
    String userId,
    RecyclingVerificationStatus status,
  );

  // Dengarkan semua laporan berstatus pending. Digunakan operator untuk verifikasi.
  Stream<List<RecyclingReportModel>> watchPendingReports();

  // Dengarkan semua laporan dari semua user. Digunakan di tab Riwayat operator.
  Stream<List<RecyclingReportModel>> watchAllReports();

  // Ambil satu laporan berdasarkan ID (one-time fetch). Null jika tidak ditemukan.
  Future<RecyclingReportModel?> getReportById(String id);

  // Dengarkan satu laporan berdasarkan ID secara real-time.
  Stream<RecyclingReportModel?> watchReportById(String id);

  // Update status verifikasi laporan. Hanya mengupdate dokumen recycling_report.
  // Update saldo ResiCoin tetap dilakukan oleh RecyclingRewardService.
  Future<void> updateReportVerification(
    String id,
    RecyclingVerificationStatus status, {
    String? verifiedBy,
    int? coinAwarded,
    String? rejectionReason,
  });
}
