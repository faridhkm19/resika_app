import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/repository_providers.dart';
import '../domain/user_model.dart';

// Stream UID user yang sedang login, atau null jika tidak ada.
// Digunakan sebagai sinyal perubahan auth agar provider data lain
// dapat di-rebuild secara otomatis saat user logout/login.
final authStateProvider = StreamProvider<String?>((ref) {
  return ref.watch(authRepositoryProvider).watchAuthState();
});

// Stream profil user yang sedang login secara real-time dari Firestore.
// Null jika belum login.
final currentUserProvider = StreamProvider<UserModel?>((ref) {
  return ref.watch(authRepositoryProvider).watchCurrentUser();
});

// Stream seluruh daftar pengguna. Digunakan di halaman direktori operator.
final allUsersProvider = StreamProvider<List<UserModel>>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(authRepositoryProvider).watchAllUsers();
});

// Fetch profil user berdasarkan UID. FutureProvider.family untuk parameterisasi.
final userByIdProvider = FutureProvider.family<UserModel?, String>((ref, uid) {
  return ref.watch(authRepositoryProvider).getUserById(uid);
});
