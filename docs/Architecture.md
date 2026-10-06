# Architecture Document
## Resika App Wave 2

---

## 1. Gambaran Umum Arsitektur

Resika App dibangun menggunakan **Flutter** dengan pendekatan **Feature-Based Architecture** (Arsitektur Berbasis Fitur), pola yang sangat efektif untuk skala proyek mobile tingkat menengah hingga besar. Ide dasarnya adalah mengelompokkan kode berdasarkan fitur bisnis (misalnya autentikasi, penjemputan, daur ulang), bukan berdasarkan tipe teknis secara keseluruhan.

Setiap fitur memiliki struktur berlapis yang memisahkan tanggung jawab:
- **Data Layer (Repository):** Bertanggung jawab atas interaksi dengan layanan eksternal (Firestore, Supabase) dan operasi asinkron.
- **Domain Layer (Model):** Berisi representasi data atau struktur objek.
- **Presentation Layer (Providers, Screens, Widgets):** Menggunakan **Riverpod** untuk state management yang aman dan dapat diprediksi, memisahkan logika UI dari UI itu sendiri.

Arsitektur ini dipilih karena beberapa pertimbangan praktis:

1. **Modular dan mudah dikembangkan:** Saat fitur bertambah, kode tidak tercampur aduk dan mudah dipelihara.
2. **Mudah diuji dan diprediksi:** Penggunaan Riverpod dan pola Repository membuat aplikasi lebih mudah dilacak alur datanya.
3. **Keterbacaan yang tinggi:** Pengembang baru dapat langsung mengerti struktur dengan melihat direktori fitur.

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

**Lapisan Service dan State (Client-Side)**
Logika bisnis, akses data, dan manajemen state dipisahkan menggunakan pola Repository dan State Management **Riverpod**:
- **Repositories (Data Layer):** Bertanggung jawab mengambil dan menyimpan data dari Firebase atau Supabase (contoh: `AuthRepository`, `PickupRepository`).
- **Providers (State Layer):** Mengelola state aplikasi dan logika bisnis, memastikan UI selalu sinkron dengan data (contoh: `auth_providers.dart`, `pickup_notifiers.dart`).
- **Services:** Menangani logika spesifik seperti `TrackingSimulator` untuk simulasi pergerakan kendaraan.

Pemisahan ini penting agar logika yang kompleks tidak tercampur dengan kode UI layar, sekaligus memastikan data dapat digunakan ulang di berbagai layar tanpa harus melakukan pemanggilan ulang ke database.

---

### 3. Struktur Folder Project

```
resika_app/
├── lib/
│   ├── core/                           <- Kode fundamental lintas fitur
│   │   ├── error/                      <- Custom exceptions
│   │   ├── providers/                  <- Registrasi global Riverpod providers
│   │   └── utils/                      <- Fungsi utilitas umum (enums, konversi tanggal)
│   ├── features/                       <- Modul fitur utama aplikasi
│   │   ├── auth/                       <- Autentikasi dan identitas pengguna
│   │   │   ├── data/                   <- Repository dan akses Firebase Auth
│   │   │   ├── domain/                 <- Model pengguna
│   │   │   └── providers/              <- State management autentikasi
│   │   ├── content/                    <- Fitur konten (Edukasi, Level, Tiket Bantuan)
│   │   ├── pickup/                     <- Pemesanan penjemputan sampah
│   │   ├── recycling/                  <- Laporan daur ulang
│   │   ├── resicoin/                   <- Manajemen saldo dan transaksi ResiCoin
│   │   ├── voucher/                    <- Master data dan penukaran voucher
│   │   └── waste_bank/                 <- Direktori bank sampah
│   ├── screens/                        <- Semua halaman utama aplikasi (UI Layer)
│   ├── widgets/                        <- Komponen UI reusable lintas halaman
│   ├── firebase_options.dart           <- Konfigurasi Firebase per platform
│   └── main.dart                       <- Entry point: inisialisasi Firebase, Supabase, dan ProviderScope
├── assets/
│   ├── icons/                          <- Ikon layanan di HomeScreen (6 file PNG)
│   └── banner/                         <- Gambar banner carousel lokal (5 file WebP)
├── android/                            <- Konfigurasi platform Android
├── ios/                                <- Konfigurasi platform iOS
├── pubspec.yaml                        <- Dependency management
├── firebase.json                       <- Konfigurasi Firebase CLI
└── analysis_options.yaml               <- Aturan lint Dart
```

Pemisahan ini mengikuti prinsip modularitas. Setiap fitur memiliki ruang lingkup sendiri yang mencakup data, domain, dan providers. Hal ini membuat aplikasi lebih skalabel dan lebih mudah dikelola ketika proyek semakin membesar. Komponen visual dasar yang dipakai di banyak tempat tetap berada di folder `widgets/`.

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
| `flutter_riverpod` | ^2.6.1 | State management dan injeksi dependensi pola Provider |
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

**Catatan:** `main.dart` sudah bersih dari boilerplate template Flutter, class `MyHomePage` dan `_MyHomePageState` sudah dihapus, dan app title sudah diset ke `'Resika'`.

### 5.2 Navigasi

Resika App menggunakan navigasi berbasis `Navigator` bawaan Flutter tanpa package routing tambahan. Alur navigasi pada dasarnya mengikuti dua pola:

**Pola Push (forward flow):** `Navigator.push()` atau `Navigator.pushReplacement()` dipakai untuk alur maju dalam satu kelompok fitur, misalnya alur sign up yang berjalan linear dari satu layar ke layar berikutnya.

**Pola Clear Stack (setelah autentikasi berhasil):** `Navigator.pushAndRemoveUntil()` dipakai setelah login atau registrasi berhasil, supaya pengguna tidak bisa menekan tombol back dan kembali ke layar autentikasi. Ini adalah pola yang umum dan penting untuk keamanan UX.

**Bottom Navigation:** Navigasi antar tab utama dikelola oleh `MainNavigationScreen` menggunakan `IndexedStack` agar state setiap tab tetap tersimpan saat pengguna berpindah tab, bukan diinisialisasi ulang dari awal.

**Dua entry point untuk Sign Up:** ada dua jalur yang bisa membawa pengguna ke alur pendaftaran. Pertama lewat `SignUpLoginSheet` (bottom sheet yang muncul dari halaman Onboarding), dan kedua lewat tombol "Create New Account" di `LoginScreen` yang langsung mengarah ke `RoleSelectionScreen`. Keduanya bermuara ke alur sign up yang sama.

### 5.3 Akses Data Firestore Melalui Repository

Aplikasi sekarang mengakses Firestore menggunakan Repository Pattern. Hal ini memisahkan logika kueri data dari antarmuka pengguna, membuat layar lebih ringan. Alih-alih memanggil `FirebaseFirestore.instance` secara langsung, UI menggunakan Riverpod untuk membaca provider dari repository. Beberapa contohnya adalah sebagai berikut:

**Fetch semua data menggunakan metode repository:**
```dart
final banks = await ref.read(wasteBankRepositoryProvider).getActiveWasteBanks();
```

**Mendapatkan data pengguna saat ini:**
```dart
final user = ref.read(authRepositoryProvider).currentUser;
```

**Simpan dokumen secara asinkron lewat repository:**
```dart
await ref.read(pickupRepositoryProvider).createPickupRequest(requestModel);
```

**Penanganan State:**
Untuk manajemen status seperti memuat data atau operasi, UI bergantung pada state management yang disinkronisasi oleh notifier, seperti yang terlihat pada `AsyncValue` dari Riverpod untuk render status pemuatan, sukses, atau gagal dengan elegan.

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

1. **RecyclingScreen, FAB Kamera diklik**: Method `_openCamera()` memanggil `ImagePicker().pickImage(source: ImageSource.camera)`. Selama kamera terbuka, FAB menampilkan `CircularProgressIndicator` kecil. Setelah foto diambil, navigasi langsung ke `RecyclingReportScreen`.

2. **RecyclingReportScreen, Foto tampil instan**: Foto di-render dengan `Image.file(File(path))` tanpa perlu membaca bytes terlebih dahulu. Upload ke Supabase Storage berjalan di background via `_uploadFoto()`. Indikator kecil "Mengupload foto ke server..." muncul selama proses berlangsung.

3. **RecyclingReportScreen, Isi formulir**: Pengguna memilih **Bahan Dasar** dari 7 kategori via bottom sheet dropdown, dan mengisi **Deskripsi Barang** (opsional). Tombol Send (gradien) menjadi aktif setelah upload selesai dan kategori sudah dipilih.

4. **RecyclingReportScreen, Kirim laporan**: Dokumen disimpan ke Firestore collection `recycling_reports` dengan `verification_status: 'pending'`. Navigasi ke `RecyclingPendingScreen` dengan `reportId` dokumen yang baru dibuat.

5. **RecyclingPendingScreen, Status real-time**: `StreamBuilder` mendengarkan perubahan dokumen `recycling_reports/{reportId}`. Tampilan berubah otomatis saat operator mengubah `verification_status` di Firebase Console:
   - `pending` → icon berputar, teks menunggu
   - `approved` → animasi checkmark, banner ResiCoin; `RecyclingRewardService.processApproval()` dipanggil untuk memproses reward secara atomik
   - `rejected` → icon merah, saran mencoba ulang

6. **RecyclingRewardService, Atomik reward**: Satu Firestore Transaction melakukan: baca laporan (guard idempotency), baca data user, hitung level tanaman saat approval, increment `recycling_breakdown[category]`, tambah `resicoin_balance`, dan catat ke `resicoin_transactions`. Jika `coin_awarded > 0`, transaksi dibatalkan untuk mencegah reward duplikat.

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
                  └─ Firestore Transaction atomik (reward + breakdown)
```

---

## 7. Arsitektur Navigasi Utama

Setelah login berhasil, pengguna masuk ke layar navigasi utama yang sesuai dengan role-nya. Untuk **resident**, shell utama adalah `MainNavigationScreen` dengan 3 tab. Untuk **operator**, shell utama adalah `OperatorNavigationScreen` dengan 5 tab. Keduanya menggunakan floating pill navigation bar custom berbasis `IndexedStack`.

**Navigasi Resident (MainNavigationScreen), 3 Tab:**

| Index | Tab | Screen | Icon | Status |
|---|---|---|---|---|
| 0 | Home | `HomeScreen` | `Icons.home` (Material) | Selesai |
| 1 | Activity | `ActivityScreen` | `Icons.event_note` (Material) | Selesai |
| 2 | Profile | `ProfileScreen` | `Icons.person` (Material) | Selesai |

**Navigasi Operator (OperatorNavigationScreen), 5 Tab:**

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
- Collection `recycling_reports`: aturan identik dengan `pickup_requests`: pengguna hanya bisa baca miliknya, operator bisa baca semua dan update status verifikasi.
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

Pada Wave 2, arsitektur berhasil ditingkatkan untuk merespons pertumbuhan proyek:

**State Management yang Lebih Terstruktur.** Aplikasi telah sukses bermigrasi menggunakan **Riverpod**. Seluruh manajemen state di berbagai layer dikelola secara aman, dapat diprediksi, dan memisahkan logika UI secara sempurna.

**Repository Pattern untuk Firestore.** Seluruh akses data langsung dari UI ke Firestore telah dihilangkan dan diganti dengan abstraksi menggunakan kelas-kelas Repositori per fitur (misalnya `AuthRepository`, `PickupRepository`). Hal ini membantu manajemen akses data dan memudahkan proses debugging serta pengembangan ke depannya.

**Pemisahan Model Class.** Seluruh field-field Firestore sudah di-map ke model data fungsional dengan representasi `fromJson` dan `toJson`, diletakkan di layer Domain per fitur.

**Cloud Functions untuk Logika Kritis.** Beberapa logika kritis (seperti transaksi ResiCoin) saat ini masih menggunakan Firestore Transaction langsung di client karena batasan akun Firebase (Spark Plan). Pemindahan sistem ini sepenuhnya ke Cloud Function menggunakan Admin SDK adalah area pengembangan jika batasan anggaran platform ditingkatkan ke depannya.

---

*Dokumen ini akan terus diperbarui seiring keputusan teknis baru yang muncul. Perubahan arsitektur yang signifikan dari yang tertulis di sini sebaiknya dicatat juga di TODO.md bagian Catatan Progres.*
