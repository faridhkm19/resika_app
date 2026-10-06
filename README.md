# Resika App

## Platform
![Android](https://img.shields.io/badge/Platform-Android-green?logo=android)

> Aplikasi ini dikembangkan khusus untuk platform **Android**.

**Resika App** adalah platform manajemen sampah berbasis mobile (Flutter) yang menghubungkan warga dengan ekosistem bank sampah digital. Pengguna bisa menemukan bank sampah terdekat, memesan penjemputan sampah, memantau pergerakan armada secara real-time, dan mengumpulkan reward berupa ResiCoin.

Di Wave 2, aplikasi diperluas dengan panel operator penuh untuk mengelola penjemputan, memverifikasi laporan daur ulang, dan mengelola direktori pengguna. Semuanya berjalan dalam satu codebase Flutter yang sama dengan routing otomatis berdasarkan role akun, dibangun di atas arsitektur berbasis fitur menggunakan Riverpod sebagai state management.

---

## Fitur Utama

### Fitur Warga (Resident)

- **Autentikasi dan Profil**: Registrasi bertahap (Phone, Email, Password, OTP simulasi, PIN 6 digit), login persisten via `authStateChanges()`, edit profil dan foto.
- **Direktori Bank Sampah**: Peta interaktif OpenStreetMap, daftar bank sampah terdekat berbasis GPS, tampilan peta penuh dengan sinkronisasi kartu.
- **Pemesanan Penjemputan (Pickup Booking)**: Pilih jenis dan ukuran sampah, upload foto, pilih alamat via peta (geocoding Nominatim + GPS), estimasi harga, simulasi pembayaran (Cash, QRIS, Transfer).
- **Live Tracking Kendaraan**: Simulasi pergerakan armada bolak-balik dari TPS ke lokasi pengguna, estimasi waktu kedatangan real-time, pembatalan pesanan seketika.
- **Daur Ulang dan ResiCoin**: Alur berbasis kamera (foto langsung), formulir laporan, pantau status verifikasi real-time. Reward ResiCoin otomatis saat disetujui operator. Transfer koin P2P, tukar voucher.
- **Riwayat Aktivitas**: 3 tab (Riwayat, Proses, Jadwal), filter status dan jenis kendaraan.
- **Konten**: Green Tips (artikel edukasi dengan filter kategori), Pusat Bantuan.

### Fitur Operator (Wave 2)

- **Dashboard**: 4 kartu statistik real-time (Pengajuan Baru, Sedang Berjalan, Menunggu Verifikasi, Selesai Hari Ini) dan jadwal penjemputan hari ini.
- **Kelola Penjemputan**: Daftar semua pickup request dengan filter chip status, detail lengkap per pesanan, pilih jenis kendaraan, terima atau tolak request, tandai selesai.
- **Verifikasi Daur Ulang**: Daftar laporan dengan foto thumbnail, setujui (reward ResiCoin otomatis via `RecyclingRewardService`) atau tolak dengan alasan via bottom sheet.
- **Direktori Pengguna**: Tab Pengguna (resident) dan Kurir, search bar rounded pill, filter real-time berdasarkan nama atau nomor HP.
- **Profil Operator**: Edit nama dan nomor HP, badge identitas Operator, menu bantuan, logout dengan konfirmasi.
- **Notifikasi FCM**: Token disimpan ke Firestore saat login, notifikasi foreground tampil via SnackBar.

---

## Tech Stack

| Layer | Teknologi |
|---|---|
| Framework | Flutter (Dart ^3.12.2) |
| State Management | Riverpod (`flutter_riverpod`) |
| Auth dan Database | Firebase Auth + Cloud Firestore |
| File Storage | Supabase Storage (bucket `resika-photo`) |
| Maps dan Geolokasi | `flutter_map`, `latlong2`, `geolocator`, `http` (Nominatim OSM) |
| Notifikasi | Firebase Cloud Messaging (FCM) |
| Arsitektur | Feature-Based Architecture dengan Repository Pattern |

> **Kenapa Supabase untuk Storage?** Sejak awal 2026, Firebase Storage mewajibkan upgrade ke Blaze Plan (pay-as-you-go dengan kartu kredit) meskipun pemakaian masih di bawah kuota gratis. Supabase Storage menyediakan tier gratis tanpa informasi pembayaran, sehingga lebih sesuai untuk tahap pengembangan ini.

---

## Struktur Direktori

```
resika_app/
├── lib/
│   ├── main.dart                          # Entry point: inisialisasi Firebase, Supabase, dan ProviderScope
│   ├── firebase_options.dart              # Konfigurasi Firebase per platform (auto-generated FlutterFire CLI)
│   ├── core/
│   │   ├── error/                         # Custom exception classes
│   │   ├── providers/                     # Registrasi global Riverpod repository providers
│   │   └── utils/                         # Utilitas lintas fitur (enums, konversi tanggal)
│   ├── features/                          # Modul fitur terstruktur, masing-masing punya layer Data, Domain, dan Providers
│   │   ├── auth/                          # Autentikasi, user model, auth providers
│   │   ├── content/                       # Green tips, level config, tiket bantuan
│   │   ├── pickup/                        # Pemesanan penjemputan, tracking simulator, pickup summary sheet
│   │   ├── recycling/                     # Laporan daur ulang dan reward service
│   │   ├── resicoin/                      # Saldo koin dan riwayat transaksi
│   │   ├── voucher/                       # Master data dan penukaran voucher
│   │   └── waste_bank/                    # Direktori bank sampah
│   ├── screens/                           # Seluruh layar aplikasi (UI Layer)
│   │   ├── (auth)             onboarding, sign_up_*, login, complete_biodata, personal_info, setting_goals, verify_success
│   │   ├── (resident-main)    main_navigation_screen, home_screen, activity_screen, profile_screen
│   │   ├── (waste bank)       waste_bank_directory_screen, waste_bank_full_map_screen
│   │   ├── (pickup)           pickup_waste, pickup_location, pickup_address_map, pickup_booking_success
│   │   ├── (tracking)         live_tracking_screen
│   │   ├── (recycling)        recycling_screen, recycling_report_screen, recycling_pending_screen
│   │   ├── (resicoin)         resi_coin_screen, voucher_screen, my_vouchers_screen, transfer_resicoin_screen
│   │   ├── (content)          green_tips_list_screen, green_tip_detail_screen, help_center_screen
│   │   ├── (operator-main)    operator_navigation_screen, operator_home_screen
│   │   ├── (operator-pickup)  operator_pickup_list_screen, operator_pickup_detail_screen
│   │   ├── (operator-recycling) operator_recycling_list_screen, operator_recycling_detail_screen
│   │   ├── (operator-users)   operator_users_screen
│   │   └── (operator-profile) operator_profile_screen, operator_edit_profile_screen
│   └── widgets/                           # Komponen UI reusable lintas layar
│       ├── gradient_continue_button.dart
│       ├── loading_widgets.dart
│       ├── resika_text_field.dart
│       ├── resika_page_header.dart
│       ├── resika_back_button.dart
│       ├── resika_help_button.dart
│       └── resika_selectable_option.dart
├── assets/
│   ├── icons/     # Ikon layanan HomeScreen (6 file PNG)
│   └── banner/    # Banner carousel lokal (5 file WebP, tersedia offline)
├── docs/
│   ├── PRD.md               # Product Requirements Document
│   ├── Architecture.md      # Arsitektur teknis, pola per fitur, security rules
│   ├── DESIGN_SYSTEM.md     # Warna, tipografi, spacing, komponen UI
│   ├── Database_Schema.md   # Skema Firestore, struktur koleksi, aturan akses
│   └── TODO.md              # Roadmap dan status progres per tahap (Wave 1 dan Wave 2)
├── pubspec.yaml
└── firebase.json
```

---

## Status Pengembangan

### Wave 1 (Selesai)

Fitur lengkap untuk role Warga (Resident): onboarding, registrasi, login, penjemputan sampah end-to-end, daur ulang dengan reward ResiCoin, direktori bank sampah dengan peta, transfer koin P2P, penukaran voucher, riwayat aktivitas, Green Tips, dan profil.

### Wave 2 (Selesai sebagian)

| Tahap | Nama | Status |
|---|---|---|
| 9 | Fondasi Operator: Login, Routing dan Skema Data | Selesai |
| 10 | Fondasi Operator: Navigasi, Dashboard dan Kelola Penjemputan | Selesai |
| 11 | Fondasi Operator: Verifikasi Daur Ulang, Users dan Profil | Selesai |
| Lanjutan | Migrasi ke Feature-Based Architecture dan Riverpod | Selesai |
| 12 | Penyempurnaan: Cloud Functions Keamanan | Antrian |
| 13 | Penyempurnaan: Notifikasi Lanjutan dan Statistik Resident | Antrian |
| 14 | Penyempurnaan: Dynamic Pricing dan Tracking Real (Kondisional) | Antrian |

---

## Dokumentasi Lengkap

Untuk detail teknis lebih mendalam, semua dokumentasi ada di folder `docs/`:

| Dokumen | Isi |
|---|---|
| [PRD.md](docs/PRD.md) | Latar belakang, tujuan produk, user stories, functional requirements |
| [Architecture.md](docs/Architecture.md) | Topologi BaaS, struktur kode, pola arsitektur berbasis fitur, security rules |
| [Database_Schema.md](docs/Database_Schema.md) | Desain koleksi Firestore, struktur dokumen, aturan akses |
| [DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md) | Token warna, tipografi, spacing, dan panduan komponen UI |
| [TODO.md](docs/TODO.md) | Roadmap pengembangan dari Wave 1 hingga Wave 2 beserta catatan progres |
