import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/repository_providers.dart';
import '../../../core/utils/app_enums.dart';
import '../domain/pickup_request_model.dart';
import '../../auth/providers/auth_providers.dart';

// Semua pickup milik user yang login — digunakan di tab Riwayat Activity.
final userPickupsProvider = StreamProvider<List<PickupRequestModel>>((ref) {
  // Watch auth state — provider ini akan di-rebuild saat user login/logout,
  // sehingga stream lama yang sudah terminate tidak akan "menempel" terus.
  ref.watch(authStateProvider);

  final user = ref.watch(currentUserProvider).valueOrNull;
  if (user == null) return Stream.value([]);
  return ref.watch(pickupRepositoryProvider).watchUserPickups(user.id);
});

// Pickup milik user dengan filter status — digunakan di tab Proses & Jadwal Activity.
final userPickupsByStatusProvider =
    StreamProvider.family<List<PickupRequestModel>, PickupStatus>(
  (ref, status) {
    ref.watch(authStateProvider);

    final user = ref.watch(currentUserProvider).valueOrNull;
    if (user == null) return Stream.value([]);
    return ref
        .watch(pickupRepositoryProvider)
        .watchUserPickupsByStatus(user.id, status);
  },
);

// Semua pickup dari semua user — digunakan operator di daftar penjemputan.
final allPickupsProvider = StreamProvider<List<PickupRequestModel>>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(pickupRepositoryProvider).watchAllPickups();
});

// Pickup dengan filter status — digunakan di chip filter tab operator.
final pickupsByStatusProvider =
    StreamProvider.family<List<PickupRequestModel>, PickupStatus>(
  (ref, status) {
    ref.watch(authStateProvider);
    return ref.watch(pickupRepositoryProvider).watchPickupsByStatus(status);
  },
);

// Pickup hari ini — digunakan di dashboard operator.
final todayPickupsProvider = StreamProvider<List<PickupRequestModel>>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(pickupRepositoryProvider).watchTodayPickups();
});

// Detail satu pickup berdasarkan ID.
final pickupDetailProvider =
    FutureProvider.family<PickupRequestModel?, String>((ref, id) {
  return ref.watch(pickupRepositoryProvider).getPickupById(id);
});

