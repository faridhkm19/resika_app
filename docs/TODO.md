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
- `✔` **Pop-up Pick Up Summary**: menampilkan ringkasan pesanan beserta pilihan kendaraan dan metode pembayaran
- `✔` **Pop-up Pilih Kendaraan**: 3 opsi kendaraan masing-masing dengan estimasi harga (3 Wheeler, Pick Up Truck, Container Truck)
- `✔` **Pop-up Metode Pembayaran**: Cash dan QRIS fungsional; opsi ResiCoins dan Additional Method ditampilkan tapi disabled (non-fungsional di Wave 1)
- `✔` PickupSummarySheet (pilihan kendaraan & metode pembayaran) - selesai, harga dinamis berdasarkan kendaraan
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

- `[ ]` Testing manual semua alur utama: Sign Up, Login, Pickup end-to-end, Recycling, Transfer koin, Tukar voucher
- `[ ]` Testing skenario tepi: saldo nol saat transfer, dua transfer ResiCoin bersamaan, upload foto gagal di tengah jalan, koneksi putus saat menyimpan ke Firestore
- `[ ]` Testing dengan pengguna asli di luar tim untuk menemukan masalah UX yang tidak terdeteksi dari dalam
- `[ ]` Perbaikan bug dari hasil testing sebelum lanjut ke persiapan deployment

**Status: BELUM DIMULAI**

---

## TAHAP 9 — Persiapan Deployment

Langkah teknis sebelum aplikasi bisa diterima oleh Google Play Store.

- `[ ]` Ganti mode Firestore dari test mode ke Security Rules production yang ketat (perluas dari yang sudah ada di TAHAP 3)
- `[ ]` Audit semua field sensitif: pastikan `resicoin_balance`, `eco_score`, dan `pin_hash` tidak bisa ditulis langsung dari Flutter client
- `[ ]` Daftar akun Google Play Console (biaya pendaftaran satu kali USD 25)
- `[ ]` Siapkan aset store listing: screenshot, deskripsi, ikon 512x512px, feature graphic
- `[ ]` Build App Bundle untuk rilis: `flutter build appbundle --release`
- `[ ]` Closed testing selama minimal 14 hari dengan minimal 12 tester (persyaratan wajib Google Play)

**Status: BELUM DIMULAI**

---

## TAHAP 10 — Rilis Publik

- `[ ]` Submit aplikasi ke Google Play Store setelah closed testing memenuhi persyaratan
- `[ ]` Monitor crash report dan ulasan pengguna di hari-hari pertama rilis
- `[ ]` Resika App Wave 1 LIVE

**Status: BELUM DIMULAI**

---

## Ringkasan Status per Tahap

| Tahap | Nama | Status |
|---|---|---|
| 1 | Setup Environment | Selesai |
| 2 | Setup Firebase dan Koneksi | Selesai |
| 3 | Firestore Security Rules | Selesai (Relax mode untuk Wave 1) |
| 4 | Fondasi: Autentikasi dan Profil | Selesai (validatePin ditunda ke Wave 2) |
| 5 | Transaksional: Pickup dan Direktori | Selesai (termasuk Live Tracking, Pembatalan, & Filter) |
| 6 | Insentif: ResiCoin dan Daur Ulang | Hampir selesai — semua UI + RecyclingRewardService ✔ |
| 7 | Konten dan Fitur Pendukung | Selesai |
| 8 | Testing Menyeluruh | Belum dimulai |
| 9 | Persiapan Deployment | Belum dimulai |
| 10 | Rilis Publik | Belum dimulai |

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
