# Product Requirements Document (PRD)
## Resika App Wave 1 MVP

---

## 1. Cara Kami Membangun Proyek Ini

### Pendekatan Pengembangan

Resika App dibangun secara kolaboratif antara developer dan AI Agent melalui Antigravity IDE. AI Agent berperan membantu menulis kode Flutter/Dart, menyusun struktur database Firestore, menganalisa bug, dan menyiapkan dokumentasi. Sementara itu, seluruh keputusan yang menyangkut arah produk, seperti fitur apa yang dibangun di Wave 1, bagaimana skema datanya, dan teknologi mana yang dipilih, sepenuhnya ada di tangan developer.

### Pembagian Tanggung Jawab

**Developer bertanggung jawab untuk:**
- Merencanakan dan mendefinisikan fitur yang akan dibangun sebelum implementasi dimulai
- Merancang alur pengguna dan memutuskan tampilan setiap layar
- Memilih teknologi yang dipakai (Flutter, Firebase, Supabase, flutter_map)
- Menguji secara manual setiap alur, termasuk skenario yang tidak biasa
- Memvalidasi hasil setiap fase sebelum lanjut ke fase berikutnya
- Memutuskan komponen mana yang berjalan sungguhan dan mana yang disimulasikan

**AI Agent membantu dalam hal:**
- Menulis kode sesuai spesifikasi dan konteks yang sudah didefinisikan developer
- Menjelaskan konsep teknis yang relevan (Flutter widget lifecycle, Firestore query, dll.)
- Menyusun dan memperbarui dokumentasi proyek
- Memberikan saran perbaikan dan alternatif solusi saat ada hambatan teknis

---

## 2. Latar Belakang Masalah

### Situasi Saat Ini

Pengelolaan sampah di lingkungan perumahan masih menghadapi sejumlah masalah mendasar. Warga yang ingin memilah dan mendaur ulang sampah seringkali tidak tahu harus ke mana. Bank sampah tersebar di berbagai titik, tapi informasinya tidak teraggregasi di satu tempat yang mudah diakses. Proses penjemputan sampah juga masih mengandalkan cara manual, yaitu menghubungi bank sampah lewat chat atau telepon, tanpa ada sistem pemesanan yang jelas dan bisa dilacak statusnya.

Di sisi lain, insentif untuk berperilaku ramah lingkungan hampir tidak ada. Warga yang rajin mendaur ulang tidak mendapat penghargaan yang konkret, sehingga kebiasaan baik itu sulit bertahan dalam jangka panjang.

### Masalah yang Dihadapi

1. **Informasi bank sampah tersebar dan sulit ditemukan.** Tidak ada direktori terpusat yang menampilkan bank sampah terdekat lengkap dengan jam operasional dan jenis sampah yang diterima.

2. **Tidak ada cara mudah memesan penjemputan sampah.** Warga yang ingin menyerahkan sampah dalam jumlah besar harus menghubungi pihak bank sampah secara manual, tanpa bisa melacak status pemesanan.

3. **Tidak ada insentif yang mendorong perilaku berkelanjutan.** Warga yang aktif mendaur ulang tidak mendapat penghargaan nyata, sehingga motivasi jangka panjang sulit dipertahankan.

4. **Kurangnya edukasi yang mudah diakses.** Banyak warga yang berniat memilah sampah tapi tidak tahu cara yang benar, dan informasi yang ada tersebar di berbagai sumber yang tidak terstruktur.

### Kenapa Resika App Dibuat

Permasalahan di atas mendorong lahirnya **Resika App**, sebuah platform manajemen sampah berbasis mobile yang menghubungkan warga dengan ekosistem bank sampah digital. Aplikasi ini memungkinkan warga menemukan bank sampah terdekat, memesan penjemputan sampah dengan mudah, melaporkan kegiatan daur ulang, dan mendapat reward berupa ResiCoin yang bisa ditukar dengan berbagai manfaat nyata.

---

## 3. Tujuan Produk

**G-1: Direktori Bank Sampah yang Mudah Diakses**
Pengguna bisa menemukan bank sampah terdekat dari lokasi mereka, lengkap dengan informasi alamat, jam operasional, jenis sampah yang diterima, dan jarak dalam kilometer.

**G-2: Pemesanan Penjemputan Sampah yang Terstruktur**
Pengguna bisa membuat permintaan penjemputan sampah secara digital, melampirkan foto sampah, memilih metode pembayaran, dan melacak status pemesanan dari draft hingga selesai.

**G-3: Sistem Insentif yang Mendorong Perilaku Berkelanjutan**
Setiap kegiatan daur ulang yang diverifikasi menghasilkan ResiCoin yang bisa ditransfer atau ditukarkan dengan voucher, memberikan penghargaan konkret atas kontribusi lingkungan pengguna.

**G-4: Edukasi Lingkungan yang Mudah Dicerna**
Pengguna mendapat akses ke tips dan artikel lingkungan yang dikurasi, disajikan dalam format yang mudah dibaca dan langsung bisa dipraktikkan.

**G-5: Gamifikasi yang Mempertahankan Keterlibatan**
Sistem level, eco score, dan target mingguan mendorong pengguna untuk terus aktif dalam jangka panjang, bukan hanya saat pertama kali mendaftar.

**G-6: Fondasi Data yang Aman dan Scalable**
Semua data pengguna, transaksi, dan aktivitas tersimpan di Firestore dengan security rules yang ketat, memastikan privasi data dan konsistensi antar sesi.

---

## 4. Siapa yang Menggunakan Aplikasi Ini

### Budi (34 tahun), Warga Perumahan

Budi tinggal di perumahan padat dan sudah lama ingin memilah sampah, tapi tidak tahu bank sampah terdekat dan tidak ada cara mudah menyerahkan sampah dalam jumlah besar. Ia butuh aplikasi yang bisa menunjukkan pilihan terdekat, membantunya memesan penjemputan tanpa harus menelepon, dan memberi tahu sejauh mana kontribusinya sudah berdampak.

### Sari (27 tahun), Pegawai Kantoran yang Peduli Lingkungan

Sari aktif di komunitas lingkungan tapi waktunya terbatas. Ia mau mendaur ulang tapi perlu cara yang efisien dan tidak memakan banyak waktu. Yang ia cari adalah sistem yang bisa memvalidasi dan mencatat kontribusinya, serta memberikan penghargaan yang terasa nyata, bukan sekadar poin kosong.

---

## 5. User Stories

### Onboarding dan Autentikasi

- Sebagai pengguna baru, saya ingin mendaftar menggunakan nomor telepon dan email, supaya akun saya terhubung dengan identitas yang bisa diverifikasi.
- Sebagai pengguna baru, saya ingin mengisi profil saya (nama, tanggal lahir, alamat, foto), supaya pengalaman dalam aplikasi bisa disesuaikan dengan data saya.
- Sebagai pengguna baru, saya ingin memilih tujuan (goals) saya dalam menggunakan aplikasi, supaya aplikasi bisa memberikan rekomendasi yang relevan.
- Sebagai pengguna yang sudah terdaftar, saya ingin login dengan email dan password, supaya saya bisa mengakses akun saya kembali.

### Direktori Bank Sampah

- Sebagai pengguna, saya ingin melihat daftar bank sampah di sekitar saya yang diurutkan berdasarkan jarak, supaya saya bisa memilih yang paling dekat dan efisien.
- Sebagai pengguna, saya ingin melihat peta interaktif dengan semua bank sampah yang ada, supaya saya bisa memilih berdasarkan posisi relatif terhadap rute perjalanan saya.
- Sebagai pengguna, saya ingin melihat detail bank sampah (nama, alamat, jam buka, jenis sampah diterima), supaya saya tahu apakah tempat tersebut cocok dengan kebutuhan saya.

### Pemesanan Penjemputan Sampah

- Sebagai pengguna, saya ingin memilih jenis dan ukuran sampah yang akan dijemput, supaya operator tahu apa yang perlu disiapkan saat datang.
- Sebagai pengguna, saya ingin mengunggah foto sampah saya, supaya ada dokumentasi dan verifikasi visual sebelum penjemputan.
- Sebagai pengguna, saya ingin menentukan tanggal dan waktu penjemputan, serta lokasi yang mungkin berbeda dari alamat rumah saya.
- Sebagai pengguna, saya ingin memilih metode pembayaran (cash, transfer bank, atau e-wallet), supaya saya bisa membayar dengan cara yang paling nyaman.
- Sebagai pengguna, saya ingin melihat riwayat semua pemesanan saya beserta statusnya, supaya saya bisa memantau mana yang sudah selesai dan mana yang masih dalam proses.

### Daur Ulang dan ResiCoin

- Sebagai pengguna, saya ingin melaporkan kegiatan daur ulang saya dengan mengunggah foto barang yang didaur ulang, supaya kontribusi saya bisa diverifikasi dan mendapat ResiCoin.
- Sebagai pengguna, saya ingin melihat saldo ResiCoin saya dan riwayat transaksinya, supaya saya tahu seberapa banyak yang sudah saya kumpulkan dan gunakan.
- Sebagai pengguna, saya ingin menukarkan ResiCoin saya dengan voucher dari berbagai mitra, supaya saya mendapat manfaat nyata dari kegiatan daur ulang saya.
- Sebagai pengguna, saya ingin mentransfer ResiCoin ke pengguna lain, supaya saya bisa berbagi reward dengan teman atau anggota keluarga.

### Edukasi dan Profil

- Sebagai pengguna, saya ingin membaca tips dan artikel tentang cara mengelola sampah dengan benar, supaya pengetahuan saya tentang lingkungan terus bertambah.
- Sebagai pengguna, saya ingin melihat level dan eco score saya, supaya saya tahu sejauh mana progres kontribusi lingkungan saya.
- Sebagai pengguna, saya ingin mengubah data profil saya dan melihat voucher yang sudah saya miliki, supaya informasi akun saya selalu mutakhir.

---

## 6. Fitur yang Dibangun (Functional Requirements)

### Modul: Onboarding dan Autentikasi

| Kode | Kebutuhan |
|---|---|
| FR-1 | Sistem menampilkan 3 halaman onboarding dengan ilustrasi dan deskripsi singkat sebelum pengguna mendaftar atau login. |
| FR-2 | Pengguna mendaftar menggunakan nomor telepon (validasi format Indonesia), email, dan password minimal 8 karakter. |
| FR-3 | Verifikasi nomor telepon menggunakan OTP 6 digit (disimulasikan di Wave 1 karena Firebase Phone Auth membutuhkan Blaze Plan). |
| FR-4 | Login menggunakan email dan password yang terautentikasi via Firebase Authentication. |
| FR-5 | Setelah mendaftar, pengguna diarahkan untuk melengkapi profil (nama, gender, tanggal lahir, alamat) dan memilih goals. |
| FR-6 | Sistem menyimpan data profil ke Firestore collection `users` dengan `userId` yang sesuai Firebase Auth UID. |
| FR-7 | Pengguna yang sudah login tidak perlu mengulang onboarding; langsung diarahkan ke halaman utama melalui `StreamBuilder` dengan `FirebaseAuth.instance.authStateChanges()` di `main.dart`. |

### Catatan Implementasi Role Pengguna

Layar `RoleSelectionScreen` menampilkan tiga kartu peran: **Resident**, **Community**, dan **Operator**. Namun di kode, hanya Resident yang memiliki `enabled: true`. Kartu Community dan Operator ditampilkan tapi dalam kondisi non-interaktif (visual saja), sehingga pengguna tidak bisa memilihnya. Ini adalah keputusan desain yang disengaja untuk mempersiapkan ekspansi role di Wave berikutnya tanpa harus mengubah UI lagi.

---

### Modul: Direktori Bank Sampah

| Kode | Kebutuhan |
|---|---|
| FR-8 | Aplikasi menampilkan daftar bank sampah yang aktif, diurutkan berdasarkan jarak dari lokasi GPS pengguna. |
| FR-9 | Setiap kartu bank sampah menampilkan nama, alamat, jarak (dalam km), dan jam operasional. |
| FR-10 | Aplikasi menampilkan peta interaktif (OpenStreetMap via flutter_map) dengan marker di setiap bank sampah aktif. |
| FR-11 | Pengguna bisa mengetuk marker atau kartu untuk melihat detail bank sampah dan menyinkronkan tampilan peta dengan kartu yang dipilih. |

### Modul: Pemesanan Penjemputan Sampah

| Kode | Kebutuhan |
|---|---|
| FR-12 | Pengguna memilih jenis sampah (Cardboard, Paper, Plastic, Glass, Metal, Textile, E-Waste) beserta ukurannya (Small/Medium/Large). |
| FR-13 | Pengguna bisa menambahkan lebih dari satu jenis sampah dalam satu permintaan pickup. |
| FR-14 | Pengguna bisa mengambil foto sampah melalui kamera atau galeri, dan foto diunggah ke Supabase Storage. |
| FR-15 | Pengguna menentukan alamat penjemputan via peta interaktif (geocoding, pencarian alamat, & GPS) atau teks manual, tanggal, waktu, dan kendaraan yang diinginkan. |
| FR-16 | Sistem menghitung estimasi harga berdasarkan jenis kendaraan (motor roda tiga, mobil pick up, truk kontainer). |
| FR-17 | Pengguna memilih metode pembayaran: Cash, Transfer Bank, atau E-Wallet (QRIS). |
| FR-18 | Sistem menyimpan permintaan pickup ke Firestore collection `pickup_requests` dengan status awal `pending_acceptance`, menunggu persetujuan operator untuk masuk ke `scheduled`. |
| FR-19 | State machine status pickup berjalan dari `draft` / `pending_acceptance` ke `scheduled`, lalu ke `in_process`, dan berakhir di `finished`, `delayed`, atau `cancelled`. |
| FR-20 | Pengguna bisa melihat riwayat semua pickup dengan 3 tab (Riwayat, Proses, Jadwal), filter jenis kendaraan ternormalisasi, dan filter status (Selesai/Tidak Selesai). |
| FR-20a | Simulasi tracking kendaraan berjalan secara real-time di background dengan pergerakan bolak-balik TPS-User, interpolasi rute, dan perhitungan estimasi waktu kedatangan dinamis. |
| FR-20b | Pengguna dapat membatalkan pesanan dari layar pelacakan; status pesanan langsung berubah ke `cancelled` dan proses simulasi dihentikan seketika. |

### Modul: Insentif dan Daur Ulang

| Kode | Kebutuhan |
|---|---|
| FR-21 | Pengguna bisa melaporkan kegiatan daur ulang dengan memilih kategori barang dan mengunggah foto. |
| FR-22 | Laporan daur ulang disimpan ke Firestore collection `recycling_reports` dengan status awal `pending`. |
| FR-23 | Operator memverifikasi laporan secara manual; jika disetujui, service client-side menambahkan ResiCoin ke saldo pengguna. |
| FR-24 | Pengguna bisa melihat saldo ResiCoin dan breakdown penggunaan per kategori (earn, redeem, transfer). |
| FR-25 | Pengguna bisa menukar ResiCoin dengan voucher dari master data `vouchers` (konten dummy di Wave 1). |
| FR-26 | Pengguna bisa mentransfer ResiCoin ke pengguna lain; transaksi dijalankan sebagai Firestore Transaction untuk menjaga konsistensi saldo. |

### Modul: Edukasi dan Pendukung

| Kode | Kebutuhan |
|---|---|
| FR-27 | Aplikasi menampilkan daftar artikel tips lingkungan dari Firestore collection `green_tips`. |
| FR-28 | Artikel bisa difilter berdasarkan kategori (organic, recycling, dll.) dan menampilkan estimasi waktu baca. |
| FR-29 | Halaman profil menampilkan data pengguna, eco score, level, dan daftar voucher yang dimiliki. |
| FR-30 | Pengguna bisa mengubah data profil dan mengakses pusat bantuan. |

---

## 7. Kebutuhan Non-Fungsional

### Keamanan

| Kode | Kebutuhan |
|---|---|
| NFR-1 | PIN 6 digit pengguna disimpan dalam bentuk hash (SHA-256 atau bcrypt) di Firestore, tidak pernah dalam bentuk teks biasa. |
| NFR-2 | Validasi PIN saat ini disimulasikan di sisi client, karena project pelatihan ini menggunakan Spark Plan. |
| NFR-3 | Firestore Security Rules dikonfigurasi agar setiap pengguna hanya bisa membaca dan menulis dokumen miliknya sendiri. |
| NFR-4 | Field sensitif seperti `resicoin_balance` saat ini dikelola dari client menggunakan Firestore Transaction (karena Spark Plan). Di production sungguhan, harus lewat Cloud Function dengan Admin SDK. |
| NFR-5 | Transfer ResiCoin menggunakan Firestore Transaction (`runTransaction`) untuk mencegah race condition dan inkonsistensi saldo. |

### Performa

| Kode | Kebutuhan |
|---|---|
| NFR-6 | Data yang sering ditampilkan (saldo ResiCoin, eco score) di-denormalisasi di dokumen `users` untuk menghindari multiple read. |
| NFR-7 | Query bank sampah menggunakan filter `is_active: true` agar hanya data relevan yang masuk memori. |
| NFR-8 | Query validasi duplikasi nomor telepon dan email menggunakan `.limit(1)` untuk menghentikan pencarian begitu menemukan satu hasil. |

### Kemudahan Penggunaan

| Kode | Kebutuhan |
|---|---|
| NFR-9 | Tombol Continue harus selalu disabled selama form belum valid, untuk mencegah data tidak lengkap terkirim. |
| NFR-10 | Setiap proses async yang memakan waktu menampilkan indikator loading yang jelas agar pengguna tidak merasa aplikasi berhenti. |
| NFR-11 | Pesan error harus spesifik dan mudah dipahami, misalnya "Nomor telepon sudah terdaftar" bukan hanya "Error". |

### Keandalan

| Kode | Kebutuhan |
|---|---|
| NFR-12 | Timestamp semua dokumen menggunakan `FieldValue.serverTimestamp()` agar tidak bergantung pada waktu lokal perangkat yang bisa tidak akurat. |
| NFR-13 | Aplikasi menangani kegagalan koneksi dan permission Firestore dengan pesan error yang informatif lewat SnackBar, bukan crash. |

---

## 8. Ruang Lingkup Proyek

### Yang Dibangun di Wave 1

**Onboarding dan Autentikasi**
- 3 halaman onboarding dengan wave painter dan PageView
- Alur Sign Up multi-langkah: pilih role, nomor telepon, OTP (simulasi), email, password
- Kelengkapan profil: biodata 7 field, pemilihan goals
- Login dengan Firebase Auth dan navigasi berbasis peran

**Direktori Bank Sampah**
- Peta interaktif OpenStreetMap dengan marker bank sampah aktif
- Daftar bank sampah diurutkan berdasarkan jarak GPS
- Sinkronisasi peta dan kartu saat pengguna bernavigasi

**Pemesanan Penjemputan Sampah**
- Pemilihan jenis dan ukuran sampah (multi-item dalam satu request)
- Unggah foto sampah ke Supabase Storage
- Penentuan alamat, tanggal, waktu, jenis kendaraan
- Ringkasan pesanan dengan detail harga dan metode pembayaran
- Penyimpanan ke Firestore dan navigasi ke halaman konfirmasi

**Navigasi Utama**
- Bottom navigation floating pill dengan 3 tab: Home, Activity, Profile
- Home screen dengan header gradient, greeting pengguna, banner carousel, grid layanan

**Fondasi untuk Fitur Lanjutan**
- Layar Activity untuk melihat riwayat pesanan (telah selesai dibangun)
- Halaman fungsional penuh: Profile, Edit Profile, ResiCoin, Recycling, dan Green Tips (telah selesai dibangun)

---

### Yang Sudah Dibangun di Wave 2 (Tahap 9–11)

**Fondasi Role Operator (Tahap 9–10)**
- Routing berbasis role di `main.dart` dan `login_screen.dart` dengan normalisasi case-insensitive (`.trim().toLowerCase()`)
- `OperatorNavigationScreen`: 5-tab shell (Beranda, Penjemputan, Daur Ulang, Users, Profil); inisialisasi FCM (`requestPermission`, simpan `fcm_token`, listener foreground)
- `OperatorHomeScreen`: dashboard metrik real-time dengan 4 kartu statistik (`pending_acceptance`, `in_process`, `pending` verifikasi daur ulang, selesai hari ini), header gradien konsisten dengan `HomeScreen` warga, dan jadwal penjemputan hari ini
- `OperatorPickupListScreen`: daftar semua penjemputan dari seluruh warga dengan filter chip status (Semua / Menunggu / Berjalan / Selesai)
- `OperatorPickupDetailScreen`: detail penjemputan lengkap: carousel foto sampah yang bisa dibuka fullscreen, info warga dengan tombol hubungi, jadwal & lokasi, detail item sampah; aksi kontekstual berdasarkan status: pilih kendaraan + Terima/Tolak Request (saat `pending_acceptance`), Tandai Selesai (saat `in_process`)

**Perbaikan Security Rules**
- Firestore Security Rules diperbarui dengan fungsi `isOperator()` berbasis `get()` untuk memberi akses baca/tulis operator ke seluruh koleksi `pickup_requests` dan `recycling_reports`

**Verifikasi Daur Ulang, Direktori Users & Profil Operator (Tahap 11)**
- `OperatorRecyclingListScreen`: 2 tab (Menunggu/Riwayat), thumbnail `CachedNetworkImage` 64×64, chip status berwarna, filter local memory
- `OperatorRecyclingDetailScreen`: foto 220px fullscreen via `Dialog`, badge status real-time, tombol **Setujui** (memanggil `RecyclingRewardService.processApproval()`) + tombol **Tolak** (bottom sheet alasan opsional)
- `OperatorUsersScreen`: 2 sub-tab (Pengguna `role:resident` / Kurir `role:courier`), search bar rounded pill identik dengan `HomeScreen`, filter local memory berdasarkan nama atau nomor HP
- `OperatorProfileScreen`: header gradien dengan badge pill "Operator", 3 menu tile (Informasi Akun, Notifikasi, Bantuan), tombol Keluar merah
- `OperatorEditProfileScreen`: edit Nama & Nomor HP, email read-only, simpan ke Firestore dengan `SetOptions(merge: true)`

**Penyesuaian Home Screen Resident (Tahap 11)**
- Search bar `HomeScreen` direfaktorisasi dari `showSearch` + `_ServiceSearchDelegate` menjadi **inline `TextField` aktif**: filter grid layanan di local memory, banner disembunyikan saat ada query, judul berubah ke "Hasil Pencarian", tombol clear `×` muncul saat ada teks

**Migrasi Arsitektur dan State Management (Tahap Lanjutan)**
- Aplikasi telah bermigrasi dari Screen-Based Layering ke **Feature-Based Architecture**.
- Penggunaan **Riverpod** untuk state management yang konsisten, aman, dan dapat diprediksi.
- Implementasi **Repository Pattern** untuk seluruh akses data Firestore, sehingga UI tidak memanggil `FirebaseFirestore.instance` secara langsung, melainkan lewat abstraksi repository (misalnya `AuthRepository`, `PickupRepository`).

---

### Yang Tidak Dibangun di Wave 1

| Fitur | Alasan |
|---|---|
| **Pembayaran digital sungguhan** (QRIS, e-wallet, transfer bank real) | Membutuhkan integrasi payment gateway dan proses KYC bisnis yang di luar cakupan Wave 1 |
| **Firebase Phone Auth sungguhan** (SMS OTP) | Membutuhkan Blaze Plan (kartu kredit) untuk pengiriman SMS; disimulasikan di Wave 1 |
| **Tracking kendaraan dengan GPS sungguhan** | Belum ada armada fisik dengan perangkat GPS terpasang; disimulasikan dengan script geopoint bertahap |
| **Panel login operator** | Diselesaikan di Wave 2 (Tahap 9–11); operator kini dapat login via email dan mendapat antarmuka penuh: dashboard, kelola penjemputan, verifikasi daur ulang, direktori pengguna, dan profil |
| **AI klasifikasi sampah otomatis** | MVP menggunakan skema verifikasi manual oleh operator (Skema B), bukan Skema A berbasis AI |
| **Mitra voucher sungguhan** | Belum ada kerja sama bisnis dengan Pegadaian, CarbonEthics, dll.; konten voucher diisi dummy |
| **Fitur komunitas dan multi-role aktif** | Role Community dan Operator ada di UI tapi tidak aktif fungsional di Wave 1 |
| **Ekspor laporan** | Tidak direncanakan untuk versi pertama ini |

---

## 9. Batas Simulasi yang Harus Diketahui Tim

Prinsip yang dipegang: hanya komponen yang bergantung pada infrastruktur fisik atau pihak ketiga berbayar yang disimulasikan. Seluruh logic inti seperti notifikasi, verifikasi, perhitungan koin, dan state transaksi dibangun sungguhan sejak awal.

| Komponen | Status di Wave 1 | Catatan |
|---|---|---|
| OTP verifikasi telepon | Simulasi | Kode OTP ditampilkan di layar untuk testing, bukan dikirim via SMS |
| Pembayaran e-wallet dan transfer | Simulasi | Status berubah ke `simulated_success` setelah jeda, tanpa API bank sungguhan |
| Pembayaran COD | Riil | Uang fisik berpindah tangan saat penjemputan, tidak butuh integrasi |
| Tracking posisi kendaraan | Simulasi | Geopoint digerakkan bertahap oleh script, bukan dari GPS armada nyata |
| Notifikasi push (FCM) | Riil | Firebase Cloud Messaging gratis, tidak butuh simulasi |
| Verifikasi daur ulang | Riil | Operator menekan Setujui/Tolak di `OperatorRecyclingDetailScreen`; reward ResiCoin diproses otomatis via `RecyclingRewardService` |
| Saldo ResiCoin dan level | Riil | Dihitung secara client-side via Firestore Transaction (karena Spark Plan), tidak ada ketergantungan eksternal |
| Konten voucher mitra | Simulasi | Data mitra masih dummy, tapi logic penukaran dan validasi saldo berjalan riil |

---

*Dokumen ini akan terus diperbarui seiring perkembangan proyek. Setiap perubahan fitur atau keputusan arsitektur yang menyimpang dari rencana awal sebaiknya dicatat di sini.*
