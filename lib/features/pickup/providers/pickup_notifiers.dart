import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/providers/repository_providers.dart';
import '../../../core/utils/app_enums.dart';
import '../domain/pickup_request_model.dart';

// Notifier untuk semua operasi tulis pickup (buat, batalkan, update status).
class PickupActionsNotifier extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  // Kirim pickup request baru. Mengembalikan document ID yang dihasilkan Firestore.
  Future<String> submitPickup(PickupRequestModel request) async {
    state = const AsyncLoading();
    try {
      final id = await ref
          .read(pickupRepositoryProvider)
          .createPickupRequest(request);
      state = const AsyncData(null);
      return id;
    } on AppException catch (e) {
      state = AsyncError(e, StackTrace.current);
      rethrow;
    }
  }

  // Batalkan pickup request. Alasan opsional.
  Future<void> cancelPickup(String id, {String? reason}) async {
    state = const AsyncLoading();
    try {
      await ref
          .read(pickupRepositoryProvider)
          .cancelPickup(id, cancellationReason: reason);
      state = const AsyncData(null);
    } on AppException catch (e) {
      state = AsyncError(e, StackTrace.current);
      rethrow;
    }
  }

  // Update status pickup. Digunakan operator saat approve/reject.
  Future<void> updatePickupStatus(
    String id,
    PickupStatus status, {
    String? operatorId,
    String? vehicleType,
  }) async {
    state = const AsyncLoading();
    try {
      await ref.read(pickupRepositoryProvider).updatePickupStatus(
            id,
            status,
            assignedOperatorId: operatorId,
            vehicleType: vehicleType,
          );
      state = const AsyncData(null);
    } on AppException catch (e) {
      state = AsyncError(e, StackTrace.current);
      rethrow;
    }
  }

  // Tandai pickup selesai dan set finished_at timestamp.
  Future<void> markFinished(String id) async {
    state = const AsyncLoading();
    try {
      await ref.read(pickupRepositoryProvider).markPickupFinished(id);
      state = const AsyncData(null);
    } on AppException catch (e) {
      state = AsyncError(e, StackTrace.current);
      rethrow;
    }
  }
}

final pickupActionsProvider =
    AsyncNotifierProvider<PickupActionsNotifier, void>(
  PickupActionsNotifier.new,
);
