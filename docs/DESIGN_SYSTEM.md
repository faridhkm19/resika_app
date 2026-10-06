# Design System
## Resika App Wave 1 MVP

---

## 1. Landasan Pemikiran

Resika App adalah aplikasi yang mengajak warga untuk bertindak, bukan sekadar membaca informasi. Setiap kali pengguna membuka aplikasi, tujuannya konkret: memesan penjemputan sampah, melaporkan hasil daur ulang, atau mengecek saldo ResiCoin. Karena itu, desain yang dipilih bukan desain yang tampil mewah demi kemewahan itu sendiri, tapi desain yang terasa segar, hangat, dan langsung membawa pengguna pada aksi.

Karakter visual yang dikejar ada tiga:

**Bersih tapi tidak dingin.** Background putih solid dipakai di hampir semua layar untuk keterbacaan maksimal. Tapi supaya tidak terasa steril, elemen-elemen aksen hijau dan biru hadir di titik-titik yang tepat: header, tombol aksi utama, dan floating navigation bar.

**Energik lewat warna gradien.** Dua warna utama dalam aplikasi adalah biru (#5DA1D2) dan hijau (#66B054). Keduanya tidak dipakai terpisah, tapi selalu berpasangan sebagai gradien dari kiri ke kanan atau dari kiri atas ke kanan bawah. Pasangan warna ini memberi kesan yang aktif dan optimistik, yang cocok untuk tema lingkungan dan daur ulang.

**Jelas dalam hierarki.** Pengguna harus selalu tahu mana yang bisa ditekan, mana yang sedang aktif, dan mana yang belum tersedia. Tombol utama selalu tampil penuh dengan gradien saat bisa ditekan, dan berubah menjadi abu-abu jika kondisinya belum memenuhi syarat. Tidak ada tombol aktif yang terlihat seperti teks biasa, dan tidak ada teks biasa yang terlihat seperti tombol.

---

## 2. Token Warna

Tidak ada CSS variable system di Flutter seperti di web. Semua token warna didefinisikan sebagai konstanta Dart di dalam masing-masing file yang memakainya, mengikuti pola `const Color _kBlue = Color(0xFF5DA1D2)`. Konvensi ini konsisten di seluruh codebase.

### 2.1 Palet Utama

| Nama | Hex | Peran |
|---|---|---|
| Resika Blue | `#5DA1D2` | Sisi kiri semua elemen gradien: header, tombol utama, NavBar aktif |
| Resika Green | `#66B054` | Sisi kanan semua elemen gradien: tanda sukses, aksen badge |

Kedua warna ini selalu muncul berpasangan sebagai `LinearGradient`. Tidak ada satu pun komponen utama yang hanya memakai satu dari keduanya secara solid.

### 2.2 Warna Pendukung

| Nama | Hex / Nilai | Peran |
|---|---|---|
| Background utama | `#FFFFFF` / `Colors.white` | Latar hampir semua layar |
| Teks utama | `#1A1A1A` | Heading, body text, label tombol |
| Teks sekunder | `#AAAAAA` / `Colors.grey.shade500` | Hint text, label non-aktif |
| Border | `#E8E8E8` | Border kartu layanan, divider |
| Disabled button | `Colors.grey.shade300` | Tombol yang belum bisa ditekan |
| Disabled button text | `Colors.grey.shade600` | Teks di atas tombol disabled |
| Shadow tombol aktif | `#335DA1D2` (biru 20% opacity) | Drop shadow tombol GradientContinueButton saat enabled |
| Overlay navbar | `Colors.grey.shade200` (85% opacity) | Latar floating pill navigation bar |
| Status Batal / Peringatan | `#E57373` / `const Color(0xFFE57373)` | Aksen status dibatalkan (`cancelled`), tertunda (`delayed`), dan tombol aksi pembatalan |
| Background Soft Red | `#FFEBEE` / `const Color(0xFFFFEBEE)` | Latar badge/border lembut untuk status tidak selesai/dibatalkan |

### 2.3 Standarisasi Warna Aksi & Status

Warna merah/koral lembut (`#E57373`) secara konsisten digunakan khusus untuk merepresentasikan status pesanan yang dibatalkan (`cancelled`), pesanan tertunda (`delayed`), serta aksi pembatalan penjemputan di `LiveTrackingScreen`. Semua aksi positif dan utama tetap berpegang pada gradien hijau-biru (`_kBlue` dan `_kGreen`).

---

## 3. Tipografi

Resika App tidak mendaftarkan font kustom apapun di `pubspec.yaml`. Aplikasi mengandalkan **system font** masing-masing platform: Roboto di Android dan SF Pro di iOS. Ini adalah pilihan pragmatis yang menjaga APK tetap ringan dan render tetap konsisten dengan sistem operasi pengguna.

### Skala Teks yang Dipakai

| Konteks | fontSize | fontWeight | Contoh Penggunaan |
|---|---|---|---|
| Section label besar | 20–22 | w700 / bold | Judul halaman onboarding |
| Section label kecil | 15 | w700 / bold | Label "Our Services" di HomeScreen |
| Body standar | 14–15 | w400–w500 | Konten kartu, teks form |
| Label tombol | 15 | w600 | Label GradientContinueButton |
| Teks kecil sekunder | 11–12 | w400–w600 | Tag banner carousel, caption |
| Error message | 12 | w400 | Pesan error di bawah field login |

Tidak ada token variabel terpusat untuk skala ini di Wave 1. Setiap nilai fontSize ditulis langsung di masing-masing widget. Ini adalah area yang perlu dikonsolidasikan ke dalam `TextStyle` terpusat di Wave 2.

---

## 4. Spacing dan Layout

Sistem spacing dibangun di atas kelipatan 4px, yang merupakan standar umum Flutter. Beberapa nilai yang paling sering muncul di kodebase:

| Nilai | Frekuensi | Konteks Penggunaan |
|---|---|---|
| 4px | Jarang | Jarak antar elemen sangat rapat (dot indicator NavBar) |
| 8px | Cukup sering | Jarak antara ikon dan label dalam kartu |
| 12px | Sering | Gap antar kartu di service grid, spacing vertikal antar elemen |
| 16px | Paling sering | Gap vertikal antar section utama di HomeScreen |
| 20px | Sering | Padding horizontal HomeScreen header dan service section |
| 24px | Sering | Padding horizontal standar di layar form (LoginScreen, SignUp*Screen) |
| 28px | Terkadang | Jarak di bawah page header sebelum form field pertama |
| 100px | Khusus | Bottom padding di HomeScreen supaya konten tidak tertutup NavBar |

**Padding horizontal standar:** layar bertema form (login, sign up, biodata, goals) memakai `horizontal: 24px`. Layar bertema konten (home, pickup, directory) memakai `horizontal: 20px`. Perbedaan ini halus tapi konsisten dan memberi persepsi ruang yang berbeda antara layar kerja dan layar transaksional.

---

## 5. Border Radius

| Nilai | Konteks Penggunaan |
|---|---|
| 6px | Indikator search bar aktif |
| 12px | Input field, tombol utama (GradientContinueButton), tombol "Create New Account" |
| 14px | Kartu layanan di HomeScreen service grid |
| 16px | Banner carousel |
| 20px | Tag label di banner carousel |
| 30px | Search bar melayang di atas peta interaktif |
| 50px | Floating pill navigation bar |

---

## 6. Komponen UI yang Sudah Dibangun

### 6.1 GradientContinueButton

**File:** `lib/widgets/gradient_continue_button.dart`

Tombol utama yang dipakai di setiap layar yang butuh aksi primer. Karakteristiknya:

- Lebar penuh (`double.infinity`)
- Tinggi tetap 52px
- Border radius 12px
- Saat `isEnabled: true`: gradien biru ke hijau dari kiri atas ke kanan bawah, dengan shadow biru tipis
- Saat `isEnabled: false`: solid abu-abu (`grey.shade300`), teks abu-abu gelap, tidak bisa ditekan sama sekali
- Transisi antar state menggunakan `AnimatedContainer` dengan durasi 250ms agar tidak berkedip tiba-tiba
- Parameter `label` untuk teks, `isEnabled` untuk state, `onPressed` untuk callback

Cara penggunaan yang benar:

```dart
GradientContinueButton(
  label: 'Continue',
  isEnabled: _isFormValid, // computed getter, true jika semua validasi lolos
  onPressed: _onSubmit,
)
```

Tombol ini juga dipakai di `LoginScreen` dengan label `'Login'` dan di berbagai layar Sign Up dengan label `'Continue'`. Konsistensinya membuat pengguna langsung tahu tombol ini adalah aksi yang membawa mereka maju.

---

### 6.2 ResikaTextField

**File:** `lib/widgets/resika_text_field.dart`

Input field standar yang dipakai di seluruh layar form (login, sign up, biodata). Parameter yang diterima:
- `label`: teks di atas field (opsional)
- `hintText`: placeholder di dalam field
- `controller`: `TextEditingController`
- `keyboardType`: jenis keyboard opsional
- `obscureText`: untuk field password
- `suffix`: widget di ujung kanan field (opsional)
- `inputFormatters`: formatter input opsional
- `onChanged`: callback saat teks berubah (opsional)

Karena field password juga butuh tombol show/hide, `ResikaTextField` dipakai dalam `Stack` dan tombol ikon ditaruh sebagai layer di atas menggunakan `Positioned`. Untuk kasus yang lebih sederhana, parameter `suffix` bisa digunakan langsung.

---

### 6.3 ResikaPageHeader

**File:** `lib/widgets/resika_page_header.dart`

Header standar untuk layar-layar form dan flow. Menampilkan:
- Judul halaman
- Tombol back (via parameter `onBackPressed`)
- Trailing widget opsional (biasanya `ResikaHelpButton`)

Dipakai di: `LoginScreen`, `SignUpPhoneScreen`, `SignUpOtpScreen`, `SignUpEmailScreen`, `SignUpPasswordScreen`, `CompleteBiodataScreen`, `SettingGoalsScreen`, `PickupWasteScreen`, `PickupLocationScreen`.

---

### 6.4 ResikaBackButton

**File:** `lib/widgets/resika_back_button.dart`

Tombol lingkaran untuk navigasi mundur. Bisa dipakai standalone di layar yang butuh tombol back di posisi yang tidak standar atau tidak memakai `ResikaPageHeader`.

---

### 6.5 ResikaHelpButton

**File:** `lib/widgets/resika_help_button.dart`

Tombol ikon tanda tanya yang selalu muncul di pojok kanan atas berpasangan dengan `ResikaPageHeader`. Saat ini tapped, callback-nya masih kosong (`// TODO: Open help / FAQ`). Tombol ini ada secara visual tapi belum fungsional di Wave 1.

---

### 6.6 ResikaSelectableOption

**File:** `lib/widgets/resika_selectable_option.dart`

Kartu selectable yang dipakai di `SettingGoalsScreen` untuk memilih goal. Menampilkan pilihan yang bisa ditandai terpilih atau tidak terpilih. Didesain untuk mendukung multi-select.

---

### 6.7 PickupSummarySheet

**File:** `lib/features/pickup/widgets/pickup_summary_sheet.dart`

Ini bukan satu widget, tapi satu file yang berisi tiga class berbeda. Dipanggil via `showModalBottomSheet` dari `PickupLocationScreen`.

**PickupSummarySheet (class utama)**
Bottom sheet yang merangkum seluruh data pesanan pickup. Menerima data dari layar-layar sebelumnya via constructor: `selectedWasteItems`, `wastePhotoUrls`, `address`, `phoneNumber`, `selectedDate`, `selectedTime`, dan `message` (opsional). Di sinilah semua data dikumpulkan dan akhirnya ditulis ke Firestore saat tombol Book ditekan.

**`_VehicleSelectorSheet` (inner bottom sheet)**
Bottom sheet kedua yang muncul di atas `PickupSummarySheet` saat pengguna mengetuk bagian pemilihan kendaraan. Menampilkan 3 opsi kendaraan:

| Kendaraan | Ikon Material | Estimasi Waktu |
|---|---|---|
| 3 Wheeler | `Icons.pedal_bike` | Pickup within 1–2 hours |
| Pick Up Truck | `Icons.local_shipping` | Pickup within 1–2 hours |
| Container Truck | `Icons.fire_truck` | Pickup within 2–4 hours |

**`_PaymentSelectorSheet` (inner bottom sheet)**
Bottom sheet ketiga untuk memilih metode pembayaran. Tiga opsi: Cash, Bank Transfer, dan E-Wallet. Default terpilih adalah Cash. Untuk Bank Transfer dan E-Wallet, ada label kecil "(simulated)" di bawah nama metode untuk menandai bahwa proses pembayarannya tidak melewati API bank sungguhan.

---

## 7. Pola Interaksi

### 7.1 State Tombol Utama

Ini adalah aturan paling penting dan paling konsisten di seluruh aplikasi. Setiap layar yang punya tombol aksi utama mengikuti pola yang sama:

1. Layar menghitung getter boolean, biasanya `_isFormValid`
2. Getter ini mengecek apakah semua field yang wajib sudah terisi dan valid
3. Nilai getter ini dioper ke parameter `isEnabled` di `GradientContinueButton`
4. Setiap kali state berubah (`TextEditingController.addListener` memanggil `setState`), getter dihitung ulang dan tampilan tombol diperbarui

Tidak ada tombol aksi utama yang selalu aktif tanpa pengecekan. Ini berlaku di semua layar dari Sign Up sampai Pickup.

### 7.2 Loading State

Saat operasi async sedang berjalan (login, simpan data, upload foto), tombol aksi diganti secara visual. Pola yang dipakai di `LoginScreen`:

```dart
_isLoading
    ? const Center(
        child: SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
      )
    : GradientContinueButton(
        label: 'Login',
        isEnabled: _isFormValid,
        onPressed: _onLogin,
      ),
```

Ini mencegah pengguna menekan dua kali dan mengirim request duplikat ke Firebase.

### 7.3 Pesan Error Inline

Error ditampilkan di dalam layar, tepat di bawah elemen yang relevan, bukan lewat dialog popup. Di `LoginScreen`, ini berupa `Text` merah 12px yang muncul kondisional menggunakan `if (_errorMessage != null) ...`. Teks error ditulis spesifik per kode Firebase Auth, misalnya "Email atau password salah, silakan coba lagi" untuk kode `wrong-password`, dan "Tidak ada koneksi internet" untuk `network-request-failed`.

---

## 8. Komponen Layout Kunci per Layar

### 8.1 HomeScreen

Layar ini paling banyak komponen visualnya dan punya struktur berlapis yang perlu dipahami sebelum memodifikasinya:

**Header gradien (full-width):** `Container` dengan `LinearGradient` biru ke hijau, menampung `SafeArea` supaya tidak ketabrak status bar. Di dalamnya ada avatar profil, sapaan pengguna ("Good morning, [nama]"), ikon notifikasi (belum fungsional, ada TODO), dan baris alamat. Padding dalam header adalah `fromLTRB(20, 12, 20, 24)`. Data pengguna (nama, alamat) diambil secara real-time via stream Firestore.

**Search bar:** Secara visual terlihat seperti input field yang bisa diketik, tapi sebenarnya `readOnly: true`. Ketika diketuk, ia memanggil `showSearch()` dengan `_ServiceSearchDelegate`. Ini adalah pola umum di Flutter untuk search overlay.

**Banner carousel:** `PageView` tinggi 172px, padding horizontal 20px, radius 16px. Memuat gambar dari **aset lokal** (`assets/banner/`) dalam format **WebP** menggunakan `Image.asset()`. Ada gradient overlay hitam di bawah setiap gambar untuk membuat label tag terbaca. Dot indicator di bawah carousel dianimasikan dengan `AnimatedContainer` (280ms).

**Service grid:** `GridView.count` dengan 2 kolom, mainAxisSpacing dan crossAxisSpacing masing-masing 12px, `childAspectRatio: 1.0` (kartu persegi). Setiap kartu memakai `Material` + `InkWell` agar ada ripple effect saat diketuk. Gambar ikon dari `assets/icons/` ditampilkan sebesar 80x80px di tengah kartu, dengan label teks 13px w600 di bawahnya.

**Bottom padding:** `SizedBox(height: 100)` di akhir scroll content supaya konten terakhir tidak tertutup floating NavBar.

### 8.2 MainNavigationScreen (Floating Pill NavBar)

NavBar dikustomisasi dari nol, tidak memakai `BottomNavigationBar` bawaan Flutter. Strukturnya:

- `Stack` di atas `IndexedStack` (untuk menjaga state tiap tab)
- NavBar di-`Positioned` di bawah, `bottom: safeAreaInset + 12`
- Latar NavBar: `Colors.grey.shade200` dengan opacity 0.85 dan radius 50px (lingkaran penuh)
- NavBar memiliki notch (lekukan ke atas) di posisi tengah menggunakan `ClipPath` dengan `_SemicircleNotchClipper`
- Tiap tab: `AnimatedContainer` 56x56px berbentuk lingkaran
- Tab aktif: gradien biru-hijau dengan box shadow
- Tab tidak aktif: solid putih tanpa shadow
- Ikon: Material Icons (`Icons.home`, `Icons.event_note`, `Icons.person`)
- Tidak ada label teks di bawah ikon

### 8.3 Layar Operator (Wave 2)

Seluruh layar operator mengikuti aturan konsistensi yang sama dengan layar warga. Berikut pola desain yang ditetapkan:

**OperatorNavigationScreen (5-tab shell):**
Menggunakan `BottomNavigationBar` bawaan Flutter dengan 5 tab: Beranda (`Icons.home`), Penjemputan (`Icons.local_shipping_outlined`), Daur Ulang (`Icons.recycling`), Users (`Icons.people_outline`), Profile (`Icons.person_outline`). Tab aktif menggunakan warna `_kBlue`.

**OperatorHomeScreen (Beranda Operator):**
- Header: identik dengan `HomeScreen` warga: `Container` dengan `LinearGradient` biru ke hijau (kiri ke kanan), `SafeArea(bottom: false)`, padding `fromLTRB(20, 12, 20, 24)`, avatar profil operator, sapaan "Selamat Datang / Halo, [nama]", dan ikon notifikasi dengan dot merah.
- Grid metrik: `GridView.count` 2 kolom, `childAspectRatio: 1.05`, 4 kartu statistik. Setiap kartu menggunakan pola modern: ikon di dalam "badge" bersudut tumpul (opacity 10% dari warna kartu), angka besar `34px w800`, judul abu-abu `13px w600`, watermark ikon raksasa `80px` di sudut kanan bawah dengan opacity 6%, dan *glowing shadow* sesuai warna kartu.
- Kartu biru (`_kBlue`): Pengajuan Baru, Sedang Berjalan, Menunggu Verifikasi. Kartu hijau (`_kGreen`): Selesai Hari Ini.

**OperatorPickupListScreen:**
- Header: `Container` dengan `LinearGradient` (kiri ke kanan) + `SafeArea(bottom: false)`: judul "Daftar Penjemputan" di tengah. Pola identik dengan `ActivityScreen`.
- Filter tab status (Semua / Menunggu / Berjalan / Selesai) menggunakan `SingleChildScrollView` horizontal dengan chip pilihan.

**OperatorPickupDetailScreen:**
- Header: `SafeArea(bottom: false)` + `Padding(fromLTRB(24, 8, 24, 0))` + `ResikaPageHeader`: identik dengan `RecyclingScreen`.
- Card thumbnail foto sampah: muncul setelah badge status, sebelum informasi warga. Berisi label section dengan ikon `photo_library_outlined` dalam badge hijau, teks "Foto Sampah", jumlah foto, dan horizontal scroll `ListView` thumbnail berukuran 110×110px. Foto dapat dibuka fullscreen via `Dialog`.
- Badge status, info warga + tombol hubungi, jadwal & lokasi, detail item sampah, dan tombol update status mengikuti pola yang sudah ada.



### 8.4 Layar Form (Sign Up, Login, Biodata)

Semua layar form mengikuti pola yang sama:
- `Scaffold` dengan `backgroundColor: Colors.white`
- `SafeArea` di body
- `Padding` horizontal 24px
- `ResikaPageHeader` di atas
- Field-field form di tengah
- `Spacer()` mendorong tombol ke bawah
- `GradientContinueButton` di paling bawah

Konsistensi pola ini membuat pengguna tidak perlu beradaptasi ulang saat berpindah antar layar Sign Up yang urutannya panjang.

---

## 9. Aset yang Digunakan

### 9.1 Ikon Layanan (assets/icons/)

| File | Label Tampil | Dipakai di |
|---|---|---|
| `pick_up.png` | Pick Up | Kartu grid HomeScreen |
| `recycling.png` | Recycling | Kartu grid HomeScreen |
| `resi_coins.png` | ResiCoins | Kartu grid HomeScreen |
| `waste_bank.png` | Waste Bank | Kartu grid HomeScreen |
| `green_tips.png` | Green Tips | Kartu grid HomeScreen |
| `Logo Resika App.png` |, | Logo aplikasi |

Ukuran render: 80x80px dengan `BoxFit.contain`. Tidak dipakai di NavBar.

### 9.2 Gambar Banner Lokal (assets/banner/)

Banner carousel di HomeScreen memuat gambar dari **aset lokal** (`assets/banner/`) menggunakan `Image.asset()`. Tidak ada ketergantungan pada URL jaringan.

| File | Konten |
|---|---|
| `gambardaurulang.webp` | Tema daur ulang |
| `gambargogreen.webp` | Tema go green |
| `gambarlingkungan.webp` | Tema lingkungan |
| `gambarsampahplastik.webp` | Tema sampah plastik |
| `gambarzerowaste.webp` | Tema zero waste |

Karena gambar bersifat lokal, banner tetap tampil dengan baik meskipun perangkat tidak terhubung ke internet.

---

## 10. Hal yang Belum Selesai dan Perlu Diperhatikan

Ini bukan daftar bug, tapi catatan desain dan teknis yang ada di kondisi Wave 1 dan perlu diselesaikan sebelum rilis:

| Item | Kondisi Saat Ini | Yang Perlu Dilakukan |
|---|---|---|
| Warna error inline | Memakai `Colors.red` langsung | Konsolidasikan ke token warna, misalnya `kErrorRed = Color(0xFFD32F2F)` |
| Token tipografi | Nilai `fontSize` ditulis langsung di setiap widget | Buat `TextStyle` terpusat atau extension untuk skala teks |
| Tombol notifikasi | Ada di header HomeScreen, belum fungsional | Sambungkan ke layar notifikasi (Wave berikutnya) |
| Tombol Help | `ResikaHelpButton` terpasang di setiap layar form tapi callbacknya kosong | Sambungkan ke halaman FAQ atau bottom sheet bantuan |
| `green_tips_screen.dart` | File ada sebagai placeholder | Kembangkan dengan fetch data dari Firestore collection `green_tips` |

---

## 11. Aturan Konsistensi

Beberapa aturan yang perlu dipegang saat menambahkan layar atau komponen baru:

1. Warna aksi utama selalu gradien biru ke hijau. Tidak ada tombol aksi utama dengan warna solid tunggal atau warna lain.

2. Setiap tombol aksi utama menggunakan `GradientContinueButton`, bukan tombol Flutter bawaan (`ElevatedButton`, `FilledButton`). Ini menjamin konsistensi tampilan di seluruh alur.

3. Setiap operasi async yang memakan waktu wajib menampilkan loading state yang jelas dan menonaktifkan tombol selama proses berlangsung.

4. Layar form baru mengikuti pola padding horizontal 24px, `ResikaPageHeader` di atas, dan `Spacer` sebelum tombol. Jangan membuat layout custom jika pola standar ini sudah cukup.

5. Teks error yang muncul dari Firebase harus diterjemahkan ke bahasa yang bisa dipahami pengguna awam, bukan ditampilkan mentah-mentah dari SDK. Contoh implementasinya bisa dilihat di `LoginScreen._onLogin()`.

---

*Dokumen ini mencatat kondisi desain sistem Resika App per Wave 1. Setiap komponen baru yang ditambahkan ke `lib/widgets/` sebaiknya didokumentasikan di bagian 6 sebelum atau sesaat setelah implementasi selesai.*
