# Analisis Project: Resika App

Dokumen ini disusun berdasarkan analisis langsung terhadap *source code* yang terdapat di direktori `c:\ProjectResika\resika_app`.

## 1. IDENTITAS PROJECT
- **Nama/Judul Project**: resika_app (Resika)
- **Jenis Aplikasi**: Mobile Application (dikembangkan menggunakan Flutter, dapat berjalan di Android/iOS).
- **Tujuan/Masalah yang Diselesaikan**: Aplikasi ini adalah platform *waste management* (manajemen sampah) atau pengelolaan Bank Sampah digital. Tujuannya adalah memfasilitasi pengguna untuk menemukan bank sampah terdekat, mempelajari cara daur ulang (edukasi/green tips), dan melakukan pemesanan penjemputan sampah (*pickup booking*) ke lokasi pengguna.

*(Bukti: Ditemukan di `README.md`, `pubspec.yaml`, serta nama-nama file seperti `waste_bank_directory_screen.dart` dan `pickup_waste_screen.dart`)*.

## 2. TECH STACK
- **Bahasa Pemrograman Utama**: Dart
- **Framework/Library Utama**: 
  - **Flutter** (Framework UI Utama)
  - **Firebase Core & Auth** (`firebase_core`, `firebase_auth`) - Untuk Autentikasi pengguna.
  - **Supabase Flutter** (`supabase_flutter`) - Digunakan khusus untuk *Storage* (penyimpanan file foto sampah).
  - **Geolokasi & Pemetaan**: `geolocator`, `flutter_map`, `latlong2` - Untuk fitur direktori map bank sampah.
- **Database**: 
  - **Firebase Cloud Firestore** (`cloud_firestore`) - Sebagai database utama penyimpan data operasional.
- **Cara Koneksi ke Database**: Menggunakan *Native SDK* / *BaaS SDK* (Backend as a Service) bawaan Firebase (`FirebaseFirestore.instance`) dan Supabase (`Supabase.instance.client`). Pendekatan ini menggunakan query NoSQL berbasis *document* alih-alih ORM relasional tradisional.

*(Bukti: Ditemukan di file `pubspec.yaml` bagian `dependencies` dan inisialisasi di `lib/main.dart`)*.

## 3. ARSITEKTUR
- **Pola Arsitektur**: Teridentifikasi menggunakan pola *Feature/Screen-based Layering* yang umum pada Flutter tingkat dasar-menengah (mirip dengan MVC di mana UI dan Logic tergabung dalam stateful widgets) dengan dukungan layer *Services* untuk komputasi background. 
- **Struktur Folder Utama**:
  - `lib/` : Direktori utama source code Dart.
  - `lib/services/` : Berisi layanan bisnis dan background processing, seperti `tracking_simulator.dart` yang menangani multi-timer background simulation dan sinkronisasi geospasial real-time. *(1 file)*
  - `lib/screens/` : Berisi komponen *View/Controller* utama untuk setiap halaman. *(28 file)* Daftar lengkap:
    - Auth & Onboarding: `onboarding_screen.dart`, `sign_up_login_sheet.dart`, `role_selection_screen.dart`, `sign_up_phone_screen.dart`, `sign_up_otp_screen.dart`, `sign_up_email_screen.dart`, `sign_up_password_screen.dart`, `verify_success_screen.dart`, `login_screen.dart`, `login_success_screen.dart`, `complete_biodata_screen.dart`, `setting_goals_screen.dart`
    - Main Navigation: `main_navigation_screen.dart`
    - Home, Activity, Profile: `home_screen.dart`, `activity_screen.dart`, `profile_screen.dart` (placeholder)
    - Waste Bank: `waste_bank_directory_screen.dart`, `waste_bank_full_map_screen.dart`
    - Pickup Flow: `pickup_waste_screen.dart`, `pickup_location_screen.dart`, `pickup_address_map_screen.dart`, `pickup_checkout_screen.dart` (placeholder), `pickup_confirmation_screen.dart` (placeholder), `pickup_booking_success_screen.dart`, `live_tracking_screen.dart`
    - Informasional (placeholder): `recycling_screen.dart`, `resi_coin_screen.dart`, `green_tips_screen.dart`
  - `lib/widgets/` : Berisi komponen UI modular yang dapat digunakan kembali (*reusable components*). *(7 file)*: `gradient_continue_button.dart`, `resika_text_field.dart`, `resika_page_header.dart`, `resika_back_button.dart`, `resika_help_button.dart`, `resika_selectable_option.dart`, `pickup_summary_sheet.dart`
  - `assets/icons/` : Berisi 5 file PNG (Logo Resika App.png, pick_up.png, recycling.png, resi_coins.png, green_tips.png)

*(Bukti: Terlihat dari struktur direktori `c:\ProjectResika\resika_app\lib`)*.

## 4. FITUR UTAMA
Berdasarkan struktur *route* dan nama file di dalam folder `lib/screens/`, fitur utama aplikasi ini meliputi:
- **Autentikasi & Profiling**: Pendaftaran bertahap (Phone, Email, Password, OTP), Login persisten dengan Firebase Auth stream, pengaturan biodata, dan pemilihan peran/role pengguna (`sign_up_*_screen.dart`, `login_screen.dart`, `complete_biodata_screen.dart`).
- **Waste Bank Directory**: Peta interaktif dan daftar bank sampah yang terintegrasi dengan geolokasi (`waste_bank_directory_screen.dart`, `waste_bank_full_map_screen.dart`).
- **Pickup Booking / Penjemputan Sampah**: Alur end-to-end mulai dari mendata jenis/foto sampah (`pickup_waste_screen.dart`), memilih lokasi penjemputan via peta interaktif (`pickup_address_map_screen.dart` dengan geocoding Nominatim & GPS), mengisi detail jadwal (`pickup_location_screen.dart`), hingga konfirmasi pemesanan (`pickup_summary_sheet.dart`). Status awal pesanan adalah `pending_acceptance`.
- **Live Tracking & State Simulation**: Simulasi pergerakan armada secara real-time bolak-balik dari TPS terdekat ke titik penjemputan, estimasi waktu dinamis, dan pembatalan pesanan seketika (`live_tracking_screen.dart`, `tracking_simulator.dart`).
- **Activity & History Management**: Pemantauan transaksi real-time dengan 3 tab (Riwayat, Proses, Jadwal), filter tipe kendaraan ternormalisasi, dan filter status penyelesaian (`activity_screen.dart`).
- **Edukasi & Gamifikasi**: Fitur tips lingkungan, panduan daur ulang, setting target (goals), dan poin pengguna/Resi Coin (`green_tips_screen.dart`, `recycling_screen.dart`, `setting_goals_screen.dart`, `resi_coin_screen.dart`).

## 5. STRUKTUR DAN QUERY DATABASE
Meskipun menggunakan NoSQL (Firestore) yang tidak menggunakan tabel relasional kaku, teridentifikasi beberapa *Collections* (setara Tabel) dan relasi antar dokumen (berdasarkan file `.dart`):

**Daftar Collections:**
- `users`: Menyimpan profil pengguna, kontak, dan target (goals).
- `waste_banks`: Menyimpan data bank sampah, koordinat `location_geopoint` (tipe `GeoPoint`), alamat, dan status aktif.
- `pickup_requests`: Menyimpan data transaksi penjemputan sampah. Memiliki relasi *One-to-Many* dengan `users` melalui atribut `user_id`, serta subcollection `tracking_logs` untuk riwayat titik posisi kendaraan.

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

## 6. POIN TEKNIS YANG BISA DITONJOLKAN DI CV
Berikut adalah beberapa poin tindakan (*action verbs*) yang dapat Anda cantumkan di CV, yang merangkum nilai kompleksitas teknis dari project ini:

- **Merancang dan membangun** aplikasi *mobile* manajemen bank sampah menggunakan framework **Flutter (Dart)** dengan penerapan arsitektur *Component-Based* / *Screen-Based Layering* dan *Service Layer*.
- **Mengimplementasikan** sistem autentikasi multi-tahap, sesi persisten via `authStateChanges()`, dan manajemen basis data *real-time* berbasis NoSQL menggunakan ekosistem **Firebase (Auth & Cloud Firestore)**.
- **Membangun** fitur *Location-Based Services* dengan mengintegrasikan **Flutter Map**, kueri data geospasial (`GeoPoint`), algoritma *linear interpolation* (Lerp), dan reverse geocoding via OpenStreetMap/Nominatim.
- **Mengembangkan** sistem simulasi pelacakan armada (*Live GPS Tracking Simulation*) berbasis *multi-timer asynchronous* yang berjalan mandiri di background dan sinkron secara real-time ke Firestore.
- **Mengembangkan** alur transaksional pemesanan penjemputan sampah (*pickup booking*) yang mengintegrasikan penyimpanan dokumen kompleks di Firestore dan manajemen unggah *multi-file* foto ke **Supabase Storage**.
- **Melakukan optimasi** performa pembacaan database pada fitur pencarian dan validasi *form* menggunakan fungsi kuota pencarian spesifik (`.limit()` dan *conditional checking*).
