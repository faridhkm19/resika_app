# Database Schema
## Resika App — Wave 1 MVP

---

## 1. Ringkasan

Dokumen ini menjabarkan struktur database Resika App secara lengkap, mulai dari daftar collection, field tiap dokumen, tipe data, relasi antar collection, hingga contoh query yang dipakai di kode aktual. Resika App menggunakan **Cloud Firestore** (NoSQL document database dari Firebase) sebagai database utama, bukan database relasional seperti MySQL.

Firestore punya karakteristik yang berbeda dari SQL. Tidak ada tabel, tidak ada JOIN, dan tidak ada constraint relasional seperti `FOREIGN KEY`. Sebagai gantinya, data diorganisasi ke dalam **collection** (kumpulan dokumen) dan **subcollection** (collection yang bersarang di dalam sebuah dokumen). Beberapa keputusan desain yang terasa tidak biasa jika dibandingkan SQL sebenarnya adalah praktik umum di Firestore, dan penjelasannya ada di bagian berikut.

Total ada **8 collection** dan **2 subcollection** yang digunakan di Wave 1.

---

## 2. Prinsip Desain Data yang Dipakai

Sebelum masuk ke detail setiap collection, ada tiga prinsip desain yang perlu dipahami karena ketiganya berpengaruh langsung pada struktur data yang dipilih:

**1. Denormalisasi terkontrol**
Beberapa field sengaja disalin dan disimpan ulang di dokumen lain. Misalnya, `full_name` dan `phone_number` pengguna disimpan juga di dalam dokumen `pickup_requests`, padahal data yang sama sudah ada di collection `users`. Ini dilakukan untuk menghindari pembacaan dokumen tambahan setiap kali daftar pickup ditampilkan. Di SQL ini dihindari, tapi di Firestore ini adalah praktik standar karena Firestore ditagih per operasi baca, bukan per query.

**2. Top-level collection untuk data yang perlu diquery lintas pengguna**
Collection seperti `pickup_requests` dan `recycling_reports` diletakkan sebagai top-level collection, bukan subcollection di bawah `users`, supaya operator bisa melakukan query terhadap seluruh data lintas pengguna dari satu tempat.

**3. Subcollection untuk data yang bertumbuh tanpa batas dan bersifat privat**
Data seperti `tracking_logs` (riwayat posisi kendaraan yang diperbarui berkali-kali) dan `help_tickets` (pengaduan pengguna) diletakkan sebagai subcollection agar dokumen induknya tidak membengkak dan data tetap terisolasi per entitas induknya.

---

## 3. Pemetaan Komponen Riil vs Simulasi

Beberapa field di database ini mendukung fitur yang disimulasikan, bukan berjalan dengan infrastruktur sungguhan. Tabel berikut menjelaskan mana yang riil dan mana yang simulasi, karena ini berpengaruh pada cara field tersebut dibaca dan ditulis di kode:

| Komponen | Status | Field yang Terlibat |
|---|---|---|
| Pembayaran e-wallet / transfer bank | Simulasi | `payment_status` (diubah ke `simulated_success` setelah jeda), `is_payment_simulated` |
| Pembayaran COD | Riil | `payment_status` tetap `pending` sampai dibayar fisik saat penjemputan |
| OTP verifikasi telepon | Simulasi | `phone_verified` (ditandai true setelah simulasi, bukan SMS sungguhan) |
| Tracking posisi kendaraan | Simulasi | `tracking_logs` (diisi script bertahap, bukan GPS armada nyata) |
| Konten voucher mitra | Simulasi | `partner_name`, `description` di collection `vouchers` (data dummy) |
| Verifikasi daur ulang | Riil | `verification_status`, `verified_by`, `coin_awarded` di `recycling_reports` |
| Saldo ResiCoin dan level | Riil | `resicoin_balance`, `eco_score`, `recycling_level` di `users` |

---

## 4. Detail Collection

### 4.1 Collection `users`

**Path:** `/users/{userId}` — `userId` mengikuti UID dari Firebase Authentication.

Ini adalah collection paling sentral. Hampir semua fitur berawal dari sini untuk mendapatkan identitas pengguna yang sedang login.

| Field | Tipe | Keterangan |
|---|---|---|
| `full_name` | string | Nama lengkap |
| `email` | string | Email, sinkron dengan Firebase Auth |
| `phone_number` | string | Nomor telepon (disimpan sebagai field biasa, bukan mekanisme login) |
| `gender` | string | Diisi dari form Complete Profile |
| `date_of_birth` | timestamp | Tanggal lahir |
| `age` | number | Dihitung otomatis dari `date_of_birth` saat profil disimpan |
| `pin_hash` | string | PIN 6 digit yang sudah di-hash, tidak pernah disimpan dalam bentuk mentah |
| `home_address` | string | Alamat rumah dalam format teks |
| `location_geopoint` | geopoint | Koordinat rumah, untuk kalkulasi jarak ke bank sampah terdekat |
| `profile_photo_url` | string | URL foto profil di Supabase Storage |
| `goals_selected` | array`<string>` | Pilihan goal dari layar Setting Goals |
| `waste_collection_target_kg` | number | Target mingguan/bulanan dari onboarding |
| `eco_score` | number | Skor akumulasi, diperbarui tiap ada aktivitas pickup atau recycling |
| `recycling_level` | number | Level saat ini, mengacu ke collection `level_config` |
| `resicoin_balance` | number | Saldo koin saat ini (di-denormalisasi di sini untuk akses cepat) |
| `recycling_breakdown` | map | Breakdown jumlah item per kategori: `{plastic: 4, paper: 2, cardboard: 1, glass: 1}` |
| `role` | string | `"resident"` — disiapkan untuk `"community"` dan `"operator"` di Wave berikutnya |
| `phone_verified` | boolean | Penanda bahwa OTP simulasi sudah dilewati saat Sign Up |
| `created_at` | timestamp | Waktu akun dibuat |
| `updated_at` | timestamp | Waktu terakhir profil diubah |

**Catatan keamanan:** field `resicoin_balance`, `eco_score`, dan `recycling_level` tidak boleh ditulis langsung dari Flutter client. Pembaruan ketiga field ini harus melalui Cloud Function yang menggunakan Admin SDK, supaya nilainya tidak bisa dimanipulasi dari APK.

**Catatan OTP:** `phone_verified` diset `true` setelah pengguna melewati layar `SignUpOtpScreen`, meskipun OTP yang diverifikasi adalah kode simulasi yang digenerate lokal dan ditampilkan di layar, bukan kode yang dikirim via SMS sungguhan.

---

### 4.2 Collection `waste_banks`

**Path:** `/waste_banks/{bankId}`

Master data bank sampah yang diisi manual oleh tim lewat Firebase Console. Pengguna hanya membaca data ini, tidak pernah menulisnya.

| Field | Tipe | Keterangan |
|---|---|---|
| `name` | string | Nama bank sampah, misalnya "TPS 3R Rawajati" |
| `address` | string | Alamat lengkap |
| `location_geopoint` | geopoint | Koordinat untuk kalkulasi jarak dan render marker di peta |
| `operating_hours` | string | Jam operasional |
| `phone_number` | string | Nomor kontak |
| `accepted_waste_types` | array`<string>` | Jenis sampah yang diterima |
| `rating` | number | Rata-rata rating (opsional Wave 1, disiapkan untuk fitur berikutnya) |
| `photo_urls` | array`<string>` | Foto lokasi bank sampah |
| `is_active` | boolean | Untuk menonaktifkan bank sampah tanpa menghapus datanya |

Query yang dipakai di `waste_bank_directory_screen.dart`:

```dart
final snapshot = await FirebaseFirestore.instance
    .collection('waste_banks')
    .where('is_active', isEqualTo: true)
    .get();
```

Setelah data masuk, jarak dihitung di sisi client menggunakan `Geolocator.distanceBetween()` dan hasilnya digunakan untuk mengurutkan list dari yang terdekat ke yang terjauh.

---

### 4.3 Collection `pickup_requests`

**Path:** `/pickup_requests/{requestId}`

Top-level collection (bukan subcollection user) supaya operator bisa melakukan query terhadap semua permintaan pickup dari seluruh pengguna. Dokumen ini dibuat oleh kode di `pickup_summary_sheet.dart` ketika pengguna menekan tombol Book.

| Field | Tipe | Keterangan |
|---|---|---|
| `user_id` | reference | Merujuk ke `/users/{userId}` |
| `user_name` | string | Didenormalisasi dari `users.full_name` untuk tampilan cepat tanpa baca ulang |
| `user_phone` | string | Didenormalisasi, untuk kontak operator |
| `waste_items` | array`<map>` | Setiap item: `{category: string, size: string}`. Mendukung multi-item dalam satu request |
| `vehicle_type` | string | `"motor_tiga_roda"` / `"mobil_pickup"` / `"truk_kontainer"` |
| `pickup_address` | string | Bisa berbeda dari alamat rumah default di profil |
| `pickup_location_geopoint` | geopoint | Koordinat lokasi penjemputan |
| `scheduled_date` | timestamp | Tanggal dan waktu penjemputan yang diinginkan (disimpan sebagai Firestore Timestamp) |
| `additional_notes` | string | Catatan tambahan dari pengguna (opsional) |
| `waste_photo_urls` | array`<string>` | URL foto sampah di Supabase Storage |
| `price_estimate` | number | Total estimasi harga berdasarkan ukuran sampah |
| `payment_method` | string | `"e_wallet"` / `"bank_transfer"` / `"cod"` |
| `payment_status` | string | `"pending"` / `"simulated_success"` — COD tetap `pending` sampai dibayar fisik |
| `is_payment_simulated` | boolean | `true` untuk e_wallet/bank_transfer (Wave 1), `false` untuk COD |
| `status` | string | `"draft"` / `"scheduled"` / `"pending_acceptance"` / `"in_process"` / `"delayed"` / `"finished"` / `"cancelled"` |
| `assigned_operator_id` | string atau null | Diisi setelah operator menerima request (null di Wave 1) |
| `created_at` | timestamp | Menggunakan `FieldValue.serverTimestamp()` |
| `updated_at` | timestamp | Menggunakan `FieldValue.serverTimestamp()` |

**Pemetaan status ke tampilan UI (tab di ActivityScreen):**

| Nilai `status` di Database | Tab di UI | Keterangan Tampilan |
|---|---|---|
| `draft`, `scheduled`, `pending_acceptance` | Jadwal | Menunggu konfirmasi operator atau jadwal pickup mendatang |
| `in_process` | Proses | Armada sedang dalam perjalanan menjemput/mengangkut sampah |
| `finished`, `delayed`, `cancelled` | Riwayat | Transaksi selesai (`finished`), tertunda (`delayed`), atau dibatalkan (`cancelled`) |

**Catatan tentang `waste_items`:** field ini menyimpan array of map sehingga satu request bisa berisi beberapa jenis sampah sekaligus dengan ukuran berbeda. Contoh isi field-nya:

```json
[
  { "category": "Paper", "size": "Small" },
  { "category": "Plastic", "size": "Medium" },
  { "category": "Glass", "size": "Large" }
]
```

**Catatan verifikasi operator (Wave 1):** karena panel login operator belum dibangun, perubahan `status` dilakukan manual lewat Firebase Console oleh tim. Operator membuka Firestore Console, memeriksa dokumen berstatus `scheduled` atau `pending_acceptance`, melihat foto lewat URL di `waste_photo_urls`, lalu mengubah field `status` menjadi `in_process` atau `cancelled`. Begitu status menjadi `in_process`, simulasi tracking berjalan otomatis di background.

---

### 4.3.1 Subcollection `pickup_requests/{requestId}/tracking_logs`

Setiap update posisi kendaraan disimpan sebagai dokumen baru, bukan overwrite satu field, supaya ada histori pergerakan yang bisa diputar ulang jika diperlukan.

| Field | Tipe | Keterangan |
|---|---|---|
| `vehicle_geopoint` | geopoint | Posisi kendaraan pada saat update |
| `timestamp` | timestamp | Waktu update posisi (`Timestamp.now()`) |
| `status` | string | `"picking_up"` (menuju lokasi user) / `"returning"` (kembali ke TPS) |

Di Wave 1, data ini diisi oleh service `TrackingSimulator` yang menggerakkan koordinat secara berkala (setiap 3 detik) dari TPS terdekat menuju `pickup_location_geopoint` dan kembali ke TPS. Ketika sampai di TPS, status request otomatis diubah menjadi `finished`. Jika pesanan dibatalkan (`cancelled`), penulisan tracking_logs dan timer simulasi seketika dihentikan total. Struktur subcollection ini sengaja dibuat identik dengan skenario GPS sungguhan, sehingga ketika armada fisik tersedia nanti, hanya sumber datanya yang berganti tanpa mengubah struktur sama sekali.

---

### 4.4 Collection `recycling_reports`

**Path:** `/recycling_reports/{reportId}`

Top-level collection supaya operator bisa query semua laporan yang perlu diverifikasi, tanpa harus masuk ke subcollection tiap user satu per satu.

Dokumen dibuat oleh `recycling_report_screen.dart` setelah pengguna memotret barang daur ulang dan mengisi formulir. Foto diunggah ke Supabase Storage terlebih dahulu di background, baru dokumen Firestore dibuat setelah URL foto tersedia.

| Field | Tipe | Keterangan |
|---|---|---|
| `user_id` | reference | Merujuk ke `/users/{userId}` |
| `user_name` | string | Didenormalisasi dari `users.full_name` untuk tampilan cepat |
| `item_category` | string | Salah satu dari: `Plastic` / `Paper` / `Cardboard` / `Glass` / `Metal` / `Electronic` / `Textile` |
| `photo_url` | string | URL publik foto barang daur ulang di Supabase Storage (bucket `resika-photo`) |
| `description` | string | Keterangan dari pengguna (opsional, bisa kosong) |
| `verification_status` | string | `"pending"` / `"approved"` / `"rejected"` — diubah manual oleh operator via Firebase Console di Wave 1 |
| `verified_by` | string atau null | ID atau nama operator yang memverifikasi |
| `coin_awarded` | number | Jumlah ResiCoin yang diberikan setelah disetujui (0 jika belum atau ditolak) |
| `submitted_at` | timestamp | Waktu laporan dikirim menggunakan `FieldValue.serverTimestamp()` |
| `verified_at` | timestamp atau null | Waktu verifikasi selesai |

**Nilai `verification_status` dan efeknya di aplikasi:**

| Nilai | Layar `RecyclingPendingScreen` | Keterangan |
|---|---|---|
| `pending` | Icon ♻️ pulsing (biru), teks "Menunggu Verifikasi Operator..." | Status awal saat laporan baru dikirim |
| `approved` | Icon ✅ pop animation (gradien), teks "Laporan Disetujui! 🎉" + banner ResiCoin | Operator menerima laporan, koin diberikan via Cloud Function |
| `rejected` | Icon ❌ statis (merah), teks "Laporan Ditolak" | Foto tidak sesuai atau barang tidak memenuhi syarat |

**Cara operator mengubah status (Wave 1 — via Firebase Console):**
1. Buka Firestore → collection `recycling_reports` → pilih dokumen
2. Edit field `verification_status` → ubah ke `approved` atau `rejected`
3. Isi juga `verified_by` (nama operator), `verified_at` (timestamp), dan `coin_awarded` (jumlah koin)
4. Klik **Update** — aplikasi pengguna berubah real-time otomatis via `StreamBuilder`

Ketika operator menyetujui laporan, Cloud Function `onRecyclingReportApproved` dipanggil untuk menambahkan koin ke `resicoin_balance` pengguna dan memperbarui `recycling_breakdown` secara atomik.

---

### 4.5 Collection `resicoin_transactions`

**Path:** `/resicoin_transactions/{transactionId}`

Top-level collection, bukan subcollection user, karena transfer P2P melibatkan dua pengguna berbeda dan perlu dicatat sebagai satu entri yang konsisten dari kedua sisi.

| Field | Tipe | Keterangan |
|---|---|---|
| `type` | string | `"earn_recycling"` / `"redeem_voucher"` / `"transfer_out"` / `"transfer_in"` |
| `user_id` | reference | User pemilik entri riwayat ini |
| `from_user_id` | reference atau null | Diisi jika `type` adalah transfer |
| `to_user_id` | reference atau null | Diisi jika `type` adalah transfer |
| `amount` | number | Jumlah koin (selalu positif, arah ditentukan oleh `type`) |
| `related_report_id` | reference atau null | Merujuk ke `recycling_reports` jika `type = earn_recycling` |
| `related_voucher_id` | reference atau null | Merujuk ke `vouchers` jika `type = redeem_voucher` |
| `status` | string | `"success"` / `"failed"` |
| `created_at` | timestamp | |

**Catatan penting tentang transfer P2P:** operasi transfer koin wajib menggunakan **Firestore Transaction** (`runTransaction`), bukan dua operasi update terpisah. Jika dilakukan terpisah, ada risiko race condition: dua transfer terjadi bersamaan dan saldo bisa menjadi tidak konsisten atau negatif. Operasi ini sebaiknya dijalankan lewat Cloud Function `transferResiCoin`, bukan langsung dari Flutter client.

---

### 4.6 Collection `vouchers`

**Path:** `/vouchers/{voucherId}`

Master data yang diisi manual oleh tim. Isi konten mitra masih dummy di Wave 1, tapi logic penukaran koin berjalan sungguhan.

| Field | Tipe | Keterangan |
|---|---|---|
| `title` | string | Judul voucher, misalnya "Redeem Coins for gold savings via Pegadaian" |
| `partner_name` | string | Nama mitra, misalnya "Pegadaian" atau "CarbonEthics" (dummy di Wave 1) |
| `category` | string | `"food"` / `"donation"` / `"e_wallet"` / `"investment"` |
| `coin_cost` | number | Jumlah ResiCoin yang dibutuhkan untuk menukar |
| `description` | string | Deskripsi voucher |
| `image_url` | string | URL gambar voucher |
| `is_active` | boolean | Untuk menonaktifkan voucher tanpa menghapus data |

---

### 4.7 Collection `level_config`

**Path:** `/level_config/{levelNumber}`

Master data konfigurasi sistem level. Dipisah menjadi collection tersendiri supaya threshold level bisa diubah langsung lewat Firebase Console tanpa perlu update kode aplikasi.

| Field | Tipe | Keterangan |
|---|---|---|
| `level_number` | number | 1, 2, 3, dst. |
| `points_required` | number | Total eco_score yang dibutuhkan untuk mencapai level ini |
| `badge_name` | string | Nama badge atau gelar untuk level ini (opsional) |

---

### 4.8 Collection `green_tips`

**Path:** `/green_tips/{tipId}`

CMS dinamis untuk artikel edukasi lingkungan. Dikelola langsung lewat Firebase Console tanpa backend CMS terpisah.

| Field | Tipe | Keterangan |
|---|---|---|
| `title` | string | Judul artikel, misalnya "How to sort waste properly" |
| `category` | string | `"organic_non_organic"` / `"recycling"`, dst. |
| `content` | string | Isi artikel (teks atau markdown sederhana) |
| `read_time_minutes` | number | Estimasi waktu baca |
| `cover_image_url` | string | URL gambar sampul |
| `is_published` | boolean | Artikel bisa disiapkan dulu sebelum ditayangkan |
| `published_at` | timestamp | Waktu artikel mulai ditayangkan |

---

### 4.9 Subcollection `users/{userId}/help_tickets`

Data bersifat privat per pengguna dan tidak perlu diquery lintas pengguna oleh aplikasi, sehingga cocok sebagai subcollection. Tim admin bisa mengaksesnya langsung lewat Firebase Console.

| Field | Tipe | Keterangan |
|---|---|---|
| `subject` | string | Judul pengaduan |
| `message` | string | Isi pengaduan |
| `status` | string | `"open"` / `"resolved"` |
| `created_at` | timestamp | |

---

## 5. Ringkasan Relasi Antar Collection

```
users (top-level)
 └─ help_tickets (subcollection, privat per user)

pickup_requests (top-level, relasi ke users via user_id)
 └─ tracking_logs (subcollection, riwayat posisi kendaraan)

recycling_reports (top-level, relasi ke users via user_id)

resicoin_transactions (top-level, relasi ke users via user_id/from_user_id/to_user_id,
                        relasi opsional ke recycling_reports dan vouchers)

waste_banks  (top-level, master data, tidak berelasi ke user)
vouchers     (top-level, master data)
level_config (top-level, master data)
green_tips   (top-level, master data / CMS)
```

---

## 6. Contoh Query dari Kode Aktual

Berikut beberapa query yang sudah benar-benar ada di dalam kodebase, bukan contoh hipotetis:

**Fetch data pengguna yang sedang login (HomeScreen):**
```dart
final doc = await FirebaseFirestore.instance
    .collection('users')
    .doc(FirebaseAuth.instance.currentUser?.uid)
    .get();
```

**Fetch bank sampah aktif (WasteBankDirectoryScreen):**
```dart
final snapshot = await FirebaseFirestore.instance
    .collection('waste_banks')
    .where('is_active', isEqualTo: true)
    .get();
```

**Validasi keunikan nomor telepon saat Sign Up (SignUpPhoneScreen):**
```dart
final snapshot = await FirebaseFirestore.instance
    .collection('users')
    .where('phone_number', isEqualTo: fullPhone)
    .limit(1)
    .get();
```

**Simpan dokumen pickup request (PickupSummarySheet):**
```dart
final docRef = await FirebaseFirestore.instance
    .collection('pickup_requests')
    .add({
      'user_id': uid,
      'user_name': fullName,
      'waste_items': wasteItems,           // List<Map<String, String>>
      'waste_photo_urls': wastePhotoUrls,  // List<String>
      'vehicle_type': vehicleType,
      'price_estimate': vehiclePrice,
      'payment_method': paymentMethod,
      'payment_status': paymentStatus,     // 'pending' atau 'simulated_success'
      'is_payment_simulated': isSimulated,
      'status': 'pending_acceptance',      // Status awal; baru berubah ke 'scheduled' setelah operator accept
      'assigned_operator_id': null,
      'scheduled_date': Timestamp.fromDate(combinedDateTime),
      'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    });
```

**Simpan laporan daur ulang (RecyclingReportScreen):**
```dart
final docRef = await FirebaseFirestore.instance
    .collection('recycling_reports')
    .add({
      'user_id'            : user.uid,
      'user_name'          : userName,
      'item_category'      : selectedKategori.id,   // e.g. 'Glass'
      'photo_url'          : photoUrl,               // URL Supabase Storage
      'description'        : descController.text.trim(),
      'verification_status': 'pending',
      'verified_by'        : null,
      'coin_awarded'       : 0,
      'submitted_at'       : FieldValue.serverTimestamp(),
      'verified_at'        : null,
    });
```

**Stream real-time status laporan (RecyclingPendingScreen):**
```dart
FirebaseFirestore.instance
    .collection('recycling_reports')
    .doc(reportId)
    .snapshots();
// Aplikasi merespons otomatis saat operator mengubah verification_status
// di Firebase Console tanpa perlu refresh manual.
```

---

## 7. Garis Besar Firestore Security Rules

Konfigurasi security rules ini penting disebutkan karena Firestore secara default terbuka penuh jika rules tidak dikonfigurasi, artinya siapa pun bisa membaca dan menulis data siapa pun.

```
users/{userId}:
  - Baca/tulis: hanya pemilik dokumen (request.auth.uid == userId)
  - Field resicoin_balance, eco_score, recycling_level: hanya bisa ditulis
    lewat Cloud Function (Admin SDK), tidak dari client Flutter

pickup_requests:
  - Buat: pengguna hanya bisa membuat dokumen dengan user_id miliknya sendiri
  - Baca: hanya bisa membaca dokumen miliknya sendiri
  - Update status: hanya lewat Cloud Function atau Firebase Console (Wave 1)

waste_banks, vouchers, level_config, green_tips:
  - Baca: semua pengguna yang terautentikasi
  - Tulis: tidak bisa dari aplikasi, hanya lewat Firebase Console

resicoin_transactions:
  - Baca: user hanya bisa membaca transaksi miliknya
  - Tulis: hanya lewat Cloud Function, tidak pernah langsung dari client
```

---

## 8. Cloud Functions yang Dibutuhkan

Beberapa operasi tidak boleh dijalankan langsung dari Flutter dan membutuhkan Cloud Function sebagai perantara:

| Fungsi | Trigger | Yang Dilakukan |
|---|---|---|
| `validatePin` | HTTP call dari Flutter | Membandingkan PIN input dengan `pin_hash` di Firestore menggunakan bcrypt di sisi server |
| `onRecyclingReportApproved` | Firestore trigger saat `verification_status` berubah ke `approved` | Menambah `resicoin_balance`, memperbarui `recycling_breakdown`, mencatat ke `resicoin_transactions` |
| `transferResiCoin` | HTTP call dari Flutter | Menjalankan Firestore Transaction untuk kurangi saldo pengirim dan tambah saldo penerima secara atomik |
| `redeemVoucher` | HTTP call dari Flutter | Memvalidasi saldo cukup, mengurangi `resicoin_balance`, mencatat penukaran di `resicoin_transactions` |
| `updateEcoScoreAndLevel` | Dipanggil oleh fungsi lain | Menghitung ulang `eco_score` dan mengecek apakah `recycling_level` perlu dinaikkan |

---

*Dokumen ini akan diperbarui seiring perubahan kebutuhan fungsional di PRD.md atau keputusan arsitektur di Architecture.md. Setiap penambahan field baru pada collection yang sudah ada sebaiknya dicatat di sini sebelum diimplementasikan ke kode.*
