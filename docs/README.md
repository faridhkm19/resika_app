# Resika App — Wave 1 MVP

**Resika App** adalah platform manajemen sampah berbasis *mobile* (Flutter) yang menghubungkan warga dengan ekosistem bank sampah digital. Aplikasi ini memungkinkan pengguna menemukan bank sampah terdekat, memesan penjemputan sampah (*pickup booking*), memantau pergerakan armada secara *real-time*, hingga mengumpulkan reward berupa ResiCoin.

---

## Fitur Utama

- **Autentikasi & Profiling**:
  - Alur registrasi bertahap (Phone, Email, Password, OTP simulasi, PIN 6 digit).
  - Manajemen sesi persisten via `FirebaseAuth.instance.authStateChanges()`.
  - Personalisasi biodata, informasi personal, dan target (*goals*) pengguna.
- **Direktori Bank Sampah (Location-Based Services)**:
  - Peta interaktif OpenStreetMap (`flutter_map`) dan sinkronisasi kartu bank sampah.
  - Perhitungan jarak otomatis dari posisi GPS pengguna (`geolocator`).
- **Alur Pemesanan Penjemputan Sampah (Pickup Booking)**:
  - Multi-select jenis dan ukuran sampah beserta upload foto ke **Supabase Storage**.
  - Peta pemilihan alamat penjemputan dengan dukungan geocoding / pencarian alamat Nominatim.
  - Bottom sheet kalkulasi estimasi harga dinamis berdasarkan 3 jenis armada (*3 Wheeler*, *Pick Up Truck*, *Container Truck*).
  - Simulasi metode pembayaran Cash, Bank Transfer, dan E-Wallet (QRIS).
- **Simulasi Live GPS Tracking & Background Service**:
  - Layanan `TrackingSimulator` yang berjalan mandiri di latar belakang (*multi-order background timers*).
  - Interpolasi pergerakan armada bolak-balik dari TPS terdekat ke alamat pengguna.
  - Estimasi waktu kedatangan (ETA) real-time dan perubahan status otomatis menjadi `finished` (*Penjemputan Berhasil*).
  - Dukungan pembatalan pesanan seketika (`cancelled`) dengan penghentian seluruh proses terkait.
- **Sistem Daur Ulang & ResiCoin**:
  - Alur berbasis kamera: FAB kamera → foto langsung → formulir laporan → status verifikasi real-time.
  - Upload foto ke Supabase Storage berjalan di background tanpa memblokir tampilan.
  - `RecyclingRewardService` memproses reward secara atomik via Firestore Transaction saat operator menyetujui laporan (pengganti Cloud Function di Wave 1).
  - Saldo ResiCoin real-time, breakdown per kategori, riwayat transaksi, transfer P2P antar pengguna, dan penukaran voucher.
- **Manajemen Aktivitas & Riwayat Transaksi**:
  - 3 Tab Status: **Riwayat** (selesai, tertunda, dibatalkan), **Proses** (sedang berjalan), dan **Jadwal** (menunggu konfirmasi & terjadwal).
  - Filter interaktif jenis kendaraan ternormalisasi dan status transaksi.

---

## Tech Stack

- **Framework UI**: Flutter (Dart ^3.12.2)
- **Backend & Auth**: Firebase Core, Authentication, & Cloud Firestore
- **File Storage**: Supabase Storage (bucket `resika-photo`)
- **Maps & Geolocation**: `flutter_map`, `latlong2`, `geolocator`, `http` (Nominatim OSM)
- **Arsitektur**: Feature / Screen-Based Layering dengan Dedicated Service Layer (`lib/services/`)

---

## Struktur Direktori Utama

```
resika_app/
├── lib/
│   ├── main.dart                         # Inisialisasi Firebase/Supabase & router sesi (authStateChanges)
│   ├── firebase_options.dart             # Konfigurasi platform Firebase
│   ├── services/                         # Background services & logika reward — 2 file
│   │   ├── tracking_simulator.dart       # Simulator GPS bolak-balik TPS-User, multi-timer background
│   │   └── recycling_reward_service.dart # Firestore Transaction atomik untuk reward daur ulang
│   ├── screens/                          # Layar aplikasi (View & Controller logic) — 32 file
│   │   ├── (auth) onboarding, sign_up_*, login, complete_biodata, personal_info, setting_goals, verify_success
│   │   ├── (main) main_navigation_screen, home_screen, activity_screen, profile_screen
│   │   ├── (waste bank) waste_bank_directory_screen, waste_bank_full_map_screen
│   │   ├── (pickup) pickup_waste, pickup_location, pickup_address_map, pickup_booking_success
│   │   ├── (tracking) live_tracking_screen
│   │   ├── (recycling) recycling_screen, recycling_report_screen, recycling_pending_screen
│   │   ├── (resicoin) resi_coin_screen, voucher_screen, transfer_resicoin_screen
│   │   └── (placeholder) green_tips_screen
│   └── widgets/                          # Komponen UI modular & reusable — 7 file
├── assets/
│   ├── icons/                            # Ikon layanan HomeScreen (6 file PNG)
│   └── banner/                           # Gambar banner carousel lokal (5 file WebP)
├── docs/
│   ├── Architecture.md                   # Dokumentasi arsitektur sistem
│   ├── Database_Schema.md                # Skema lengkap Firestore & aturan data
│   ├── DESIGN_SYSTEM.md                  # Standar desain, token warna, & tipografi
│   ├── PRD.md                            # Product Requirements Document
│   ├── TODO.md                           # Rencana kerja & status progres per tahap
│   ├── Analisis_Project.md               # Analisis teknis proyek (untuk referensi CV)
│   └── Resika_App_Firestore_Schema.md    # Blueprint awal database Firestore
├── pubspec.yaml                          # Dependency management
└── firebase.json                         # Konfigurasi Firebase CLI
```

---

## Dokumentasi Lengkap

Untuk rincian teknis lebih mendalam, silakan merujuk ke dokumen berikut:
- [PRD.md](PRD.md): Latar belakang, tujuan produk, user stories, dan functional requirements.
- [Architecture.md](Architecture.md): Topologi BaaS, struktur kode, dan dependensi sistem.
- [Database_Schema.md](Database_Schema.md): Desain koleksi Firestore, struktur `pickup_requests`, dan subcollection `tracking_logs`.
- [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md): Panduan warna (`_kBlue`, `_kGreen`, `#E57373`), hierarki tipografi, dan tata letak.
- [TODO.md](TODO.md): Roadmap pengembangan bertahap dari Wave 1 hingga persiapan rilis.
