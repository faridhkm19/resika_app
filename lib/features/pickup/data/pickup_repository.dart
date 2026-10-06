import '../../../core/utils/app_enums.dart';
import '../domain/pickup_request_model.dart';

// Kontrak akses data untuk collection pickup_requests.
// Mendukung dua perspektif: warga (data miliknya) dan operator (semua data).
abstract class PickupRepository {
  // Buat dokumen pickup request baru. Mengembalikan document ID.
  Future<String> createPickupRequest(PickupRequestModel request);

  // Dengarkan semua pickup request milik user tertentu secara real-time.
  // Digunakan di halaman Activity tab Riwayat warga.
  Stream<List<PickupRequestModel>> watchUserPickups(String userId);

  // Dengarkan pickup request milik user dengan filter status tertentu.
  // Digunakan di tab Proses dan Jadwal di Activity warga.
  Stream<List<PickupRequestModel>> watchUserPickupsByStatus(
    String userId,
    PickupStatus status,
  );

  // Dengarkan semua pickup request dari semua user. Digunakan operator.
  Stream<List<PickupRequestModel>> watchAllPickups();

  // Dengarkan pickup request dengan filter status tertentu. Digunakan di filter tab operator.
  Stream<List<PickupRequestModel>> watchPickupsByStatus(PickupStatus status);

  // Dengarkan pickup request yang dijadwalkan hari ini. Digunakan di dashboard operator.
  Stream<List<PickupRequestModel>> watchTodayPickups();

  // Ambil satu pickup request berdasarkan ID (one-time fetch). Null jika tidak ditemukan.
  Future<PickupRequestModel?> getPickupById(String id);

  // Update status pickup request. Operator ID opsional diisi saat menerima request.
  Future<void> updatePickupStatus(
    String id,
    PickupStatus newStatus, {
    String? assignedOperatorId,
    String? vehicleType,
  });

  // Batalkan pickup request. Alasan pembatalan opsional.
  Future<void> cancelPickup(String id, {String? cancellationReason});

  // Tandai pickup request sebagai selesai dan set finished_at timestamp.
  Future<void> markPickupFinished(String id);
}
