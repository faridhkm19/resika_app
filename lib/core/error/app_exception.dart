// Hierarki exception terpusat untuk seluruh lapisan aplikasi.
// Gunakan kelas ini sebagai tipe yang di-throw dan di-catch di repository
// dan service layer, agar UI bisa merespons setiap jenis kegagalan dengan
// pesan yang spesifik dan bermakna bagi pengguna.

abstract class AppException implements Exception {
  final String message;
  final String? code;

  const AppException(this.message, {this.code});

  @override
  String toString() => 'AppException: $message (code: $code)';
}

// Gagal karena tidak ada koneksi internet
class NetworkException extends AppException {
  const NetworkException()
      : super('Tidak ada koneksi internet. Periksa koneksi dan coba lagi.');
}

// Dokumen atau resource yang dicari tidak ditemukan di Firestore
class NotFoundException extends AppException {
  const NotFoundException(String resource) : super('$resource tidak ditemukan.');
}

// Pengguna tidak punya izin untuk melakukan operasi ini
class PermissionException extends AppException {
  const PermissionException()
      : super('Kamu tidak memiliki akses untuk melakukan operasi ini.');
}

// Saldo ResiCoin tidak mencukupi untuk operasi ini
class InsufficientBalanceException extends AppException {
  const InsufficientBalanceException(int current, int required)
      : super(
          'Saldo ResiCoin tidak cukup. Saldo saat ini: $current, dibutuhkan: $required.',
        );
}

// Operasi yang sama sudah pernah dilakukan sebelumnya (idempotency guard)
class DuplicateOperationException extends AppException {
  const DuplicateOperationException()
      : super('Operasi ini sudah pernah dilakukan sebelumnya.');
}

// Data yang dimasukkan tidak memenuhi aturan validasi
class ValidationException extends AppException {
  const ValidationException(String detail) : super('Validasi gagal: $detail');
}

// Terjadi kesalahan yang tidak terduga dan tidak bisa dikategorikan
class UnexpectedException extends AppException {
  const UnexpectedException()
      : super('Terjadi kesalahan yang tidak terduga. Coba lagi nanti.');
}
