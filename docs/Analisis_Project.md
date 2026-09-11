# Analisis Project: Resika App

Dokumen ini disusun berdasarkan analisis langsung terhadap *source code* yang terdapat di direktori `c:\\ProjectResika\\resika_app`.

## 1. IDENTITAS PROJECT
- **Nama/Judul Project**: resika_app (Resika)
- **Jenis Aplikasi**: Mobile Application (dikembangkan menggunakan Flutter, dapat berjalan di Android/iOS).
- **Tujuan/Masalah yang Diselesaikan**: Aplikasi ini adalah platform *waste management* (manajemen sampah) atau pengelolaan Bank Sampah digital. Tujuannya adalah memfasilitasi pengguna untuk menemukan bank sampah terdekat, mempelajari cara daur ulang (edukasi/green tips), melakukan pemesanan penjemputan sampah (*pickup booking*), serta mengumpulkan dan mengelola ResiCoin sebagai insentif daur ulang.

*(Bukti: Ditemukan di `README.md`, `pubspec.yaml`, serta nama-nama file seperti `waste_bank_directory_screen.dart`, `recycling_screen.dart`, dan `resi_coin_screen.dart`)*.

## 2. TECH STACK
- **Bahasa Pemrograman Utama**: Dart
- **Framework/Library Utama**:
  - **Flutter** (Framework UI Utama)
  - **Firebase Core & Auth** (`firebase_core`, `firebase_auth`) - Untuk Autentikasi pengguna.
  - **Cloud Firestore** (`cloud_firestore`) - Database utama NoSQL.
  - **Firebase Messaging** (`firebase_messaging`) - Push notification via FCM.
  - **Supabase Flutter** (`supabase_flutter`) - Digunakan khusus untuk *Storage* (penyimpanan file foto sampah dan profil).
  - **Geolokasi & Pemetaan**: `geolocator`, `flutter_map`, `latlong2` - Untuk fitur direktori map bank sampah.
  - **Kriptografi**: `crypto` - Hashing SHA-256 untuk PIN pengguna.
  - **Cache Gambar**: `cached_network_image` - Cache gambar dari jaringan.
- **Database**:
  - **Firebase Cloud Firestore** (`cloud_firestore`) - Sebagai database utama penyimpan data operasional.
- **Cara Koneksi ke Database**: Menggunakan *Native SDK* / *BaaS SDK* (Backend as a Service) bawaan Firebase (`FirebaseFirestore.instance`) dan Supabase (`Supabase.instance.client`). Pendekatan ini menggunakan query NoSQL berbasis *document* alih-alih ORM relasional tradisional.

*(Bukti: Ditemukan di file `pubspec.yaml` bagian `dependencies` dan inisialisasi di `lib/main.dart`)*.

## 3. ARSITEKTUR
- **Pola Arsitektur**: Teridentifikasi menggunakan pola *Feature/Screen-based Layering* yang umum pada Flutter tingkat dasar-menengah (mirip dengan MVC di mana UI dan Logic tergabung dalam stateful widgets) dengan dukungan layer *Services* untuk komputasi background dan logika bisnis yang lebih kompleks.
- **Struktur Folder Utama**:
  - `lib/` : Direktori utama source code Dart.
  - `lib/services/` : Berisi layanan bisnis dan background processing. *(2 file)*
    - `tracking_simulator.dart` — menangani multi-timer background simulation dan sinkronisasi geospasial real-time.
    - `recycling_reward_service.dart` — memproses reward daur ulang secara atomik via Firestore Transaction (guard idempotency, increment breakdown, update saldo & eco_score, catat transaksi).
  - `lib/screens/` : Berisi komponen *View/Controller* utama untuk setiap halaman. *(32 file)* Daftar lengkap:
    - Auth & Onboarding: `onboarding_screen.dart`, `sign_up_login_sheet.dart`, `role_selection_screen.dart`, `sign_up_phone_screen.dart`, `sign_up_otp_screen.dart`, `sign_up_email_screen.dart`, `sign_up_password_screen.dart`, `sign_up_pin_screen.dart`, `verify_success_screen.dart`, `login_screen.dart`, `login_success_screen.dart`, `complete_biodata_screen.dart`, `personal_info_screen.dart`, `setting_goals_screen.dart`
    - Main Navigation: `main_navigation_screen.dart`
    - Home, Activity, Profile: `home_screen.dart`, `activity_screen.dart`, `profile_screen.dart` (placeholder)
    - Waste Bank: `waste_bank_directory_screen.dart`, `waste_bank_full_map_screen.dart`
    - Pickup Flow: `pickup_waste_screen.dart`, `pickup_location_screen.dart`, `pickup_address_map_screen.dart`, `pickup_booking_success_screen.dart`, `live_tracking_screen.dart`
    - Recycling Flow: `recycling_screen.dart`, `recycling_report_screen.dart`, `recycling_pending_screen.dart`
    - ResiCoin: `resi_coin_screen.dart`, `voucher_screen.dart`, `transfer_resicoin_screen.dart`
    - Placeholder: `green_tips_screen.dart`
  - `lib/widgets/` : Berisi komponen UI modular yang dapat digunakan kembali (*reusable components*). *(7 file)*: `gradient_continue_button.dart`, `resika_text_field.dart`, `resika_page_header.dart`, `resika_back_button.dart`, `resika_help_button.dart`, `resika_selectable_option.dart`, `pickup_summary_sheet.dart`
  - `assets/icons/` : Berisi 6 file PNG (Logo Resika App.png, pick_up.png, recycling.png, resi_coins.png, waste_bank.png, green_tips.png)
  - `assets/banner/` : Berisi 5 file WebP untuk banner carousel di HomeScreen (gambar lokal, bukan URL jaringan)

*(Bukti: Terlihat dari struktur direktori `c:\\ProjectResika\\resika_app\\lib` dan `assets`)*.

## 4. FITUR UTAMA
Berdasarkan struktur *route* dan nama file di dalam folder `lib/screens/`, fitur utama aplikasi ini meliputi:
- **Autentikasi & Profiling**: Pendaftaran bertahap (Phone, Email, Password, OTP, PIN 6 digit dengan SHA-256 hash), Login persisten dengan Firebase Auth stream, pengaturan biodata, informasi personal, dan pemilihan peran/role pengguna.
- **Waste Bank Directory**: Peta interaktif dan daftar bank sampah yang terintegrasi dengan geolokasi (`waste_bank_directory_screen.dart`, `waste_bank_full_map_screen.dart`).
- **Pickup Booking / Penjemputan Sampah**: Alur end-to-end mulai dari mendata jenis/foto sampah (`pickup_waste_screen.dart`), memilih lokasi penjemputan via peta interaktif (`pickup_address_map_screen.dart` dengan geocoding Nominatim & GPS), mengisi detail jadwal (`pickup_location_screen.dart`), hingga konfirmasi pemesanan (`pickup_summary_sheet.dart`). Status awal pesanan adalah `pending_acceptance`.
- **Live Tracking & State Simulation**: Simulasi pergerakan armada secara real-time bolak-balik dari TPS terdekat ke titik penjemputan, estimasi waktu dinamis, dan pembatalan pesanan seketika (`live_tracking_screen.dart`, `tracking_simulator.dart`).
- **Activity & History Management**: Pemantauan transaksi real-time dengan 3 tab (Riwayat, Proses, Jadwal), filter tipe kendaraan ternormalisasi, dan filter status penyelesaian (`activity_screen.dart`).
- **Daur Ulang & ResiCoin**: Alur kamera end-to-end (`recycling_screen.dart` → `recycling_report_screen.dart` → `recycling_pending_screen.dart`), reward atomik via `RecyclingRewardService`, saldo & riwayat ResiCoin (`resi_coin_screen.dart`), penukaran voucher (`voucher_screen.dart`), dan transfer P2P (`transfer_resicoin_screen.dart`).

## 5. STRUKTUR DAN QUERY DATABASE
Meskipun menggunakan NoSQL (Firestore) yang tidak menggunakan tabel relasional kaku, teridentifikasi beberapa *Collections* (setara Tabel) dan relasi antar dokumen:

**Daftar Collections:**
- `users`: Menyimpan profil pengguna, kontak, target (goals), saldo ResiCoin, eco score, level, dan breakdown daur ulang.
- `waste_banks`: Menyimpan data bank sampah, koordinat `location_geopoint` (tipe `GeoPoint`), alamat, dan status aktif.
- `pickup_requests`: Menyimpan data transaksi penjemputan sampah. Memiliki relasi *One-to-Many* dengan `users` melalui atribut `user_id`, serta subcollection `tracking_logs` untuk riwayat titik posisi kendaraan.
- `recycling_reports`: Menyimpan laporan daur ulang dengan status verifikasi dan data reward koin.
- `resicoin_transactions`: Riwayat seluruh transaksi koin (earn, redeem, transfer) sebagai top-level collection.
- `vouchers`: Master data voucher yang bisa ditukar dengan ResiCoin.
- `level_config`: Konfigurasi threshold level berdasarkan eco score.
- `green_tips`: CMS dinamis untuk artikel edukasi lingkungan.

**Contoh Query Teridentifikasi:**

**1. Query Fetch Data Lokasi dengan Filtering** (berada di `lib/screens/waste_bank_directory_screen.dart`)
```dart
final snapshot = await FirebaseFirestore.instance
    .collection('waste_banks')
    .where('is_active', isEqualTo: true)
    .get();
```
*Fungsi:* Mengambil daftar bank sampah dari koleksi `waste_banks`. Query ini menggunakan metode `.where()` untuk melakukan *filtering*, sehingga hanya bank sampah yang berstatus aktif (`is_active: true`) yang dimuat ke dalam memori aplikasi dan ditampilkan di peta.

**2. Query Real-Time Stream Tracking Logs** (berada di `lib/screens/live_tracking_screen.dart`)
```dart
FirebaseFirestore.instance
    .collection('pickup_requests')
    .doc(requestId)
    .collection('tracking_logs')
    .orderBy('timestamp', descending: true)
    .limit(1)
    .snapshots();
```
*Fungsi:* Memantau pergerakan armada secara real-time via stream snapshot. Dengan `orderBy('timestamp', descending: true)` dan `limit(1)`, aplikasi selalu menerima posisi terkini kendaraan untuk diperbarui pada peta OpenStreetMap secara presisi.

**3. Query Penyimpanan Data Transaksional dengan Tipe Kompleks** (berada di `lib/widgets/pickup_summary_sheet.dart`)
```dart
final docRef = await FirebaseFirestore.instance
    .collection('pickup_requests')
    .add({
        'user_id':                  uid,
        'contact_name':             contactName,
        'waste_items':              wasteItems, // Tipe: Map
        'waste_photo_urls':         wastePhotoUrls, // Tipe: List<String>
        'status':                   'pending_acceptance',
        'created_at':               FieldValue.serverTimestamp(),
    });
```
*Fungsi:* Merupakan representasi dari *insert query* untuk mencatat transaksi pesanan baru. Query ini kompleks karena membungkus berbagai tipe data NoSQL, termasuk data bersarang (*nested data*) berbentuk `Map` dan *array* (`List`), serta menggunakan `FieldValue.serverTimestamp()`.

**4. Firestore Transaction Atomik untuk Reward Daur Ulang** (berada di `lib/services/recycling_reward_service.dart`)
```dart
await _db.runTransaction((tx) async {
  // Baca laporan (guard idempotency)
  // Baca data user
  // Hitung level & reward
  tx.update(reportRef, {'coin_awarded': coins, 'verified_at': ...});
  tx.update(userRef, {
    'recycling_breakdown': breakdown,
    'resicoin_balance': balance + coins,
    'eco_score': FieldValue.increment(coins),
  });
  tx.set(_db.collection('resicoin_transactions').doc(), {...});
});
```
*Fungsi:* Memproses reward daur ulang secara atomik. Semua operasi baca dan tulis terjadi dalam satu transaksi, memastikan konsistensi data meskipun ada kegagalan di tengah proses. Guard idempotency mencegah reward diberikan lebih dari sekali untuk satu laporan.

## 6. POIN TEKNIS YANG BISA DITONJOLKAN DI CV
Berikut adalah beberapa poin tindakan (*action verbs*) yang dapat Anda cantumkan di CV, yang merangkum nilai kompleksitas teknis dari project ini:

- **Merancang dan membangun** aplikasi *mobile* manajemen bank sampah menggunakan framework **Flutter (Dart)** dengan penerapan arsitektur *Component-Based* / *Screen-Based Layering* dan *Service Layer*.
- **Mengimplementasikan** sistem autentikasi multi-tahap (Phone, Email, Password, OTP, PIN dengan SHA-256 hash), sesi persisten via `authStateChanges()`, dan manajemen basis data *real-time* berbasis NoSQL menggunakan ekosistem **Firebase (Auth & Cloud Firestore)**.
- **Membangun** fitur *Location-Based Services* dengan mengintegrasikan **Flutter Map**, kueri data geospasial (`GeoPoint`), algoritma *linear interpolation* (Lerp), dan reverse geocoding via OpenStreetMap/Nominatim.
- **Mengembangkan** sistem simulasi pelacakan armada (*Live GPS Tracking Simulation*) berbasis *multi-timer asynchronous* yang berjalan mandiri di background dan sinkron secara real-time ke Firestore.
- **Mengimplementasikan** alur daur ulang end-to-end berbasis kamera dengan upload foto background ke Supabase Storage dan pemrosesan reward atomik menggunakan **Firestore Transaction** (guard idempotency, increment terstruktur, pencatatan riwayat transaksi).
- **Mengembangkan** alur transaksional pemesanan penjemputan sampah (*pickup booking*) yang mengintegrasikan penyimpanan dokumen kompleks di Firestore dan manajemen unggah *multi-file* foto ke **Supabase Storage**.
- **Melakukan optimasi** performa pembacaan database pada fitur pencarian dan validasi *form* menggunakan fungsi kuota pencarian spesifik (`.limit()` dan *conditional checking*).
