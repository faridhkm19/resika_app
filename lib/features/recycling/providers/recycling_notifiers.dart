import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/providers/repository_providers.dart';
import '../../../core/utils/app_enums.dart';
import '../domain/recycling_report_model.dart';

// Notifier untuk operasi tulis laporan daur ulang (kirim + verifikasi operator).
class RecyclingActionsNotifier extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  // Kirim laporan daur ulang baru. Mengembalikan document ID.
  Future<String> submitReport(RecyclingReportModel report) async {
    state = const AsyncLoading();
    try {
      final id = await ref
          .read(recyclingRepositoryProvider)
          .createRecyclingReport(report);
      state = const AsyncData(null);
      return id;
    } on AppException catch (e) {
      state = AsyncError(e, StackTrace.current);
      rethrow;
    }
  }

  // Update verifikasi laporan oleh operator.
  // Update saldo ResiCoin tetap dilakukan oleh RecyclingRewardService.
  Future<void> verifyReport(
    String reportId,
    RecyclingVerificationStatus status, {
    String? verifiedBy,
    int? coinAwarded,
    String? rejectionReason,
  }) async {
    state = const AsyncLoading();
    try {
      await ref.read(recyclingRepositoryProvider).updateReportVerification(
            reportId,
            status,
            verifiedBy: verifiedBy,
            coinAwarded: coinAwarded,
            rejectionReason: rejectionReason,
          );
      state = const AsyncData(null);
    } on AppException catch (e) {
      state = AsyncError(e, StackTrace.current);
      rethrow;
    }
  }
}

final recyclingActionsProvider =
    AsyncNotifierProvider<RecyclingActionsNotifier, void>(
  RecyclingActionsNotifier.new,
);
