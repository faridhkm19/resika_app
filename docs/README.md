# Resika App — Wave 1 MVP

**Resika App** adalah platform manajemen sampah berbasis *mobile* (Flutter) yang menghubungkan warga dengan ekosistem bank sampah digital. Aplikasi ini memungkinkan pengguna menemukan bank sampah terdekat, memesan penjemputan sampah (*pickup booking*), memantau pergerakan armada secara *real-time*, hingga mengumpulkan reward berupa ResiCoin.

---

## 🚀 Fitur Utama

- **Autentikasi & Profiling**:
  - Alur registrasi bertahap (Phone, Email, Password, OTP simulasi).
  - Manajemen sesi persisten via `FirebaseAuth.instance.authStateChanges()`.
  - Personalisasi biodata dan target (*goals*) pengguna.
- **Direktori Bank Sampah (Location-Based Services)**:
  - Peta interaktif OpenStreetMap (`flutter_map`) dan sinkronisasi kartu bank sampah.
  - Perhitungan jarak otomatis dari posisi GPS pengguna (`geolocator`).
- **Alur Pemesanan Penjemputan Sampah (Pickup Booking)**:
  - Multi-select jenis dan ukuran sampah beserta upload foto ke **Supabase Storage**.
  - Peta pemilihan alamat penjemputan dengan dukungan geocoding / pencarian alamat Nominatim.
  - Bottom sheet kalkulasi estimasi harga dinamis berdasarkan 3 jenis armada (*Motor Roda Tiga*, *Mobil Pick Up*, *Truk Kontainer*).
  - Simulasi metode pembayaran Cash dan QRIS.
- **Simulasi Live GPS Tracking & Background Service**:
  - Layanan `TrackingSimulator` yang berjalan mandiri di latar belakang (*multi-order background timers*).
  - Interpolasi pergerakan armada bolak-balik dari TPS terdekat ke alamat pengguna.
  - Estimasi waktu kedatangan (ETA) real-time dan perubahan status otomatis menjadi `finished` (*Penjemputan Berhasil*).
  - Dukungan pembatalan pesanan seketika (`cancelled`) dengan penghentian seluruh proses terkait.
- **Manajemen Aktivitas & Riwayat Transaksi**:
  - 3 Tab Status: **Riwayat** (selesai, tertunda, dibatalkan), **Proses** (sedang berjalan), dan **Jadwal** (menunggu konfirmasi & terjadwal).
  - Filter interaktif jenis kendaraan ternormalisasi dan status transaksi.

---

## 🛠️ Tech Stack

- **Framework UI**: [Flutter](https://flutter.dev/) (Dart ^3.12.2)
- **Backend & Auth**: [Firebase Core, Authentication, & Cloud Firestore](https://firebase.google.com/)
- **File Storage**: [Supabase Storage](https://supabase.com/) (`resika-photo` bucket)
- **Maps & Geolocation**: `flutter_map`, `latlong2`, `geolocator`, `http` (Nominatim OSM)
- **Arsitektur**: Feature / Screen-Based Layering dengan Dedicated Service Layer (`lib/services/`)

---

## 📁 Struktur Direktori Utama

```
resika_app/
├── lib/
│   ├── main.dart                    # Inisialisasi Firebase/Supabase & router sesi (authStateChanges)
│   ├── firebase_options.dart        # Konfigurasi platform Firebase
│   ├── services/                    # Background services & simulasi GPS (TrackingSimulator) — 1 file
│   ├── screens/                     # Layar aplikasi (View & Controller logic) — 28 file
│   │   ├── (auth) onboarding, sign_up_*, login, complete_biodata, setting_goals, verify_success
│   │   ├── (main) main_navigation_screen, home_screen, activity_screen, profile_screen
│   │   ├── (waste bank) waste_bank_directory_screen, waste_bank_full_map_screen
│   │   ├── (pickup) pickup_waste, pickup_location, pickup_address_map, pickup_booking_success
│   │   ├── (tracking) live_tracking_screen
│   │   └── (placeholder) recycling, resi_coin, green_tips, pickup_checkout, pickup_confirmation
│   └── widgets/                     # Komponen UI modular & reusable (Bottom Sheets, Buttons, Fields) — 7 file
├── assets/
│   └── icons/                       # Aset gambar & ikon layanan (5 file PNG)
├── docs/
│   ├── Architecture.md              # Dokumentasi arsitektur sistem
│   ├── Database_Schema.md           # Skema lengkap Firestore & aturan data
│   ├── DESIGN_SYSTEM.md             # Standar desain, token warna, & tipografi
│   ├── PRD.md                       # Product Requirements Document
│   ├── TODO.md                      # Rencana kerja & status progres per tahap
│   ├── Analisis_Project.md          # Analisis teknis proyek (untuk referensi CV)
│   └── Resika-App-Firestore-Schema.md # Blueprint awal database Firestore
├── pubspec.yaml                     # Dependency management
└── firebase.json                    # Konfigurasi Firebase CLI
```

---

## 📖 Dokumentasi Lengkap

Untuk rincian teknis lebih mendalam, silakan merujuk ke dokumen berikut:
- [PRD.md](PRD.md): Latar belakang, tujuan produk, user stories, dan functional requirements.
- [Architecture.md](Architecture.md): Topologi BaaS, struktur kode, dan dependensi sistem.
- [Database_Schema.md](Database_Schema.md): Desain koleksi Firestore, struktur `pickup_requests`, dan subcollection `tracking_logs`.
- [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md): Panduan warna (`_kBlue`, `_kGreen`, `#E57373`), hierarki tipografi, dan tata letak.
- [TODO.md](TODO.md): Roadmap pengembangan bertahap dari Wave 1 hingga persiapan rilis.
