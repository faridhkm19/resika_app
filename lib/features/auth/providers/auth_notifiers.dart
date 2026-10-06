import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/providers/repository_providers.dart';

// Notifier untuk operasi tulis profil pengguna (update, FCM token, dll).
class ProfileActionsNotifier extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  // Update field tertentu di dokumen user. Menerima Map agar fleksibel.
  Future<void> updateProfile(String uid, Map<String, dynamic> fields) async {
    state = const AsyncLoading();
    try {
      await ref.read(authRepositoryProvider).updateProfile(uid, fields);
      state = const AsyncData(null);
    } on AppException catch (e) {
      state = AsyncError(e, StackTrace.current);
      rethrow;
    }
  }

  // Simpan FCM token baru ke Firestore.
  Future<void> updateFcmToken(String uid, String token) async {
    state = const AsyncLoading();
    try {
      await ref.read(authRepositoryProvider).updateFcmToken(uid, token);
      state = const AsyncData(null);
    } on AppException catch (e) {
      state = AsyncError(e, StackTrace.current);
      rethrow;
    }
  }
}

final profileActionsProvider =
    AsyncNotifierProvider<ProfileActionsNotifier, void>(
  ProfileActionsNotifier.new,
);
