# TODO — Rencana Pengembangan
## Resika App — Wave 1 MVP

---

## Cara Membaca Dokumen Ini

Setiap tahapan di bawah ini mencerminkan satu kelompok kerja yang bermakna dan sebaiknya diselesaikan secara berurutan. Urutan ini bukan kaku seperti aturan, tapi ada alasannya: pekerjaan di tahap atas menjadi fondasi yang dibutuhkan oleh tahap berikutnya. Menerobos urutan biasanya tidak akan menghemat waktu, tapi akan menambah utang teknis.

Penanda status yang dipakai:

- `✔` — Task sudah selesai dan dikonfirmasi dari kode dan pengujian aktual
- `[ ]` — Task belum dikerjakan
- `[~]` — Task sudah dimulai tapi belum selesai atau belum dikonfirmasi berhasil
- `[DITUNDA]` — Task sengaja diundur ke fase berikutnya dengan alasan yang jelas

---

## TAHAP 1 — Setup Environment

Tahap paling awal: memastikan semua alat kerja terpasang dan siap sebelum satu baris kode pun ditulis.

- `✔` Flutter SDK, Android Studio, dan Antigravity IDE terinstall dan berjalan
- `✔` Emulator Android aktif dan bisa menjalankan aplikasi

**Status: SELESAI**

---

## TAHAP 2 — Setup Firebase dan Koneksi Awal

Inisialisasi project Flutter dan menyambungkannya ke dua layanan cloud yang dipakai di sepanjang proyek.

- `✔` Project Firebase dibuat, Firestore dan Authentication aktif
- `✔` FlutterFire CLI terkoneksi ke project Flutter (`firebase_options.dart` auto-generated)
- `✔` Firebase Storage diganti dengan **Supabase Storage** untuk menghindari kewajiban Blaze Plan dan kartu kredit
- `✔` Supabase Storage (bucket `resika-photo`) terkoneksi dan berhasil menerima upload file

**Status: SELESAI**

---

## TAHAP 3 — Firestore Security Rules

Security rules yang longgar berarti siapa saja yang punya akun bisa membaca dan mengubah data pengguna lain. Langkah ini wajib diselesaikan sebelum data sungguhan (nama, alamat, nomor telepon) mulai dimasukkan ke Firestore.

- `✔` Rules dasar untuk collection `users` sudah dipasang dan aktif
- `✔` Perluas rules ke collection lain sesuai blueprint di `Database_Schema.md` bagian 7:
  - collection `pickup_requests`: user hanya bisa baca/tulis dokumen dengan `user_id` miliknya
  - collection master data (`waste_banks`, `vouchers`, `green_tips`, `level_config`): read-only untuk semua user terautentikasi
  - collection `resicoin_transactions`: dibuat *relax* untuk Wave 1 agar fitur transaksi tetap beroperasi tanpa Cloud Function.

**Status: SELESAI — rules sudah dipasang di Firebase Console (dengan penyesuaian relax untuk kebutuhan MVP Wave 1).**

---

## TAHAP 4 — Bangun Kelompok A: Fondasi (Autentikasi dan Profil)

Kelompok ini membangun fondasi identitas pengguna, dari pertama kali membuka aplikasi sampai profil lengkap tersimpan di Firestore.

### Onboarding

- `✔` UI Onboarding 3 halaman dengan shape gelombang animasi dan pop-up Sign Up/Login

### Registrasi

- `✔` UI Sign Up lengkap dan berurutan: Role Selection ke Phone ke OTP simulasi ke Email ke Password ke PIN 6-digit
- `✔` Terhubung ke Firebase Authentication (Email dan Password)
- `✔` PIN 6-digit di-hash SHA-256 (via package `crypto`) dan disimpan ke field `pin_hash` di Firestore

### Cloud Functions Autentikasi

- `[DITUNDA]` Cloud Function `validatePin` — sengaja ditunda, akan dibahas kembali saat fitur ResiCoin mulai dibangun di Kelompok C

### Kelengkapan Profil

- `✔` UI Complete Profile: Biodata (nama, gender, tanggal lahir, alamat) dan Goal Selection dengan logic "Everything"
- `✔` Data profil tersimpan ke Firestore collection `users`
- `✔` `personal_info_screen.dart`: layar edit informasi personal pengguna

### Login dan Navigasi

- `✔` Halaman Login dengan validasi ke Firebase Auth dan halaman konfirmasi "All Set!" setelah berhasil
- `✔` Bottom Navigation: 3 tab (Activity, Home, Profile) dengan posisi Home di tengah, sticky, dan indikator warna aktif
- `✔` Bottom Navigation notch diimplementasikan dengan `ClipPath` dan `_SemicircleNotchClipper`

### Dokumentasi Design System

- `✔` Design System terdokumentasi di `DESIGN_SYSTEM.md` dan dipakai konsisten sebagai referensi di seluruh instruksi pengembangan

**Status: SELESAI — kecuali validatePin yang sengaja ditunda**

---

## TAHAP 5 — Bangun Kelompok B: Transaksional Inti

Kelompok ini adalah fitur paling sentral dari aplikasi: pengguna bisa menemukan bank sampah dan memesan penjemputan sampah dari awal sampai konfirmasi sukses.

### Direktori Bank Sampah

- `✔` UI Direktori Bank Sampah: preview list di bagian atas dan peta kecil OpenStreetMap di bagian bawah
- `✔` Data dummy `waste_banks` (6 dokumen) berhasil diisi manual lewat Firebase Console
- `✔` Halaman Full Map dengan kartu bank sampah horizontal yang sinkron dengan peta saat digeser

### Alur Pick Up End-to-End

- `✔` UI **Waste Details**: pilih jenis sampah multi-select dengan ukuran (size) per jenis, dan upload foto ke Supabase
- `✔` UI **Pickup Information**: address dan phone pre-filled dari profil, schedule, pesan tambahan, dikelompokkan dalam 3 kartu
- `✔` **Pop-up Pick Up Summary**: menampilkan ringkasan pesanan beserta pilihan metode pembayaran
- `✔` **Pop-up Metode Pembayaran**: Cash dan QRIS fungsional; opsi ResiCoins dan Additional Method ditampilkan tapi disabled (non-fungsional di Wave 1)
- `✔` PickupSummarySheet — pemilihan kendaraan **dihapus dari sisi warga** (Wave 2: kendaraan ditentukan oleh operator); harga berdasarkan jenis dan ukuran sampah, `vehicle_type` disimpan sebagai string kosong `''` dan diisi operator saat menerima request
- `✔` Perubahan alur: Status awal `pending_acceptance`, menunggu operator menerima request sebelum masuk ke `scheduled`
- `✔` Halaman Menunggu Konfirmasi (real-time dengan StreamBuilder, merespons perubahan status dari Firebase)
- `✔` Simulasi pembayaran sukses setelah loading singkat untuk non-COD
- `✔` Navigasi sukses menampilkan Booking ID yang tersimpan di Firestore
- `✔` UI Activity Screen: 3 tab (Riwayat, Proses, Jadwal) dengan filter tipe kendaraan ter-normalisasi dan filter status transaksi (Selesai/Tidak Selesai)
- `✔` Peta interaktif pemilihan alamat penjemputan: search bar geocoding (Nominatim), GPS, dan reverse geocoding
- `✔` Layar Simulasi Tracking Kendaraan (`LiveTrackingScreen`): peta live dengan penanda kendaraan bolak-balik TPS-User, rute polyline, dan estimasi waktu dinamis
- `✔` Fitur Pembatalan Pesanan (`cancelled`): tombol pembatalan dengan dialog konfirmasi, pemberhentian total simulator seketika, dan dukungan status pembatalan di Firestore
- `✔` Background Tracking Simulator otomatis (`TrackingSimulator`): pemantauan global otomatis pada `MainNavigationScreen`, multi-timer independen, auto-resume posisi, dan transisi otomatis ke `finished` (Penjemputan Berhasil)

**Status: SELESAI — Alur pickup utama, Activity, state machine, simulasi tracking otomatis, dan pembatalan pesanan sudah tuntas.**

---

## TAHAP 6 — Bangun Kelompok C: Insentif dan Verifikasi

Kelompok ini membangun sistem ResiCoin sebagai insentif nyata bagi pengguna yang aktif mendaur ulang.

- `✔` UI `recycling_screen.dart`: level progress per-level (target 5/10/15/18/21 kumulatif), indikator "X/Y Daur Ulang Diperlukan" yang menyesuaikan per level, FAB kamera dengan `ImagePicker`, notch bottom bar via `ClipPath`
- `✔` UI `recycling_report_screen.dart`: alur kamera fullscreen foto + card overlay — dropdown 7 kategori (Plastik, Kertas, Kardus, Kaca, Logam, Elektronik, Tekstil), deskripsi opsional, upload Supabase background, tombol Send aktif setelah foto selesai diupload
- `✔` UI `recycling_pending_screen.dart`: status verifikasi real-time via `StreamBuilder` (pending/approved/rejected), animasi per-status, navigasi balik ke RecyclingScreen
- `✔` Sistem level pengguna berdasarkan eco score (Level 1–5 dengan indikator progress per level)
- `✔` Layar PIN: `sign_up_pin_screen.dart` dan disambungkan ke alur Sign Up
- `✔` `RecyclingRewardService`: Firestore Transaction atomik untuk reward daur ulang — baca laporan (guard idempotency), hitung level tanaman saat approval, increment `recycling_breakdown[category]`, tambah `resicoin_balance`, update `eco_score`, catat ke `resicoin_transactions`
- `[ ]` Cloud Function `validatePin` (Wave 2 — saat ini PIN belum digunakan untuk mengamankan operasi tertentu)
- `✔` Upload foto recycling ke Supabase Storage
- `[ ]` Panel operator approve/reject laporan daur ulang — di Wave 1 menggunakan Firebase Console (cara penggunaannya sudah terdokumentasi di `Database_Schema.md` section 4.4)
- `[ ]` Cloud Function `onRecyclingReportApproved` (Wave 2 — saat ini digantikan oleh `RecyclingRewardService` di client)
- `✔` UI ResiCoin: saldo, breakdown per kategori, riwayat transaksi
- `✔` UI penukaran ResiCoin dengan voucher dari master data
- `✔` UI transfer ResiCoin ke pengguna lain (via nomor HP, Firestore Transaction atomik)
- `[ ]` Cloud Function `transferResiCoin` (Wave 2 — saat ini transfer berjalan langsung dari Flutter client)
- `[ ]` Cloud Function `redeemVoucher` (Wave 2 — saat ini redeem berjalan langsung dari Flutter client)

**Status: HAMPIR SELESAI — Semua UI + sistem level + RecyclingRewardService selesai. Tersisa: Cloud Functions (Wave 2) dan Panel Operator via Firebase Console.**

---

## TAHAP 7 — Bangun Kelompok D: Konten dan Fitur Pendukung

Kelompok ini melengkapi pengalaman pengguna dengan konten edukasi dan halaman profil yang fungsional.

- `✔` UI Green Tips: daftar artikel berdasarkan kategori, estimasi waktu baca
- `✔` Isi data artikel ke collection `green_tips` lewat Firebase Console
- `✔` UI halaman profil: tampilkan data pengguna, level (berdasarkan `recycling_breakdown`), dan daftar voucher (`MyVouchersScreen`)
- `✔` Fitur edit profil (nama, alamat, foto) via `personal_info_screen.dart`
- `✔` UI pusat bantuan / FAQ (`HelpCenterScreen` placeholder)
- `✔` Sambungkan `ResikaHelpButton` yang saat ini ada di semua layar form tapi callbacknya masih kosong

### Pembersihan Kode (sudah selesai)

- `✔` Ganti app title dari `'Flutter Demo'` ke `'Resika'` di `main.dart`
- `✔` Hapus class `MyHomePage` dan `_MyHomePageState` yang tidak dipakai dari `main.dart`
- `✔` Implementasikan login persisten: cek `currentUser` saat startup dan langsung masuk ke `MainNavigationScreen` jika sesi masih aktif
- `✔` Hapus folder `iconpendukung/` yang tidak direferensikan dari kode manapun

**Status: SELESAI — seluruh komponen TAHAP 7 sudah dikerjakan (termasuk Green Tips, Profile, Edit Profile, dan Help Center placeholder).**

---

## TAHAP 8 — Testing Menyeluruh

Testing harus dilakukan terhadap kondisi normal dan kondisi yang tidak terduga. Kegagalan sering muncul dari skenario yang tidak terpikirkan saat development.

- `✔` Testing manual semua alur utama: Sign Up, Login, Pickup end-to-end, Recycling, Transfer koin, Tukar voucher
- `✔` Testing skenario tepi: saldo nol saat transfer, dua transfer ResiCoin bersamaan, upload foto gagal di tengah jalan, koneksi putus saat menyimpan ke Firestore
- `✔` Testing dengan pengguna asli di luar tim untuk menemukan masalah UX yang tidak terdeteksi dari dalam
- `✔` Perbaikan bug dari hasil testing sebelum lanjut ke persiapan deployment

**Status: SELESAI**

---

## Ringkasan Status per Tahap

### Wave 1

| Tahap | Nama | Status |
|---|---|---|
| 1 | Setup Environment | Selesai |
| 2 | Setup Firebase dan Koneksi | Selesai |
| 3 | Firestore Security Rules | Selesai (Relax mode untuk Wave 1) |
| 4 | Fondasi: Autentikasi dan Profil | Selesai (validatePin ditunda ke Wave 2) |
| 5 | Transaksional: Pickup dan Direktori | Selesai (termasuk Live Tracking, Pembatalan, & Filter) |
| 6 | Insentif: ResiCoin dan Daur Ulang | Selesai — semua UI + RecyclingRewardService ✔ |
| 7 | Konten dan Fitur Pendukung | Selesai |
| 8 | Testing Menyeluruh | Selesai |

### Wave 2

| Tahap | Nama | Status |
|---|---|---|
| 9 | Fondasi Operator: Login, Routing & Skema Data | Selesai |
| 10 | Fondasi Operator: Navigasi, Dashboard & Kelola Penjemputan | Selesai |
| 11 | Fondasi Operator: Verifikasi Daur Ulang, Users & Profil | Selesai |
| 12 | Penyempurnaan: Cloud Functions Keamanan | Belum dimulai |
| 13 | Penyempurnaan: Notifikasi Lanjutan & Statistik Resident | Belum dimulai |
| 14 | Penyempurnaan: Dynamic Pricing & Tracking Real (Kondisional) | Belum dimulai |

---

---

## WAVE 2 — Rencana Pengembangan Lanjutan

Wave 2 dibangun di atas fondasi Wave 1 yang sudah 100% selesai. Fokus utama Wave 2 adalah dua hal: pertama, membangun sisi Operator secara penuh sebagai pengganti mekanisme manual via Firebase Console yang selama ini dipakai; kedua, memperkuat keamanan dan fitur sisi Resident dengan Cloud Functions dan notifikasi yang sesungguhnya.

**Prinsip yang dipegang di Wave 2:**
- Operator didaftarkan manual lewat Firebase Console/Firebase Auth Admin — tidak ada alur Sign Up publik untuk operator
- Aplikasi tetap satu codebase Flutter, bedanya routing setelah login akan memeriksa field `role` di Firestore dan mengarahkan ke layar yang sesuai
- Semua layar operator baru mengikuti pola arsitektur dan design system yang sudah berjalan di Wave 1: pola screen-based layering, floating pill NavBar, `GradientContinueButton`, `ResikaPageHeader`, `StreamBuilder` untuk data realtime, dan chip filter seperti di `activity_screen.dart`
- Gambar referensi UI `ReferensiHalamanOperator.png` dipakai sebagai inspirasi konten dan alur, **bukan sebagai spesifikasi layout yang harus diikuti persis** — tampilan akhir mengikuti design system Resika yang sudah ada
- Cloud Functions yang ditunda dari Wave 1 dikerjakan di tahap ini, dimulai dari yang paling krusial untuk keamanan

---

## TAHAP 9 — Fondasi Operator: Login, Routing & Skema Data

Sebelum satu baris kode layar operator ditulis, dua hal harus dikerjakan terlebih dahulu: skema data diperluas untuk mendukung role `operator`, dan logika login yang sudah ada dimodifikasi untuk bisa membedakan ke mana harus mengarahkan pengguna setelah berhasil masuk.

### Perluasan Skema Data

- `[ ]` Konfirmasi field `role` di collection `users` sudah mendukung nilai `"operator"` — di Wave 1 field ini sudah ada namun selalu berisi `"resident"`; cukup set manual ke `"operator"` saat mendaftarkan akun operator via Firebase Console
- `[ ]` Tambahkan field `operator_status` (string: `"active"` / `"inactive"`) ke dokumen `users` yang ber-role `operator` — diisi manual saat mendaftarkan operator, tidak ada UI pendaftaran publik
- `[ ]` Konfirmasi field `assigned_operator_id` sudah ada di collection `pickup_requests` — field ini sudah dirancang di skema Wave 1 (selalu `null`), sekarang mulai diisi dengan UID operator yang menerima request

### Modifikasi Login & Routing Berdasarkan Role

- `[x]` Modifikasi `login_screen.dart` yang sudah ada: setelah `signInWithEmailAndPassword` berhasil, baca field `role` dari dokumen Firestore `/users/{uid}` sebelum melakukan navigasi — tambahkan satu `await FirebaseFirestore.instance.collection('users').doc(uid).get()` di dalam blok `_onLogin()` yang sudah ada
- `[x]` Jika `role == "operator"` → gunakan `Navigator.pushAndRemoveUntil()` ke `OperatorNavigationScreen` (dibuat baru di Tahap 10), mengikuti pola navigasi clear stack yang sudah dipakai setelah login berhasil di Wave 1
- `[x]` Jika `role == "resident"` atau field `role` tidak ditemukan → alur navigasi tetap seperti Wave 1, tidak ada perubahan sama sekali pada alur resident
- `[x]` Modifikasi `main.dart`: logika `authStateChanges()` di `StreamBuilder<User?>` yang sudah ada perlu diperluas — jika `snapshot.hasData`, baca field `role` dari Firestore sebelum menentukan layar tujuan; jika `role == "operator"` arahkan ke `OperatorNavigationScreen`, jika tidak arahkan ke `MainNavigationScreen` seperti biasa

**Status: SELESAI**

---

## TAHAP 10 — Fondasi Operator: Navigasi, Dashboard & Kelola Penjemputan

Kelompok layar inti untuk sisi operator. Semua layar di tahap ini adalah file baru di `lib/screens/` dengan prefix `operator_`. Tidak ada layar Wave 1 yang diubah strukturnya kecuali modifikasi minimal di Tahap 9.

### Operator Navigation — Floating Pill NavBar 5 Tab

Navigasi operator menggunakan **5 tab** yang konsisten dengan filosofi desain yang sudah ada, dengan Profil sebagai tab kelima paling kanan:

| Index | Tab | Layar | Ikon Material |
|---|---|---|---|
| 0 | Beranda | `operator_home_screen.dart` | `Icons.home` |
| 1 | Penjemputan | `operator_pickup_list_screen.dart` | `Icons.local_shipping` |
| 2 | Daur Ulang | `operator_recycling_list_screen.dart` | `Icons.recycling` |
| 3 | Users | `operator_users_screen.dart` | `Icons.group` |
| 4 | Profil | `operator_profile_screen.dart` | `Icons.person` |

- `[x]` Buat `operator_navigation_screen.dart` (baru): shell navigasi utama operator menggunakan `Scaffold` + `Stack` + `IndexedStack` — struktur identik dengan `main_navigation_screen.dart` yang sudah ada; gunakan kembali pola class `_NavTab`, `_FloatingNavBar`, dan `_TabCircle` yang **persis sama**: `Container` radius 50, `Colors.grey.shade200` opacity 0.85, tab lingkaran 56x56, gradien biru-hijau saat aktif via `AnimatedOpacity`, ikon `Colors.white` saat aktif dan `Colors.black54` saat tidak aktif — **tidak ada notch** karena tidak ada Home di posisi tengah
- `[x]` Inisialisasi `TrackingSimulator.instance.initGlobalListener()` di `initState()` `OperatorNavigationScreen` — sama seperti yang sudah dilakukan di `MainNavigationScreen`, agar tracking tetap berjalan di background saat operator berpindah tab

### Tab Beranda — Dashboard Operator

- `[x]` Buat `operator_home_screen.dart` (baru): header gradien biru-hijau full-width dengan `SafeArea` — identik secara visual dengan header di `home_screen.dart`; menampilkan sapaan `"Halo, [nama operator]!"` yang mengambil data dari stream Firestore `users/{uid}`
- `[x]` Grid ringkasan 4 kartu metrik tepat di bawah header menggunakan `GridView.count` dengan `crossAxisCount: 2`, `mainAxisSpacing: 12`, `crossAxisSpacing: 12` — pola identik dengan service grid di `home_screen.dart`; kartu: **Pengajuan Baru** (jumlah `pickup_requests` dengan `status == "pending_acceptance"`), **Sedang Berjalan** (`status == "in_process"`), **Menunggu Verifikasi** (jumlah `recycling_reports` dengan `verification_status == "pending"`), **Selesai Hari Ini** (`status == "finished"` dan `updated_at` hari ini)
- `[x]` Semua angka metrik dimuat via `StreamBuilder` terpisah per koleksi Firestore — mengikuti pola `StreamBuilder` yang sudah dipakai di `home_screen.dart` dan `resi_coin_screen.dart`; query langsung ke Firestore tanpa lapisan abstraksi tambahan sesuai pola akses data di `Architecture.md` bagian 5.3
- `[x]` Bagian **Jadwal Penjemputan Hari Ini** di bawah grid: `ListView` vertikal berisi kartu `pickup_requests` yang `scheduled_date` jatuh hari ini — setiap kartu mengikuti pola kartu di `activity_screen.dart`: nama resident, alamat ringkas, slot waktu, dan chip status berwarna (biru untuk `pending_acceptance`, oranye untuk `in_process`, hijau untuk `finished`)
- `[x]` Tombol teks "Lihat Semua →" di sebelah judul bagian jadwal → `Navigator.push()` ke `operator_pickup_list_screen.dart`
- `[x]` `SizedBox(height: 100)` di akhir konten scroll sebagai bottom padding agar konten tidak tertutup floating NavBar — pola identik dengan `home_screen.dart`

### Tab Penjemputan — Kelola Pickup Requests

- `[x]` Buat `operator_pickup_list_screen.dart` (baru): query ke collection `pickup_requests` tanpa filter `user_id` (operator bisa lihat semua), diurutkan `created_at` descending — filtering berdasarkan chip status dilakukan di local memory mengikuti pola `Architecture.md` bagian 5.3 untuk menghindari kebutuhan composite index Firestore
- `[x]` Filter chip horizontal menggunakan `Row` + `SingleChildScrollView` dengan 4 chip: **Semua**, **Menunggu** (status `pending_acceptance`), **Berjalan** (`in_process`), **Selesai** (`finished`) — chip aktif bergradien biru-hijau, chip tidak aktif tampil outline abu-abu; pola ini persis sama dengan filter chip di `activity_screen.dart`
- `[x]` Setiap item list menggunakan kartu `Material` + `InkWell` dengan border radius 12 dan shadow tipis — menampilkan nama resident dan nomor HP (dari field `user_name` dan `user_phone` yang sudah terdenormalisasi di dokumen `pickup_requests`), alamat, slot waktu jadwal, jenis kendaraan, dan chip status
- `[x]` `Navigator.push()` ke `operator_pickup_detail_screen.dart` saat kartu diketuk, meneruskan `requestId` via constructor — mengikuti pola oper-lewat-constructor yang konsisten dengan seluruh Wave 1
- `[x]` Buat `operator_pickup_detail_screen.dart` (baru): header menggunakan `SafeArea(bottom: false)` + `Padding(fromLTRB(24,8,24,0))` + `ResikaPageHeader` — identik dengan `recycling_screen.dart`
- `[x]` Carousel foto sampah (PageView full-width 200px + dot indicator + label keterangan) tampil di atas badge status; foto bisa dibuka fullscreen via `Dialog`
- `[x]` Badge status penjemputan tampil di bawah carousel foto
- `[x]` Konten detail: info warga + tombol Hubungi (url_launcher `tel:`), jadwal & lokasi, daftar item sampah, catatan tambahan
- `[x]` **Area Aksi Kontekstual** — render berbeda berdasarkan `status`:
  - `pending_acceptance` → **Pilih Kendaraan** (3 opsi radio chip: Motor Roda Tiga / Mobil Pick Up / Truk Kontainer) + tombol **Terima Request** (aktif setelah kendaraan dipilih, gradien biru-hijau) + tombol **Tolak Request** (merah outline, membuka bottom sheet alasan opsional → ubah status ke `cancelled`)
  - `in_process` → Info kendaraan terpilih (read-only card biru) + tombol **Tandai Selesai** (gradien penuh dengan shadow hijau)
  - `finished` / `cancelled` → Tidak ada aksi (sudah diwakili badge status di atas)
- `[x]` Tombol **Terima Request**: menyimpan `vehicle_type` + ubah `status` ke `in_process` + isi `assigned_operator_id` + panggil `TrackingSimulator.instance.startForRequest()`
- `[x]` Tombol **Tolak Request**: bottom sheet dengan `TextField` alasan opsional → ubah `status` ke `cancelled` + simpan `cancellation_reason` + navigasi kembali ke daftar
- `[x]` Semua aksi Firestore dibungkus `try-catch` dengan `SnackBar` informatif dan `setState(() => _isLoading = true/false)`

**Status: SELESAI**

---

## TAHAP 11 — Fondasi Operator: Verifikasi Daur Ulang, Users & Profil

Tahap ini menyelesaikan dua tab tersisa di navigasi operator (Tab Daur Ulang dan Tab Users) serta membangun layar profil operator yang diakses dari header, dan sistem notifikasi FCM.

### Tab Daur Ulang — Verifikasi Recycling Reports

- `[x]` Buat `operator_recycling_list_screen.dart` (baru): query ke collection `recycling_reports` tanpa filter `user_id`, diurutkan `submitted_at` descending
- `[x]` Dua tab horizontal menggunakan `DefaultTabController` + `TabBar` — pola yang sudah dipakai di `activity_screen.dart`: tab **Menunggu** (filter `verification_status == "pending"`) dan tab **Riwayat** (`"approved"` atau `"rejected"`); filtering dilakukan di local memory setelah data dimuat
- `[x]` Setiap item list menampilkan: foto thumbnail dari `photo_url` menggunakan `CachedNetworkImage` berukuran 64x64 di sisi kiri, nama resident dari `user_name`, kategori dari `item_category`, waktu submit dari `submitted_at`, dan chip status — kartu menggunakan pola `Material` + `InkWell` yang konsisten
- `[x]` `Navigator.push()` ke `operator_recycling_detail_screen.dart` saat item diketuk, meneruskan `reportId` via constructor
- `[x]` Buat `operator_recycling_detail_screen.dart` (baru): header menggunakan `ResikaPageHeader` dengan judul "Detail Daur Ulang" — **tidak membuat komponen header baru**
- `[x]` Konten: foto barang ditampilkan dengan `CachedNetworkImage` ukuran 220px di bagian atas (bisa diklik untuk fullscreen `Dialog`), badge status verifikasi, nama resident dari `user_name`, kategori dari `item_category`, deskripsi dari `description`, dan waktu submit dari `submitted_at`
- `[x]` Dua tombol aksi di bagian bawah dalam `Row`: tombol **Tolak** bergaya `OutlinedButton` dengan border merah (`Color(0xFFE57373)`), dan tombol **Setujui** bergaya `ElevatedButton` dengan `LinearGradient` biru-hijau — **menggunakan pattern yang sudah ada, tidak membuat tombol baru**
- `[x]` Tombol **Setujui**: baca `user_id` dan `item_category` dari dokumen laporan → ubah `verification_status` ke `"approved"`, isi `verified_by` dengan UID operator, isi `verified_at` dengan `FieldValue.serverTimestamp()`, lalu panggil `RecyclingRewardService.processApproval()` (static method) dengan parameter `reportId`, `userId`, dan `category`
- `[x]` Tombol **Tolak**: tampilkan `showModalBottomSheet` dengan `ResikaTextField` opsional untuk alasan penolakan, lalu ubah `verification_status` ke `"rejected"` dan isi `rejection_reason`, `verified_by`, `verified_at` — mengikuti pola bottom sheet yang sudah ada di Wave 1; setelah berhasil navigasi kembali ke list
- `[x]` Semua aksi dibungkus `try-catch` dengan `SnackBar` informatif dan `setState(() => _isLoading = true/false)`, mengikuti pola loading state di seluruh Wave 1

### Tab Users — Direktori Pengguna & Kurir

Tab ini menggabungkan data pengguna dan kurir dalam satu layar dengan dua sub-tab untuk efisiensi navigasi:

- `[x]` Buat `operator_users_screen.dart` (baru): dua sub-tab menggunakan `DefaultTabController` + `TabBar` — **Pengguna** (resident) dan **Kurir** (courier)
- `[x]` Sub-tab **Pengguna**: query ke collection `users` dengan filter `where('role', isEqualTo: 'resident')`, tampilkan daftar `ListView` berisi kartu nama (`full_name`), nomor HP (`phone_number`), dan email — dilengkapi `TextField` search bar rounded pill (style identik dengan search bar di `home_screen.dart`) di atas list yang memfilter di local memory berdasarkan `full_name` atau `phone_number`
- `[x]` Sub-tab **Kurir**: query ke collection `users` dengan filter `where('role', isEqualTo: 'courier')` — menampilkan nama, nomor HP, dan chip status Aktif/Nonaktif berdasarkan field `is_active`; empty state informatif saat belum ada kurir terdaftar
- `[x]` Kartu setiap pengguna dan kurir menggunakan `CircleAvatar` dengan `CachedNetworkImage` dari `profile_photo_url`, padding dan radius konsisten dengan kartu di `activity_screen.dart`

### Layar Profil Operator

- `[x]` Buat `operator_profile_screen.dart` (baru): ini adalah **tab navigasi kelima (Profil)**
- `[x]` Header: `Container` dengan `LinearGradient` biru-hijau identik dengan header di `home_screen.dart` dan `profile_screen.dart` Wave 1, menampilkan foto avatar (`CachedNetworkImage` dari `profile_photo_url`), nama operator, email, dan badge pill **"Operator"** berlatar putih semi-transparan
- `[x]` Daftar menu dalam `Container` kartu putih dengan shadow tipis: **Informasi Akun** (navigasi ke `operator_edit_profile_screen.dart`), **Notifikasi** (dialog info FCM), **Bantuan** (navigasi ke `HelpCenterScreen` yang sudah ada di Wave 1) — setiap item menggunakan pola `_buildMenuTile()` dengan ikon dalam badge `Color(_kBlue.withValues(alpha: 0.08))`
- `[x]` Buat `operator_edit_profile_screen.dart` (baru): edit Nama Lengkap dan Nomor HP menggunakan `ResikaTextField`, email read-only dari Firebase Auth, simpan ke Firestore `users/{uid}` dengan `SetOptions(merge: true)`
- `[x]` Tombol **Keluar** di tile terpisah dengan ikon dan teks merah `Color(0xFFE57373)`, memanggil dialog konfirmasi identik dengan `profile_screen.dart` — `FirebaseAuth.instance.signOut()` lalu `Navigator.pushAndRemoveUntil()` ke `OnboardingScreen`

### Notifikasi ke Operator (FCM)

Package `firebase_messaging` sudah ada di `pubspec.yaml` (tercantum di `Architecture.md` bagian 4 tabel dependency).

- `[x]` Tambahkan inisialisasi FCM di `operator_navigation_screen.dart` via method `_initFCM()` yang dipanggil dari `initState()`: request permission notifikasi via `FirebaseMessaging.instance.requestPermission()`, simpan FCM token ke field `fcm_token` di dokumen `users/{uid}`, dan setup `FirebaseMessaging.onMessage.listen()` untuk menampilkan `SnackBar` saat notifikasi masuk ketika aplikasi terbuka
- `[ ]` Cloud Function `onPickupRequestCreated`: Firestore `onCreate` trigger di collection `pickup_requests` — baca semua user ber-role `"operator"`, ambil `fcm_token` mereka, kirim push notification "Permintaan penjemputan baru masuk" — **ditunda ke Tahap 12**
- `[ ]` Cloud Function `onRecyclingReportCreated`: Firestore `onCreate` trigger di collection `recycling_reports` — kirim push notification ke semua operator aktif yang memiliki `fcm_token` — **ditunda ke Tahap 12**

### Penyesuaian Home Screen Resident

- `[x]` Refaktorisasi search bar `home_screen.dart` dari `showSearch` + `_ServiceSearchDelegate` menjadi **inline filter**: `TextField` aktif dengan `TextEditingController`, filter grid layanan di local memory, banner disembunyikan saat ada query, judul berubah ke "Hasil Pencarian", tombol clear `×` muncul saat ada teks — tidak membuka halaman baru

**Status: SELESAI**

---

## TAHAP 12 — Penyempurnaan: Cloud Functions Keamanan

Cloud Functions yang ditunda dari Wave 1 dikerjakan di tahap ini. Urutan prioritasnya berdasarkan risiko keamanan: yang paling berbahaya jika tetap berjalan di client dikerjakan lebih dulu.

- `[ ]` Deploy Cloud Function `onRecyclingReportApproved`: dipicu oleh Firestore trigger saat `verification_status` berubah menjadi `approved` — kalkulasi reward koin berdasarkan level tanaman user (Level 1=10, 2=20, 3=30, 4=40, 5=50 koin), increment `recycling_breakdown[category]`, tambah `resicoin_balance`, update `eco_score`, catat ke `resicoin_transactions` — menggantikan `RecyclingRewardService` yang saat ini berjalan di client
- `[ ]` Setelah Cloud Function `onRecyclingReportApproved` berhasil di-deploy dan diuji, hapus pemanggilan `RecyclingRewardService.processReward()` dari `recycling_pending_screen.dart` agar tidak ada duplikasi reward
- `[ ]` Deploy Cloud Function `transferResiCoin`: menerima `senderId`, `receiverPhone`, dan `amount`; baca user penerima dari Firestore berdasarkan `phone_number`; jalankan Firestore Transaction atomik di server untuk kurangi saldo pengirim dan tambah saldo penerima; catat 2 dokumen `resicoin_transactions` — menggantikan logika yang saat ini ada di `transfer_resicoin_screen.dart`
- `[ ]` Setelah Cloud Function `transferResiCoin` berhasil di-deploy, refaktorisasi `transfer_resicoin_screen.dart` untuk memanggil Cloud Function alih-alih langsung ke Firestore
- `[ ]` Deploy Cloud Function `redeemVoucher`: menerima `userId` dan `voucherId`; validasi stok dan saldo; jalankan Firestore Transaction server-side untuk kurangi saldo + stok, catat ke `resicoin_transactions` dan subcollection `used_vouchers` — menggantikan logika yang saat ini ada di `voucher_screen.dart`
- `[ ]` Setelah Cloud Function `redeemVoucher` berhasil di-deploy, refaktorisasi `voucher_screen.dart` untuk memanggil Cloud Function
- `[ ]` Deploy Cloud Function `validatePin`: menerima `userId` dan `pin` (plaintext); hash PIN di server dengan SHA-256; bandingkan dengan `pin_hash` di Firestore; kembalikan `{valid: true/false}` — menggantikan rencana validasi PIN yang ditunda dari Wave 1

**Status: BELUM DIMULAI**

---

## TAHAP 13 — Penyempurnaan: Notifikasi Lanjutan & Statistik Resident

Dikerjakan setelah sisi Operator (Tahap 9–11) sudah fungsional penuh dan diuji end-to-end.

### Notifikasi Lanjutan ke Resident

- `[ ]` Notifikasi ke resident saat operator mengubah status `pickup_request` ke `in_process` (penjemputan sedang berjalan) — dipicu dari Cloud Function atau Firestore trigger
- `[ ]` Notifikasi ke resident saat `recycling_report` disetujui atau ditolak operator — sertakan jumlah koin yang diberikan jika disetujui
- `[ ]` Notifikasi pengingat jadwal pickup mendekat (misal: H-1 sebelum `scheduled_date`) — bisa diimplementasikan sebagai scheduled Cloud Function atau Firebase Extensions

### Dashboard Statistik Personal Resident (Fitur G1)

- `[ ]` Tambahkan bagian statistik di `home_screen.dart` atau buat layar terpisah `statistics_screen.dart`: grafik tren bulanan aktivitas daur ulang dan pickup
- `[ ]` Query aggregasi dari collection `pickup_requests` (filter `user_id` + range tanggal) dan `recycling_reports` untuk data grafik — tampilkan sebagai grafik batang atau garis sederhana
- `[ ]` Breakdown kategori daur ulang per bulan — data sudah tersedia di field `recycling_breakdown` di collection `users`, tinggal ditampilkan secara visual

**Status: BELUM DIMULAI**

---

## TAHAP 14 — Penyempurnaan: Dynamic Pricing & Tracking Real (Kondisional)

Tahap opsional. Dikerjakan jika Tahap 9–13 sudah selesai dan masih ada kapasitas pengembangan.

### Dynamic Pricing Penuh (Fitur G2)

- `[ ]` Ganti flat rate di `pickup_summary_sheet.dart` (field `vehiclePricing` yang saat ini hardcoded) dengan kalkulasi dinamis: jenis sampah + volume + jarak dari `pickup_location_geopoint` ke `location_geopoint` bank sampah terdekat + tipe kendaraan
- `[ ]` Pindahkan kalkulasi harga ke Cloud Function `calculatePickupPrice` agar harga tidak bisa dimanipulasi dari client — `pickup_summary_sheet.dart` cukup memanggil Cloud Function dan menampilkan hasilnya
- `[ ]` Kalkulasi jarak menggunakan `Geolocator.distanceBetween()` atau Haversine formula yang sudah ada di `waste_bank_directory_screen.dart` — pola ini sudah ada tinggal diadaptasi

### Tracking Real-Time Sungguhan (Fitur G3 — Kondisional)

- `[ ]` Karena operator sekarang punya akun aktif dan aplikasi sendiri, evaluasi kemungkinan operator share lokasi GPS real-time dari HP mereka saat status `pickup_request` adalah `in_process`
- `[ ]` Jika diputuskan untuk dibangun: tambahkan logika di `operator_pickup_detail_screen.dart` untuk menulis `vehicle_geopoint` ke subcollection `tracking_logs` secara berkala menggunakan `Geolocator.getPositionStream()`
- `[ ]` Sisi resident di `live_tracking_screen.dart` tidak perlu diubah karena sudah membaca dari `tracking_logs` via `StreamBuilder` — sumber data berubah dari `TrackingSimulator` ke GPS sungguhan operator secara transparan
- `[ ]` Jika operator tidak aktif di lapangan, pertahankan `TrackingSimulator` yang sudah ada sebagai fallback

**Status: BELUM DIMULAI — evaluasi kondisional setelah Tahap 13 selesai**

---

## Catatan Progres

*Bagian ini untuk mencatat keputusan teknis atau perubahan rencana yang terjadi selama pengerjaan.*

- **[Wave 1]** Firebase Storage diganti Supabase Storage — menghindari kewajiban upgrade ke Blaze Plan bahkan untuk pemakaian di bawah kuota gratis. Bucket yang dipakai: `resika-photo`.
- **[Wave 1]** OTP verifikasi telepon disimulasikan — kode ditampilkan di layar untuk keperluan testing, bukan dikirim via SMS. Firebase Phone Auth ditunda sampai ada budget untuk Blaze Plan.
- **[Wave 1]** NavBar diimplementasikan dengan 3 tab (Activity, Home, Profile) dengan Home di posisi tengah.
- **[Wave 1]** `validatePin` (Cloud Function) sengaja ditunda ke Wave 2 saat fitur ResiCoin dan PIN mulai dibangun, bukan karena kendala teknis.
- **[Wave 1]** Metode pembayaran QRIS sudah fungsional di Pop-up Metode Pembayaran; ResiCoins dan Additional Method ditampilkan tapi disabled karena belum ada infrastrukturnya.
- **[Wave 1]** Standarisasi bahasa UI keseluruhan ke Bahasa Indonesia telah selesai.
- **[Wave 1]** Simulasi tracking posisi kendaraan selesai dibangun dengan `TrackingSimulator` service: mendukung background execution, multi-order concurrently, auto-resume koordinat, rute pulang-pergi TPS, dan transisi otomatis ke status `finished`.
- **[Wave 1]** Fitur Pembatalan Pesanan (`cancelled`) diterapkan penuh: tombol pembatalan di `LiveTrackingScreen`, penghentian total proses simulator seketika, dan pengelompokan ke filter "Tidak Selesai" pada tab Aktivitas.
- **[Wave 1]** Pembersihan kode `main.dart` selesai: app title sudah `'Resika'`, boilerplate `MyHomePage` sudah dihapus, dan login persisten via `StreamBuilder<User?>` + `authStateChanges()` sudah aktif. Folder `iconpendukung/` sudah dihapus.
- **[Wave 1]** `pickup_address_map_screen.dart` sudah dibangun sebagai layar terpisah dengan peta interaktif penuh (Nominatim geocoding, GPS, reverse geocoding), dipanggil dari `pickup_location_screen.dart`.
- **[Wave 1]** `sign_up_pin_screen.dart` dibangun sebagai entry point TAHAP 6. Single-screen dua langkah (buat PIN → konfirmasi PIN) dengan numpad kustom dan 6 kotak animasi. PIN di-hash dengan SHA-256 (package `crypto`) sebelum disimpan ke field `pin_hash` di Firestore collection `users`. Disisipkan di antara `SignUpPasswordScreen` dan `VerifySuccessScreen` dalam alur Sign Up.
- **[Wave 1]** `recycling_screen.dart` dibangun penuh: grid 7 kategori (Plastik, Kertas, Kardus, Kaca, Logam, Elektronik, Tekstil), upload foto ke Supabase Storage bucket `resika-photo` dengan path `recycling_{uid}_{timestamp}.jpg`, dan simpan laporan ke Firestore `recycling_reports` (status `pending`).
- **[Wave 1]** `resi_coin_screen.dart` dibangun penuh: kartu saldo realtime (stream Firestore `users`), dua tombol aksi cepat (Tukar Voucher → `VoucherScreen`, Transfer → `TransferResiCoinScreen`), grid breakdown per kategori, dan riwayat 30 transaksi terakhir dari `resicoin_transactions`.
- **[Wave 1]** `voucher_screen.dart` dibangun: menampilkan daftar voucher aktif dari `vouchers` (is_active=true, diurutkan coin_cost), Firestore Transaction untuk penukaran (kurangi saldo + stok, catat ke `resicoin_transactions` & subcollection `used_vouchers`), tampilkan kode voucher di success sheet.
- **[Wave 1]** `transfer_resicoin_screen.dart` dibangun: pencarian penerima via nomor HP (Firestore query), validasi saldo, Firestore Transaction atomik (kurangi pengirim + tambah penerima + catat 2 dokumen `resicoin_transactions`). Akan diganti Cloud Function Wave 2.
- **[Wave 1]** Redesain alur daur ulang menjadi alur berbasis kamera: FAB di `recycling_screen.dart` sekarang membuka kamera langsung via `ImagePicker.camera()`. Setelah foto diambil, pengguna diarahkan ke `recycling_report_screen.dart` yang menampilkan foto fullscreen + card overlay formulir (dropdown 7 kategori, deskripsi opsional). Upload Supabase berjalan di background. Setelah submit, pengguna diarahkan ke `recycling_pending_screen.dart` yang memantau `verification_status` secara real-time via `StreamBuilder`.
- **[Wave 1]** Level progress recycling direfaktorisasi: indikator "X/Y Daur Ulang Diperlukan" kini menyesuaikan target per level (Level 1 = 0/5, Level 2 = 6/10, Level 3 = 11/15, Level 4 = 16/18, Level 5 = 19/21) menggunakan helper `_getLevelTarget()` dan `_getLevelProgress()`.
- **[Wave 1]** Bottom navigation notch diimplementasikan dengan `ClipPath` dan `_SemicircleNotchClipper` (Path.combine PathOperation.difference). `CustomPainter` tidak dipakai karena tidak stabil untuk notch shape ini.
- **[Wave 1]** `RecyclingRewardService` dibangun sebagai service client-side: Firestore Transaction atomik dengan guard idempotency (`coin_awarded > 0`), kalkulasi reward berdasarkan level tanaman saat approval (Level 1=10, 2=20, 3=30, 4=40, 5=50 koin), increment breakdown per kategori, update saldo & eco_score, catat ke `resicoin_transactions`. Dipanggil dari `RecyclingPendingScreen` saat status berubah ke `approved`. Akan digantikan Cloud Function `onRecyclingReportApproved` di Wave 2.
- **[Wave 1]** Banner carousel HomeScreen dimigrasi dari URL Unsplash (jaringan) ke aset lokal WebP di `assets/banner/` (5 gambar): gambardaurulang.webp, gambargogreen.webp, gambarlingkungan.webp, gambarsampahplastik.webp, gambarzerowaste.webp. Banner kini tersedia offline.
- **[Wave 1]** Ikon layanan HomeScreen bertambah menjadi 6 file: ditambahkan `waste_bank.png` untuk layar Direktori Bank Sampah. Total screen di `lib/screens/`: 32 file. Total service di `lib/services/`: 2 file.
- **[Wave 1]** `personal_info_screen.dart` ditambahkan sebagai layar edit informasi personal pengguna.
- **[Wave 2]** Fitur Operator dimajukan dari rencana awal (Wave 3) ke Wave 2 karena menjadi prioritas tertinggi — menggantikan seluruh mekanisme manual lewat Firebase Console yang dipakai di Wave 1.
- **[Wave 2]** Aplikasi menggunakan satu codebase Flutter untuk dua role (resident + operator) — perbedaan hanya pada routing post-login berdasarkan field `role` di Firestore, bukan dua project terpisah.
- **[Wave 2]** Operator tidak memiliki alur Sign Up publik — pendaftaran operator dilakukan manual via Firebase Console/Firebase Auth Admin oleh tim.
- **[Wave 2]** `RecyclingRewardService` (client-side) akan digantikan sepenuhnya oleh Cloud Function `onRecyclingReportApproved` di Tahap 12 — setelah Cloud Function aktif, pemanggilan `processReward()` dari `recycling_pending_screen.dart` harus dihapus untuk mencegah duplikasi reward.
- **[Wave 2]** `TrackingSimulator` yang sudah ada di `lib/services/tracking_simulator.dart` dipertahankan dan dipakai ulang — di Wave 2 simulator ini dipicu dari sisi operator (bukan hardcoded timer seperti Wave 1). Jika Tahap 14 (Tracking Real) dikerjakan, `TrackingSimulator` menjadi fallback ketika operator tidak aktif di lapangan.
- **[Wave 2]** Semua layar operator adalah file-file baru di `lib/screens/` dengan prefix `operator_` — tidak ada layar Wave 1 yang diubah strukturnya, hanya `login_screen.dart` dan `main.dart` yang dimodifikasi minimal untuk routing role.
- **[Wave 2]** Tahap 14 (Dynamic Pricing + Tracking Real) bersifat kondisional — dikerjakan hanya jika Tahap 9–13 sudah selesai dan masih ada kapasitas pengembangan.
- **[Wave 2 — Tahap 11]** `operator_recycling_list_screen.dart` dibangun: 2 tab (Menunggu/Riwayat), filter local memory berdasarkan `verification_status`, thumbnail `CachedNetworkImage` 64×64, chip status berwarna (biru=pending, hijau=approved, merah=rejected).
- **[Wave 2 — Tahap 11]** `operator_recycling_detail_screen.dart` dibangun: foto besar 220px yang bisa diklik fullscreen, badge status real-time via `StreamBuilder`, tombol Setujui memanggil `RecyclingRewardService.processApproval()` (static method dengan named params `reportId`, `userId`, `category`), tombol Tolak dengan bottom sheet alasan opsional.
- **[Wave 2 — Tahap 11]** `operator_users_screen.dart` dibangun: 2 sub-tab (Pengguna/Kurir), search bar rounded pill identik dengan `home_screen.dart` (borderRadius 30, boxShadow, TextField aktif), filter local memory berdasarkan `full_name` atau `phone_number`, empty state informatif untuk tab Kurir.
- **[Wave 2 — Tahap 11]** `operator_profile_screen.dart` dibangun: header gradien dengan avatar lingkaran, nama, email, badge pill "Operator", 3 menu tile (Informasi Akun, Notifikasi, Bantuan) dalam Container kartu putih berboxShadow, tile Keluar merah terpisah.
- **[Wave 2 — Tahap 11]** `operator_edit_profile_screen.dart` dibangun (baru, spesifik operator): edit Nama Lengkap dan Nomor HP dengan `ResikaTextField`, email read-only dari Firebase Auth, simpan ke Firestore dengan `SetOptions(merge: true)`, avatar dan badge Operator di bagian atas.
- **[Wave 2 — Tahap 11]** Inisialisasi FCM ditambahkan ke `operator_navigation_screen.dart` via `_initFCM()`: `requestPermission()`, simpan token ke `users/{uid}.fcm_token`, listener foreground menampilkan `SnackBar` — sisi pengiriman (Cloud Functions) ditunda ke Tahap 12.
- **[Wave 2 — Tahap 11]** Placeholder 3 class inline (`OperatorRecyclingListScreen`, `OperatorUsersScreen`, `OperatorProfileScreen`) di `operator_navigation_screen.dart` dihapus dan digantikan import ke file baru.
- **[Wave 2 — Tahap 11]** Search bar `home_screen.dart` (resident) direfaktorisasi dari `showSearch` + `_ServiceSearchDelegate` menjadi inline `TextField` aktif: filter grid layanan di local memory, banner disembunyikan saat ada query, judul berubah ke "Hasil Pencarian", tombol clear `×` muncul saat ada teks, empty state dengan ikon `search_off_rounded`. Total screen di `lib/screens/`: 46 file.
