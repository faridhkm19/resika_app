import '../domain/user_model.dart';

// Kontrak akses data untuk Firebase Authentication dan collection users.
// Keduanya digabung karena dalam konteks aplikasi ini selalu digunakan bersama.
abstract class AuthRepository {
  // Dengarkan perubahan dokumen Firestore user yang sedang login secara real-time.
  // Menggabungkan authStateChanges() dengan snapshot Firestore.
  // Null jika tidak ada user yang login.
  Stream<UserModel?> watchCurrentUser();

  // Dengarkan state auth (UID user yang login atau null).
  Stream<String?> watchAuthState();

  // Dengarkan dokumen user berdasarkan UID secara real-time.
  Stream<UserModel?> watchUserById(String uid);

  // Ambil data user yang sedang login (one-time fetch).
  // Null jika tidak ada user login atau dokumen tidak ditemukan.
  Future<UserModel?> getCurrentUser();

  // Ambil data user berdasarkan UID. Digunakan operator untuk melihat detail user.
  // Null jika tidak ditemukan.
  Future<UserModel?> getUserById(String uid);

  // Update field tertentu di dokumen user. Menggunakan merge sehingga field lain tidak terhapus.
  // Field updated_at diperbarui secara otomatis dengan server timestamp.
  Future<void> updateProfile(String uid, Map<String, dynamic> fields);

  // Cari user berdasarkan nomor telepon. Digunakan di fitur Transfer ResiCoin.
  // Null jika tidak ada hasil.
  Future<UserModel?> searchUserByPhone(String phoneNumber);

  // Dengarkan seluruh daftar user secara real-time. Digunakan di direktori pengguna operator.
  Stream<List<UserModel>> watchAllUsers();

  // Simpan FCM token ke field fcm_token di dokumen user.
  Future<void> updateFcmToken(String uid, String token);
}
