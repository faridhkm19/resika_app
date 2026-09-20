# Architecture Document
## Resika App — Wave 2

---

## 1. Gambaran Umum Arsitektur

Resika App dibangun menggunakan **Flutter** dengan pendekatan **Screen-Based Layering**, pola yang umum dan efektif untuk skala proyek mobile tingkat menengah. Ide dasarnya sederhana: setiap layar bertanggung jawab atas tampilan dan logika fetch data-nya sendiri, sementara komponen UI yang dipakai berulang dipisahkan ke folder `widgets/` agar tidak ditulis ulang di setiap layar.

Arsitektur ini dipilih karena beberapa pertimbangan praktis:

1. **Mudah ditelusuri.** Ketika ada bug di layar tertentu, langsung bisa masuk ke file screen yang bersangkutan tanpa perlu menelusuri banyak lapisan abstraksi.
2. **Cepat untuk dibangun.** Di tahap awal MVP, kecepatan iterasi lebih penting daripada pemisahan lapisan yang sempurna.
3. **Cocok untuk tim kecil.** Tidak membutuhkan konvensi kompleks yang harus dipahami dan diikuti oleh banyak orang.

Untuk keperluan backend, Resika App mengadopsi pendekatan **BaaS (Backend as a Service)** dengan dua layanan cloud: **Firebase** untuk autentikasi, database, dan notifikasi, serta **Supabase** khusus untuk penyimpanan file foto. Tidak ada server custom yang dikelola secara mandiri; seluruh infrastruktur backend dikelola oleh penyedia layanan tersebut.

---

## 2. Topologi Sistem

Resika App beroperasi dalam arsitektur client-cloud yang terbagi ke dalam tiga lapisan utama:

**Lapisan Client (Flutter App)**
Aplikasi Flutter yang berjalan di perangkat pengguna (Android/iOS). Semua interaksi pengguna terjadi di sini, mulai dari tampilan hingga pengiriman data ke layanan cloud.

**Lapisan BaaS (Backend as a Service)**
Dua layanan cloud yang berfungsi sebagai backend:
- **Firebase** (Google): menangani autentikasi pengguna, database Firestore, dan push notification via FCM.
- **Supabase**: menangani penyimpanan file foto sampah dan foto profil, menggantikan Firebase Storage yang membutuhkan Blaze Plan (kartu kredit).

**Lapisan Service (Client-Side)**
Logika bisnis yang lebih kompleks dipisahkan ke dalam kelas service di `lib/services/`. Di Wave 1, ada dua service:
- `TrackingSimulator`: mengelola simulasi pergerakan kendaraan di background dengan multi-timer asinkron.
- `RecyclingRewardService`: memproses reward daur ulang secara atomik via Firestore Transaction, sebagai pengganti sementara Cloud Function yang belum di-deploy.

Pemisahan ini penting agar logika yang kompleks tidak tercampur dengan kode UI layar.

---

## 3. Struktur Folder Project

```
resika_app/
├── lib/
│   ├── main.dart                     <- Entry point: inisialisasi Firebase + Supabase, router sesi via authStateChanges
│   ├── firebase_options.dart         <- Konfigurasi Firebase per platform (auto-generated)
│   ├── services/                     <- Service & Background Logic — 2 file
│   │   ├── tracking_simulator.dart   <- Simulator GPS bolak-balik TPS-User, background listener, multi-timer
│   │   └── recycling_reward_service.dart <- Firestore Transaction atomik untuk reward daur ulang
│   ├── screens/                      <- Semua layar aplikasi (View + Logic) — 32 file
│   │   ├── onboarding_screen.dart
│   │   ├── sign_up_login_sheet.dart  <- Bottom sheet dari Onboarding (entry point sign up #1)
│   │   ├── role_selection_screen.dart <- Menampilkan 3 role; hanya Resident yang enabled
│   │   ├── sign_up_phone_screen.dart
│   │   ├── sign_up_otp_screen.dart   <- OTP simulasi; kode digenerate random & dioper via constructor
│   │   ├── sign_up_email_screen.dart
│   │   ├── sign_up_password_screen.dart
│   │   ├── sign_up_pin_screen.dart   <- Buat PIN 6-digit (SHA-256 hash → Firestore pin_hash), single-screen 2 langkah
│   │   ├── verify_success_screen.dart
│   │   ├── login_screen.dart         <- Entry point sign up #2 via tombol "Create New Account"
│   │   ├── login_success_screen.dart
│   │   ├── complete_biodata_screen.dart
│   │   ├── personal_info_screen.dart <- Layar edit informasi personal pengguna
│   │   ├── setting_goals_screen.dart
│   │   ├── main_navigation_screen.dart <- 3 Tab Navigasi, inisialisasi listener global tracking
│   │   ├── home_screen.dart          <- Beranda: header gradien realtime, banner lokal WebP, grid layanan, search
│   │   ├── activity_screen.dart      <- 3 Tab (Riwayat, Proses, Jadwal) dengan filter kendaraan & status
│   │   ├── profile_screen.dart       <- Tampilan profil fungsional dengan level dan menu edit
│   │   ├── waste_bank_directory_screen.dart
│   │   ├── waste_bank_full_map_screen.dart
│   │   ├── pickup_waste_screen.dart
│   │   ├── pickup_location_screen.dart
│   │   ├── pickup_address_map_screen.dart <- Peta interaktif pemilihan alamat (Nominatim geocoding, GPS, reverse geocoding)
│   │   ├── pickup_booking_success_screen.dart <- Status pending_acceptance real-time via StreamBuilder
│   │   ├── live_tracking_screen.dart  <- Peta pelacakan real-time, rute dinamis, dialog pembatalan
│   │   ├── recycling_screen.dart     <- Level progress per-level, FAB kamera, indikator daur ulang per level
│   │   ├── recycling_report_screen.dart <- Formulir laporan: foto fullscreen + card overlay (dropdown 7 kategori)
│   │   ├── recycling_pending_screen.dart <- Status verifikasi real-time via StreamBuilder (pending/approved/rejected)
│   │   ├── resi_coin_screen.dart     <- Saldo ResiCoin (realtime stream), breakdown per kategori, riwayat transaksi
│   │   ├── voucher_screen.dart       <- Daftar voucher aktif dari `vouchers`, penukaran koin dengan Firestore Transaction
│   │   ├── transfer_resicoin_screen.dart <- Transfer koin antar pengguna via nomor HP, Firestore Transaction atomik
│   │   ├── green_tips_list_screen.dart <- Daftar Tips Hijau dengan filter kategori
│   │   ├── green_tip_detail_screen.dart <- Halaman baca detail Tips Hijau
│   │   ├── operator_navigation_screen.dart <- Shell operator 5-tab (Wave 2): Beranda, Penjemputan, Daur Ulang, Users, Profil; inisialisasi FCM
│   │   ├── operator_home_screen.dart   <- Dashboard metrik real-time: 4 kartu statistik + jadwal penjemputan hari ini
│   │   ├── operator_pickup_list_screen.dart <- Daftar semua pickup request dengan filter chip status (Semua/Menunggu/Berjalan/Selesai)
│   │   ├── operator_pickup_detail_screen.dart <- Detail pickup: thumbnail foto sampah, info warga, jadwal, pilih kendaraan, update status
│   │   ├── operator_recycling_list_screen.dart <- 2 tab (Menunggu/Riwayat), thumbnail CachedNetworkImage 64×64, chip status
│   │   ├── operator_recycling_detail_screen.dart <- Foto 220px fullscreen, badge status real-time, Setujui + Tolak (bottom sheet alasan)
│   │   ├── operator_users_screen.dart  <- 2 sub-tab (Pengguna/Kurir), search bar rounded pill, filter local memory
│   │   ├── operator_profile_screen.dart <- Header gradien, avatar, badge Operator, menu tile, logout dengan dialog konfirmasi
│   │   └── operator_edit_profile_screen.dart <- Edit nama & HP, email read-only, simpan ke Firestore dengan merge
│   └── widgets/                      <- Komponen UI reusable — 7 file

│       ├── gradient_continue_button.dart
│       ├── resika_text_field.dart
│       ├── resika_page_header.dart
│       ├── resika_back_button.dart
│       ├── resika_help_button.dart
│       ├── resika_selectable_option.dart
│       └── pickup_summary_sheet.dart  <- PickupSummarySheet, _VehicleSelectorSheet, _PaymentSelectorSheet
├── assets/
│   ├── icons/                        <- Ikon layanan di HomeScreen (6 file PNG)
│   │   ├── Logo Resika App.png
│   │   ├── pick_up.png
│   │   ├── recycling.png
│   │   ├── resi_coins.png
│   │   ├── waste_bank.png
│   │   └── green_tips.png
│   └── banner/                       <- Gambar banner carousel lokal (5 file WebP)
│       ├── gambardaurulang.webp
│       ├── gambargogreen.webp
│       ├── gambarlingkungan.webp
│       ├── gambarsampahplastik.webp
│       └── gambarzerowaste.webp
├── android/                          <- Konfigurasi platform Android
├── ios/                              <- Konfigurasi platform iOS
├── pubspec.yaml                      <- Dependency management
├── firebase.json                     <- Konfigurasi Firebase CLI
└── analysis_options.yaml             <- Aturan lint Dart
```

Pemisahan `screens/` dan `widgets/` mengikuti prinsip reusability yang sederhana: kalau sebuah komponen UI muncul di lebih dari satu layar, ia dipindahkan ke `widgets/`. Kalau hanya dipakai di satu layar, ia tetap berada di dalam file screen yang bersangkutan sebagai widget private.

---

## 4. Stack Teknologi

### Framework dan Bahasa

| Teknologi | Versi | Peran |
|---|---|---|
| Flutter | SDK terbaru | Framework UI utama untuk Android dan iOS |
| Dart | ^3.12.2 | Bahasa pemrograman |

### Dependency Utama

| Package | Versi | Fungsi |
|---|---|---|
| `firebase_core` | ^4.11.0 | Inisialisasi Firebase di Flutter |
| `firebase_auth` | ^6.5.4 | Autentikasi pengguna (email/password) |
| `cloud_firestore` | ^6.6.0 | Database NoSQL utama |
| `firebase_messaging` | ^16.4.1 | Push notification via FCM |
| `supabase_flutter` | ^2.16.0 | Storage foto (pengganti Firebase Storage) |
| `geolocator` | ^13.0.1 | Akses GPS perangkat untuk jarak bank sampah |
| `flutter_map` | ^8.1.1 | Peta interaktif berbasis OpenStreetMap |
| `latlong2` | ^0.9.1 | Representasi koordinat geografis |
| `image_picker` | ^1.2.3 | Akses kamera dan galeri foto |
| `http` | ^1.2.2 | HTTP request untuk Nominatim Geocoding API |
| `crypto` | ^3.0.3 | Hashing SHA-256 untuk PIN pengguna |
| `cached_network_image` | ^3.4.1 | Cache gambar dari jaringan |
| `cupertino_icons` | ^1.0.8 | Ikon gaya iOS |

### Dev Dependency

| Package | Versi | Fungsi |
|---|---|---|
| `flutter_launcher_icons` | ^0.13.1 | Generate ikon launcher Android/iOS dari satu file PNG |
| `flutter_lints` | ^6.0.0 | Aturan lint bawaan Flutter |

### Mengapa Supabase untuk Storage, bukan Firebase Storage?

Sejak Februari 2026, Firebase mewajibkan upgrade ke Blaze Plan (pay-as-you-go dengan kartu kredit) untuk mengaktifkan Cloud Storage, bahkan jika pemakaiannya masih di bawah kuota gratis. Karena tim mengambil pendekatan zero-budget tanpa kartu kredit, penyimpanan file foto dipindahkan ke **Supabase Storage** yang menyediakan tier gratis tanpa membutuhkan informasi pembayaran. Seluruh infrastruktur Firebase lainnya (Auth, Firestore, FCM) tetap digunakan sepenuhnya.

---

## 5. Pola Arsitektur Per Fitur

### 5.1 Inisialisasi Aplikasi

File `main.dart` menginisialisasi kedua layanan cloud secara paralel sebelum aplikasi dijalankan, menggunakan `Future.wait()` agar keduanya selesai bersamaan dan tidak memperlambat startup:

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Future.wait([
    Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform),
    Supabase.initialize(url: '...', publishableKey: '...'),
  ]);
  runApp(const MyApp());
}
```

Setelah inisialisasi selesai, `MyApp` menggunakan `StreamBuilder<User?>` yang meng-listen `FirebaseAuth.instance.authStateChanges()` untuk menentukan halaman pertama secara dinamis:
- Jika stream masih `waiting`: ditampilkan `CircularProgressIndicator` di layar putih.
- Jika `snapshot.hasData` (user sudah login): sistem membaca field `role` dari koleksi `users` di Firestore. Nilai role dinormalisasi dengan `.trim().toLowerCase()` sebelum dicocokkan:
  - `'operator'` → diarahkan ke `OperatorNavigationScreen` (Wave 2)
  - selain itu → diarahkan ke `MainNavigationScreen` (warga/resident)
- Jika tidak ada user login: diarahkan ke `OnboardingScreen`.

Pendekatan ini memastikan pengguna yang sesinya masih aktif tidak perlu login ulang setiap kali membuka aplikasi.

**Catatan:** `main.dart` sudah bersih dari boilerplate template Flutter — class `MyHomePage` dan `_MyHomePageState` sudah dihapus, dan app title sudah diset ke `'Resika'`.

### 5.2 Navigasi

Resika App menggunakan navigasi berbasis `Navigator` bawaan Flutter tanpa package routing tambahan. Alur navigasi pada dasarnya mengikuti dua pola:

**Pola Push (forward flow):** `Navigator.push()` atau `Navigator.pushReplacement()` dipakai untuk alur maju dalam satu kelompok fitur, misalnya alur sign up yang berjalan linear dari satu layar ke layar berikutnya.

**Pola Clear Stack (setelah autentikasi berhasil):** `Navigator.pushAndRemoveUntil()` dipakai setelah login atau registrasi berhasil, supaya pengguna tidak bisa menekan tombol back dan kembali ke layar autentikasi. Ini adalah pola yang umum dan penting untuk keamanan UX.

**Bottom Navigation:** Navigasi antar tab utama dikelola oleh `MainNavigationScreen` menggunakan `IndexedStack` agar state setiap tab tetap tersimpan saat pengguna berpindah tab, bukan diinisialisasi ulang dari awal.

**Dua entry point untuk Sign Up:** ada dua jalur yang bisa membawa pengguna ke alur pendaftaran. Pertama lewat `SignUpLoginSheet` (bottom sheet yang muncul dari halaman Onboarding), dan kedua lewat tombol "Create New Account" di `LoginScreen` yang langsung mengarah ke `RoleSelectionScreen`. Keduanya bermuara ke alur sign up yang sama.

### 5.3 Akses Data Firestore

Setiap layar yang membutuhkan data dari Firestore mengakses langsung melalui `FirebaseFirestore.instance` tanpa lapisan abstraksi tambahan. Pola ini dipilih untuk kesederhanaan di tahap MVP. Beberapa contoh query yang dipakai:

**Fetch dengan filter:**
```dart
final snapshot = await FirebaseFirestore.instance
    .collection('waste_banks')
    .where('is_active', isEqualTo: true)
    .get();
```

**Validasi keunikan dengan limit:**
```dart
final snapshot = await FirebaseFirestore.instance
    .collection('users')
    .where('phone_number', isEqualTo: fullPhone)
    .limit(1)
    .get();
```

**Simpan dokumen dengan server timestamp:**
```dart
await FirebaseFirestore.instance.collection('pickup_requests').add({
  'user_id': uid,
  'waste_items': wasteItems,
  'created_at': FieldValue.serverTimestamp(),
  'status': 'pending_acceptance',
});
```

**Penanganan Missing Index (Composite Index):**
Pada query yang kompleks (seperti memfilter beberapa field berbeda dan melakukan ordering secara bersamaan), Firestore mewajibkan pembuatan Composite Index. Untuk skala MVP (seperti pada `ActivityScreen`), guna menghindari error missing index di sisi pengguna, aplikasi melakukan query dasar (`where('user_id')`) dari Firestore, lalu melakukan filtering lanjutan (berdasarkan tab/status kendaraan) serta sorting (berdasarkan `created_at`) di dalam local memory (Dart) menggunakan method bawaan `.where()` dan `.sort()`. Mengingat data riwayat per-pengguna tidak mencapai jutaan baris, pendekatan ini jauh lebih praktis dan aman.

### 5.4 Upload File ke Supabase Storage

Foto sampah dan foto profil diunggah ke Supabase Storage menggunakan Supabase Flutter SDK. Alurnya: `image_picker` mengambil file dari kamera/galeri, kemudian file tersebut diunggah ke bucket Supabase, dan URL publik yang dihasilkan disimpan sebagai string di dokumen Firestore yang relevan.

---

## 6. Alur Kritis: Pemesanan Pickup End-to-End

Ini adalah alur paling kompleks di aplikasi karena melibatkan banyak layar, upload file, dan penulisan data ke Firestore.

Urutan yang terjadi saat pengguna memesan penjemputan sampah:

1. **PickupWasteScreen**: Pengguna memilih jenis sampah (bisa lebih dari satu item), ukuran, dan mengambil foto. Foto diunggah ke Supabase Storage, URL-nya disimpan di state lokal layar.

2. **PickupLocationScreen**: Pengguna menentukan alamat penjemputan, tanggal, waktu, dan jenis kendaraan. Setelah form valid, tombol Continue membuka `PickupSummarySheet`.

3. **PickupSummarySheet**: Bottom sheet yang menampilkan ringkasan lengkap pesanan. Pengguna memilih kendaraan (via `_VehicleSelectorSheet`) dan metode pembayaran (via `_PaymentSelectorSheet`). Saat tombol Book ditekan:
   - Aplikasi fetch `full_name` pengguna dari Firestore collection `users`
   - Untuk metode non-COD: simulasi proses pembayaran selama 2.5 detik dengan dialog loading
   - Seluruh data pickup disimpan ke Firestore collection `pickup_requests`
   - Navigasi ke `PickupBookingSuccessScreen` dengan `bookingId` yang baru dibuat

4. **PickupBookingSuccessScreen**: Menampilkan konfirmasi sukses beserta ID singkat pesanan. Tombol "Back to Home" menggunakan `Navigator.popUntil` untuk kembali ke root, membersihkan semua layar pickup dari stack navigasi.

Dua hal penting dari alur ini yang perlu diperhatikan:

1. **State dioper lewat constructor, bukan shared state management.** Data seperti `wasteItems`, `wastePhotoUrls`, `address`, `selectedDate`, dll. dioper dari satu layar ke layar berikutnya melalui parameter constructor. Ini cukup untuk skala Wave 1 tanpa membutuhkan package state management seperti Provider atau Riverpod.

2. **Upload foto terjadi lebih awal (di PickupWasteScreen), bukan saat konfirmasi.** Ini memastikan bahwa saat pengguna menekan Book, URL foto sudah tersedia dan tidak ada delay tambahan di langkah terakhir.

---

## 6.1 Alur Kritis: Laporan Daur Ulang End-to-End

Alur ini didesain agar proses upload foto tidak memblokir tampilan. Foto tampil instan sementara upload berjalan di background.

1. **RecyclingScreen — FAB Kamera diklik**: Method `_openCamera()` memanggil `ImagePicker().pickImage(source: ImageSource.camera)`. Selama kamera terbuka, FAB menampilkan `CircularProgressIndicator` kecil. Setelah foto diambil, navigasi langsung ke `RecyclingReportScreen`.

2. **RecyclingReportScreen — Foto tampil instan**: Foto di-render dengan `Image.file(File(path))` tanpa perlu membaca bytes terlebih dahulu. Upload ke Supabase Storage berjalan di background via `_uploadFoto()`. Indikator kecil "Mengupload foto ke server..." muncul selama proses berlangsung.

3. **RecyclingReportScreen — Isi formulir**: Pengguna memilih **Bahan Dasar** dari 7 kategori via bottom sheet dropdown, dan mengisi **Deskripsi Barang** (opsional). Tombol Send (gradien) menjadi aktif setelah upload selesai dan kategori sudah dipilih.

4. **RecyclingReportScreen — Kirim laporan**: Dokumen disimpan ke Firestore collection `recycling_reports` dengan `verification_status: 'pending'`. Navigasi ke `RecyclingPendingScreen` dengan `reportId` dokumen yang baru dibuat.

5. **RecyclingPendingScreen — Status real-time**: `StreamBuilder` mendengarkan perubahan dokumen `recycling_reports/{reportId}`. Tampilan berubah otomatis saat operator mengubah `verification_status` di Firebase Console:
   - `pending` → icon berputar, teks menunggu
   - `approved` → animasi checkmark, banner ResiCoin; `RecyclingRewardService.processApproval()` dipanggil untuk memproses reward secara atomik
   - `rejected` → icon merah, saran mencoba ulang

6. **RecyclingRewardService — Atomik reward**: Satu Firestore Transaction melakukan: baca laporan (guard idempotency), baca data user, hitung level tanaman saat approval, increment `recycling_breakdown[category]`, tambah `resicoin_balance`, update `eco_score`, dan catat ke `resicoin_transactions`. Jika `coin_awarded > 0`, transaksi dibatalkan untuk mencegah reward duplikat.

**Catatan desain penting:** `StackFit.expand` pada `RecyclingReportScreen` memaksa semua child non-positioned meluas ke seluruh layar. Semua widget overlay (header, card bawah) harus dibungkus `Positioned` agar tidak salah posisi akibat `StackFit.expand`.

```
RecyclingScreen
  └─ [FAB Kamera] → ImagePicker.camera()
      └─ RecyclingReportScreen(initialPhoto: XFile)
          ├─ Image.file() → foto tampil instan
          ├─ _uploadFoto() → Supabase Storage (background)
          ├─ Dropdown kategori → ModalBottomSheet 7 pilihan
          └─ [Send] → Firestore add() → RecyclingPendingScreen(reportId)
              ├─ StreamBuilder → real-time status verifikasi
              └─ [approved] → RecyclingRewardService.processApproval()
                  └─ Firestore Transaction atomik (reward + breakdown + eco_score)
```

---

## 7. Arsitektur Navigasi Utama

Setelah login berhasil, pengguna masuk ke layar navigasi utama yang sesuai dengan role-nya. Untuk **resident**, shell utama adalah `MainNavigationScreen` dengan 3 tab. Untuk **operator**, shell utama adalah `OperatorNavigationScreen` dengan 5 tab. Keduanya menggunakan floating pill navigation bar custom berbasis `IndexedStack`.

**Navigasi Resident (MainNavigationScreen) — 3 Tab:**

| Index | Tab | Screen | Icon | Status |
|---|---|---|---|---|
| 0 | Home | `HomeScreen` | `Icons.home` (Material) | Selesai |
| 1 | Activity | `ActivityScreen` | `Icons.event_note` (Material) | Selesai |
| 2 | Profile | `ProfileScreen` | `Icons.person` (Material) | Selesai |

**Navigasi Operator (OperatorNavigationScreen) — 5 Tab:**

| Index | Tab | Screen | Icon | Status |
|---|---|---|---|---|
| 0 | Beranda | `OperatorHomeScreen` | `Icons.home` | Selesai |
| 1 | Penjemputan | `OperatorPickupListScreen` | `Icons.local_shipping` | Selesai |
| 2 | Daur Ulang | `OperatorRecyclingListScreen` | `Icons.recycling` | Selesai |
| 3 | Users | `OperatorUsersScreen` | `Icons.group` | Selesai |
| 4 | Profil | `OperatorProfileScreen` | `Icons.person` | Selesai |

**Catatan tentang aset:** file PNG di `assets/icons/` (pick_up.png, recycling.png, dll.) **bukan** ikon yang dipakai di NavBar. Ikon NavBar menggunakan `Icons.*` dari Material Icons, sementara ikon PNG di `assets/icons/` dipakai sebagai ilustrasi pada grid layanan di `HomeScreen`.

Layar-layar seperti `WasteBankDirectoryScreen`, `PickupWasteScreen`, dan seterusnya tidak masuk ke dalam tab navigation. Mereka di-push di atas stack navigasi dari dalam `HomeScreen` saat pengguna mengetuk kartu layanan yang bersangkutan.

---

## 8. Keamanan dan Manajemen Data

### Firestore Security Rules

Security Rules Firestore dikonfigurasi mengikuti prinsip least privilege:
- Collection `users`: setiap pengguna hanya bisa membaca dan menulis dokumen dengan `userId` miliknya sendiri.
- Collection `pickup_requests`: pengguna hanya bisa membuat dokumen dengan `user_id` miliknya, dan hanya bisa membaca dokumen miliknya. **Operator** (diidentifikasi via fungsi `isOperator()` yang meng-`get()` dokumen `users/{uid}` dan mengecek field `role == 'operator'`) mendapat akses baca dan tulis ke seluruh koleksi.
- Collection `recycling_reports`: aturan identik dengan `pickup_requests` — pengguna hanya bisa baca miliknya, operator bisa baca semua dan update status verifikasi.
- Collection master data (`waste_banks`, `vouchers`, `level_config`, `green_tips`): bisa dibaca semua pengguna terautentikasi, tapi tidak bisa ditulis dari client.
- Collection `resicoin_transactions`: hanya bisa ditulis lewat Cloud Function dengan Admin SDK (atau via `RecyclingRewardService` di Wave 1).

### Denormalisasi Data

Beberapa field di duplikasi secara sengaja untuk efisiensi baca. Contoh: `user_name` dan `user_phone` di dokumen `pickup_requests` disalin dari collection `users`. Ini adalah praktik umum di Firestore (berbeda dari SQL yang menghindari duplikasi) untuk menghindari multiple read yang mahal saat menampilkan daftar.

### Validasi di Server (dan Service)

Operasi yang melibatkan uang virtual (ResiCoin) tidak divalidasi murni di client Flutter. Di Wave 1, semua transaksi koin diproses via `RecyclingRewardService` dengan Firestore Transaction yang dilengkapi guard idempotency. Di Wave 2, logika ini akan dipindahkan sepenuhnya ke Cloud Function dengan Admin SDK untuk keamanan yang lebih ketat.

---

## 9. Penanganan Error

- Setiap operasi Firestore dan Supabase yang bisa gagal dibungkus dalam `try-catch`.
- Kegagalan operasi ditampilkan lewat `SnackBar` dengan pesan yang informatif dan spesifik, bukan pesan generik "Error" yang tidak membantu pengguna.
- Saat proses async sedang berjalan (login, simpan data, upload foto), tombol aksi diganti dengan `CircularProgressIndicator` untuk mencegah pengguna menekan tombol berulang kali dan mengirim request duplikat.
- Untuk operasi pengecekan duplikasi (nomor telepon, email), jika query Firestore gagal karena aturan keamanan atau masalah jaringan di fase development, proses tetap dilanjutkan dengan log di debug console. Ini akan diperketat sebelum produksi.

---

## 10. Rencana Pengembangan Arsitektur ke Depan

Arsitektur screen-based yang dipakai di Wave 1 sudah cukup untuk skala MVP, tapi ada beberapa hal yang perlu diperhatikan saat aplikasi berkembang ke Wave berikutnya:

**State Management yang Lebih Terstruktur.** Saat jumlah layar bertambah dan data perlu dibagi antar layar yang tidak memiliki hubungan langsung (misalnya saldo koin yang harus update di beberapa tempat sekaligus), pendekatan oper-lewat-constructor akan mulai terasa kaku. Perpindahan ke **Riverpod** atau **Provider** perlu dipertimbangkan di Wave 2 atau 3.

**Cloud Functions untuk Logika Kritis.** `RecyclingRewardService` dan `transfer_resicoin_screen.dart` saat ini menjalankan Firestore Transaction langsung dari client. Di Wave 2, logika ini sebaiknya dipindahkan ke Cloud Function dengan Admin SDK untuk keamanan yang lebih ketat dan validasi saldo yang tidak bisa dimanipulasi dari APK.

**Repository Pattern untuk Firestore.** Saat ini setiap layar mengakses Firestore langsung. Kalau suatu saat ada kebutuhan untuk testing atau mengganti sumber data, abstraksi lewat repository class akan sangat membantu.

**Pemisahan Model Class.** Field-field Firestore saat ini di-map manual dari `Map<String, dynamic>`. Membuat class model (misalnya `UserModel`, `PickupRequestModel`) dengan method `fromFirestore()` dan `toMap()` akan membuat kode lebih bersih dan mudah diuji.

---

*Dokumen ini akan terus diperbarui seiring keputusan teknis baru yang muncul. Perubahan arsitektur yang signifikan dari yang tertulis di sini sebaiknya dicatat juga di TODO.md bagian Catatan Progres.*
