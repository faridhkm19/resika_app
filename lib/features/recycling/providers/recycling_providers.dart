import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/repository_providers.dart';
import '../../../core/utils/app_enums.dart';
import '../domain/recycling_report_model.dart';
import '../../auth/providers/auth_providers.dart';

// Semua laporan daur ulang milik user yang login.
final userRecyclingReportsProvider =
    StreamProvider<List<RecyclingReportModel>>((ref) {
  // Watch auth state — provider ini akan di-rebuild saat user login/logout,
  // sehingga stream lama yang sudah terminate tidak akan "menempel" terus.
  ref.watch(authStateProvider);

  final user = ref.watch(currentUserProvider).valueOrNull;
  if (user == null) return Stream.value([]);
  return ref.watch(recyclingRepositoryProvider).watchUserReports(user.id);
});

// Laporan milik user dengan filter status verifikasi.
final userReportsByStatusProvider =
    StreamProvider.family<List<RecyclingReportModel>, RecyclingVerificationStatus>(
  (ref, status) {
    ref.watch(authStateProvider);

    final user = ref.watch(currentUserProvider).valueOrNull;
    if (user == null) return Stream.value([]);
    return ref
        .watch(recyclingRepositoryProvider)
        .watchUserReportsByStatus(user.id, status);
  },
);

// Semua laporan berstatus pending — digunakan operator untuk verifikasi.
final pendingRecyclingReportsProvider =
    StreamProvider<List<RecyclingReportModel>>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(recyclingRepositoryProvider).watchPendingReports();
});

// Semua laporan dari semua user — digunakan di tab Riwayat operator.
final allRecyclingReportsProvider =
    StreamProvider<List<RecyclingReportModel>>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(recyclingRepositoryProvider).watchAllReports();
});

// Detail satu laporan berdasarkan ID (one-time fetch).
final recyclingReportDetailProvider =
    FutureProvider.family<RecyclingReportModel?, String>((ref, id) {
  return ref.watch(recyclingRepositoryProvider).getReportById(id);
});

// Detail satu laporan berdasarkan ID secara real-time.
// Gunakan provider ini di layar detail agar otomatis refresh saat status berubah.
final recyclingReportStreamProvider =
    StreamProvider.family<RecyclingReportModel?, String>((ref, id) {
  ref.watch(authStateProvider);
  return ref.watch(recyclingRepositoryProvider).watchReportById(id);
});

