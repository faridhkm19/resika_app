# 🤝 Panduan Kolaborasi Proyek Resika App

> Dokumen ini menjelaskan secara lengkap bagaimana cara memindahkan dan melanjutkan pengembangan proyek **Resika App** ke device rekan tim, tanpa perlu melakukan deployment terlebih dahulu.

---

## 📋 Daftar Isi

1. [Gambaran Situasi Proyek](#1-gambaran-situasi-proyek)
2. [Solusi yang Direkomendasikan: Git + GitHub](#2-solusi-yang-direkomendasikan-git--github)
3. [Langkah A — Setup Git di Device Kamu (Pemilik Proyek)](#3-langkah-a--setup-git-di-device-kamu-pemilik-proyek)
4. [Langkah B — Setup Environment di Device Rekan Tim](#4-langkah-b--setup-environment-di-device-rekan-tim)
5. [File Sensitif yang Harus Diserahkan Manual](#5-file-sensitif-yang-harus-diserahkan-manual)
6. [Struktur Proyek & Apa yang Tidak Perlu Dipindahkan](#6-struktur-proyek--apa-yang-tidak-perlu-dipindahkan)
7. [Verifikasi — Pastikan Proyek Berjalan](#7-verifikasi--pastikan-proyek-berjalan)
8. [Workflow Kolaborasi Setelah Setup](#8-workflow-kolaborasi-setelah-setup)
9. [Troubleshooting Umum](#9-troubleshooting-umum)

---

## 1. Gambaran Situasi Proyek

Proyek **Resika App** saat ini:

| Aspek | Kondisi |
|---|---|
| Framework | Flutter (Dart) |
| Backend Auth | Firebase (Firebase Auth, Firestore, FCM) |
| Backend Storage/DB | Supabase |
| Platform Target | Android (utama), iOS, Web, Windows |
| Version Control | ❌ **Belum ada Git** (belum pernah di-init) |
| Deployment | ❌ Belum ada |

> [!IMPORTANT]
> Proyek ini **belum memiliki Git repository** sama sekali. Ini adalah langkah pertama yang harus dilakukan sebelum bisa berkolaborasi dengan rekan tim.

---

## 2. Solusi yang Direkomendasikan: Git + GitHub

Solusi terbaik untuk kolaborasi tanpa deployment adalah menggunakan **Git** sebagai version control dan **GitHub** (atau GitLab/Bitbucket) sebagai remote repository.

### Mengapa ini solusi terbaik?

```
Device Kamu  ──push──▶  GitHub (Remote)  ──clone──▶  Device Rekan Tim
     │                                                      │
  (origin)                                           (copy lengkap)
```

- ✅ **Gratis** — GitHub menyediakan private repository gratis
- ✅ **Aman** — Kode tersimpan di cloud, tidak hilang jika device rusak
- ✅ **Kolaboratif** — Bisa bekerja bersamaan tanpa konflik (menggunakan branch)
- ✅ **Tidak perlu deployment** — Rekan langsung bisa `run` dari source code
- ✅ **History terjaga** — Semua perubahan tercatat dan bisa di-revert

---

## 3. Langkah A — Setup Git di Device Kamu (Pemilik Proyek)

Lakukan ini di device kamu yang sekarang (Windows).

### A.1 — Install Git (jika belum ada)

Cek apakah Git sudah terinstall:
```powershell
git --version
```

Jika belum, download dan install dari: https://git-scm.com/download/win

---

### A.2 — Buat Akun & Repository di GitHub

1. Buka https://github.com dan buat akun (jika belum punya)
2. Klik tombol **"New repository"**
3. Isi form:
   - **Repository name**: `resika_app`
   - **Visibility**: `Private` ← **Wajib Private** karena ada API key sensitif
   - Jangan centang "Initialize with README"
4. Klik **"Create repository"**
5. Salin URL repository yang muncul, contoh: `https://github.com/username-kamu/resika_app.git`

---

### A.3 — Perbarui File `.gitignore` Sebelum Push

File `.gitignore` saat ini sudah bagus, namun ada beberapa file sensitif yang **HARUS** ditambahkan agar **tidak ikut ter-push ke GitHub**:

Buka file `c:\ProjectResika\resika_app\.gitignore` dan tambahkan baris berikut di bagian bawah:

```gitignore
# Konfigurasi lokal Android (berisi path SDK di device masing-masing)
android/local.properties

# File konfigurasi Firebase — akan diserahkan manual ke rekan tim
android/app/google-services.json
# ios/Runner/GoogleService-Info.plist  # uncomment jika ada file ini untuk iOS

# Environment variables / secrets (jika menggunakan .env)
.env
*.env
```

> [!WARNING]
> Jangan pernah push `google-services.json` atau API key ke repository **publik**. Meskipun repository **private**, tetap baik untuk membiasakan praktik ini. File-file ini akan diserahkan secara manual ke rekan tim (lihat [Bagian 5](#5-file-sensitif-yang-harus-diserahkan-manual)).

---

### A.4 — Inisialisasi Git & Push ke GitHub

Buka terminal/PowerShell, lalu jalankan perintah berikut **satu per satu**:

```powershell
# Masuk ke folder proyek
cd c:\ProjectResika\resika_app

# 1. Inisialisasi git repository lokal
git init

# 2. Tambahkan semua file ke staging (git akan otomatis mengabaikan yang ada di .gitignore)
git add .

# 3. Buat commit pertama
git commit -m "feat: initial commit - Resika App"

# 4. Ganti nama branch default ke 'main' (standar modern)
git branch -M main

# 5. Hubungkan ke GitHub (ganti URL dengan milik kamu)
git remote add origin https://github.com/username-kamu/resika_app.git

# 6. Push kode ke GitHub
git push -u origin main
```

Setelah berhasil, buka halaman GitHub repository kamu — kode sudah ada di sana.

---

### A.5 — Tambahkan Rekan Tim sebagai Collaborator

1. Di halaman GitHub repository, buka **Settings** → **Collaborators**
2. Klik **"Add people"**
3. Masukkan username atau email GitHub rekan tim
4. Pilih role: **"Write"** (agar bisa push kode)
5. Klik **"Add collaborator"**

Rekan tim akan menerima undangan melalui email.

---

## 4. Langkah B — Setup Environment di Device Rekan Tim

Rekan tim perlu menyiapkan environment Flutter sebelum bisa menjalankan proyek.

### B.1 — Install Flutter SDK

1. Download Flutter SDK dari https://docs.flutter.dev/get-started/install
2. Pilih sistem operasi device rekan tim (Windows/macOS/Linux)
3. Ikuti panduan instalasi resmi Flutter
4. Verifikasi instalasi:
   ```bash
   flutter doctor
   ```
   Pastikan tidak ada error kritis (✅) pada output. Error terkait Xcode bisa diabaikan jika tidak menarget iOS.

---

### B.2 — Install Android Studio & Android SDK

Karena target utama adalah Android:

1. Download Android Studio dari https://developer.android.com/studio
2. Install Android Studio
3. Buka Android Studio → **SDK Manager** → Install:
   - Android SDK (minimal API Level 21)
   - Android SDK Build-Tools
   - Android Emulator (opsional, bisa gunakan device fisik)
4. Setujui lisensi SDK:
   ```bash
   flutter doctor --android-licenses
   ```
   > **Catatan:** Jika muncul peringatan *"Warning: The --licenses option is no longer needed"*, Anda bisa mengabaikannya. Ini wajar terjadi pada versi Android SDK Command-line Tools terbaru.

---

### B.3 — Install VS Code + Extension Flutter (Rekomendasi)

1. Download VS Code dari https://code.visualstudio.com/
2. Install extension:
   - **Flutter** (by Dart Code)
   - **Dart** (by Dart Code)

---

### B.4 — Clone Repository dari GitHub

```bash
# Clone repository (ganti URL dengan milik kamu)
git clone https://github.com/username-kamu/resika_app.git

# Masuk ke folder proyek
cd resika_app
```

---

### B.5 — Terima & Tempatkan File Sensitif

Setelah clone, rekan tim perlu menempatkan **file-file sensitif** yang tidak ada di GitHub (karena ada di `.gitignore`). Lihat detail di [Bagian 5](#5-file-sensitif-yang-harus-diserahkan-manual).

---

### B.6 — Install Dependencies

```bash
# Download semua package/dependency dari pubspec.yaml
flutter pub get
```

---

### B.7 — Jalankan Proyek

Hubungkan device Android atau buka emulator, lalu:

```bash
# Cek device yang tersedia
flutter devices

# Jalankan aplikasi
flutter run
```

---

## 5. File Sensitif yang Harus Diserahkan Manual

> [!CAUTION]
> File-file ini **tidak ada di GitHub** karena sengaja diabaikan oleh `.gitignore`. Kamu harus menyerahkan file-file ini ke rekan tim secara aman (misalnya via Google Drive private, WhatsApp, atau USB).

### Daftar File Sensitif Proyek Resika:

| No | File | Lokasi di Proyek | Keterangan |
|---|---|---|---|
| 1 | `google-services.json` | `android/app/google-services.json` | Konfigurasi Firebase untuk Android. **Wajib ada** untuk menjalankan Firebase. |
| 2 | `firebase_options.dart` | `lib/firebase_options.dart` | Konfigurasi Firebase untuk Flutter/Dart. File ini saat ini **ada di repo**, tapi perlu diperiksa apakah sudah masuk `.gitignore`. |

> [!NOTE]
> **Catatan tentang Supabase URL & Anon Key**: Saat ini, Supabase URL dan Anon Key langsung ditulis di `lib/main.dart`. Ini **kurang aman** untuk proyek jangka panjang. Pertimbangkan untuk memindahkannya ke file `.env` di masa mendatang menggunakan package `flutter_dotenv`.

### Cara Menyerahkan File Sensitif dengan Aman:

**Opsi 1 — Google Drive / OneDrive (Mudah)**
- Upload file ke folder Google Drive yang hanya dibagikan ke rekan tim
- Rekan tim download dan tempatkan di lokasi yang benar

**Opsi 2 — Lewat USB / LAN (Paling Aman)**
- Salin langsung file via USB drive atau sharing LAN lokal

**Jangan kirim via grup chat publik atau email yang tidak terenkripsi.**

---

## 6. Struktur Proyek & Apa yang Tidak Perlu Dipindahkan

Berikut gambaran apa yang terjadi saat clone vs yang perlu diserahkan manual:

```
resika_app/
│
├── lib/                     ✅ Dari GitHub (kode Dart)
│   ├── main.dart
│   ├── firebase_options.dart  ⚠️  Cek apakah sudah di .gitignore
│   ├── screens/
│   ├── services/
│   └── widgets/
│
├── android/
│   ├── app/
│   │   ├── google-services.json  🔴 SERAHKAN MANUAL
│   │   └── build.gradle.kts     ✅ Dari GitHub
│   └── local.properties          🔴 Generate otomatis (tidak perlu dipindahkan)
│
├── assets/                  ✅ Dari GitHub
├── pubspec.yaml             ✅ Dari GitHub
├── pubspec.lock             ✅ Dari GitHub
│
├── build/                   ❌ Tidak ada di GitHub (generate otomatis via flutter run)
├── .dart_tool/              ❌ Tidak ada di GitHub (generate otomatis via flutter pub get)
└── .pub-cache/              ❌ Tidak ada di GitHub (generate otomatis)
```

---

## 7. Verifikasi — Pastikan Proyek Berjalan

Setelah semua langkah di atas, rekan tim perlu melakukan verifikasi:

```bash
# 1. Pastikan environment Flutter siap
flutter doctor -v

# 2. Pastikan semua dependency terinstall
flutter pub get

# 3. Cek apakah ada error kompilasi
flutter analyze

# 4. Jalankan aplikasi
flutter run
```

**Checklist verifikasi:**

- [ ] `flutter doctor` tidak ada error kritis (❌)
- [ ] `flutter pub get` selesai tanpa error
- [ ] File `android/app/google-services.json` sudah ada di tempatnya
- [ ] Aplikasi bisa di-build dan berjalan di emulator/device
- [ ] Bisa login menggunakan Firebase Auth
- [ ] Koneksi ke Supabase berfungsi

---

## 8. Workflow Kolaborasi Setelah Setup

Setelah semua setup selesai, ini adalah workflow harian yang direkomendasikan:

### Alur Kerja dengan Git Branch

```
main (branch utama, selalu stabil)
├── feature/home-screen     ← Rekan tim mengerjakan fitur ini
└── feature/profile-screen  ← Kamu mengerjakan fitur ini
```

**Untuk Kamu (Pemilik Proyek):**
```bash
# Sebelum mulai kerja, ambil perubahan terbaru dari GitHub
git pull origin main

# Buat branch baru untuk fitur yang sedang dikerjakan
git checkout -b feature/nama-fitur

# Setelah selesai, push ke GitHub
git add .
git commit -m "feat: deskripsi perubahan"
git push origin feature/nama-fitur
```

**Untuk Rekan Tim:**
```bash
# Ambil perubahan terbaru
git pull origin main

# Buat branch untuk fiturnya
git checkout -b feature/nama-fitur-rekan

# Setelah selesai
git add .
git commit -m "feat: deskripsi perubahan"
git push origin feature/nama-fitur-rekan
```

**Merge ke Main:**
Gunakan fitur **Pull Request** di GitHub untuk review kode sebelum merge ke `main`.

---

## 9. Troubleshooting Umum

### ❌ Error: `google-services.json not found`
**Solusi**: File ini belum ditempatkan. Minta file dari pemilik proyek dan tempatkan di `android/app/google-services.json`.

---

### ❌ Error: `Flutter SDK not found`
**Solusi**: Flutter belum terinstall atau PATH belum dikonfigurasi. Jalankan ulang installer Flutter dan pastikan direktori `flutter/bin` ada di sistem PATH.

---

### ❌ Error: `No connected devices`
**Solusi**:
- Pastikan emulator Android berjalan, atau
- Device fisik terhubung via USB dengan **USB Debugging** diaktifkan

---

### ❌ Error saat `flutter pub get` — package tidak ditemukan
**Solusi**: Pastikan koneksi internet aktif. Jika menggunakan proxy/VPN, konfigurasi pub untuk melewatinya.

---

### ❌ Error: `Gradle build failed`
**Solusi**:
```bash
cd android
./gradlew clean
cd ..
flutter clean
flutter pub get
flutter run
```

---

### ❌ Error: Firebase initialization failed
**Solusi**: Pastikan:
1. File `google-services.json` sudah ada dan valid
2. Package name di `build.gradle.kts` sama dengan yang ada di Firebase Console

---

## 📌 Ringkasan Langkah Cepat

```
DEVICE KAMU (Pemilik)               DEVICE REKAN TIM
─────────────────────               ────────────────────────────
1. Install Git                      1. Install Flutter SDK
2. Tambah .gitignore entries        2. Install Android Studio
3. git init + git add + commit      3. Install VS Code + Extension Flutter
4. Buat repo di GitHub (Private)    4. git clone <URL>
5. git push origin main             5. Terima file sensitif (google-services.json)
6. Tambah rekan sebagai             6. Tempatkan file di lokasi yang benar
   Collaborator di GitHub           7. flutter pub get
7. Kirimkan file sensitif           8. flutter run ✅
   secara aman ke rekan
```

---

*Dokumen ini dibuat spesifik untuk proyek **Resika App** — Flutter + Firebase + Supabase.*
*Dibuat: 27 Agustus 2026*
