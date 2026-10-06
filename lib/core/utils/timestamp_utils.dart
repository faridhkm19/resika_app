import 'package:cloud_firestore/cloud_firestore.dart';

// Utilitas konversi timestamp antara Firestore Timestamp dan DateTime Dart.
// Dipakai di semua model class untuk menghindari duplikasi logika parsing.
class TimestampUtils {
  TimestampUtils._();

  // Konversi nilai Firestore (bisa Timestamp atau DateTime) ke DateTime nullable.
  // Mengembalikan null jika nilai kosong atau tipe tidak dikenali.
  static DateTime? toDateTime(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  // Sama seperti toDateTime tapi mengembalikan DateTime.now() sebagai fallback
  // agar field wajib tidak perlu dideklarasikan nullable di model class.
  static DateTime toDateTimeOrNow(dynamic value) {
    return toDateTime(value) ?? DateTime.now();
  }

  // Konversi DateTime Dart ke Firestore Timestamp untuk operasi write.
  static Timestamp fromDateTime(DateTime dateTime) {
    return Timestamp.fromDate(dateTime);
  }
}
