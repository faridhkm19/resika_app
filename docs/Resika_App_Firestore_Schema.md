# Blueprint Struktur Database Firestore — Resika App

Dokumen ini adalah rujukan struktur data untuk seluruh siklus pembangunan MVP Wave 1 Resika App. Setiap collection disusun berdasarkan kelompok fitur yang telah disepakati, lengkap dengan field, tipe data, dan relasi antar collection.

---

## Prinsip Desain Struktur Data

Sebelum masuk ke detail collection, ada beberapa prinsip yang dipegang dalam penyusunan skema ini, karena Firestore adalah database NoSQL yang punya karakteristik berbeda dari database relasional:

1. **Denormalisasi terkontrol** — beberapa data akan sengaja diduplikasi (misalnya nama user disimpan ulang di dokumen transaksi) untuk menghindari multiple read yang mahal saat menampilkan daftar. Ini praktik umum di Firestore, berbeda dengan SQL yang menghindari duplikasi.
2. **Subcollection untuk data yang bertumbuh tanpa batas** — misalnya riwayat transaksi coin, dipisah dari dokumen utama user supaya dokumen induk tidak membengkak.
3. **Top-level collection untuk data yang perlu di-query lintas user** — misalnya seluruh transaksi pickup perlu bisa difilter oleh operator lintas semua user, sehingga tidak diletakkan sebagai subcollection user.

> **Catatan revisi (penting):** sejak Februari 2026, Firebase mewajibkan upgrade ke Blaze Plan (pay-as-you-go) untuk mengaktifkan Cloud Storage, meskipun pemakaian tetap gratis selama dalam kuota — ini mensyaratkan kartu kredit terdaftar. Karena tim memilih pendekatan zero-budget tanpa kartu kredit sama sekali, **penyimpanan file (foto) dipindahkan dari Firebase Storage ke Supabase Storage**. Seluruh field bertipe URL foto (`photo_url`, `profile_photo_url`, `waste_photo_urls`, dst) di seluruh dokumen ini **tidak berubah strukturnya** — hanya sumber penyimpanan file-nya yang berbeda, dari Firebase Storage menjadi Supabase Storage. Firestore, Authentication, dan Cloud Messaging tetap sepenuhnya memakai Firebase seperti rencana awal.

---

## Pemetaan Komponen Riil vs Simulasi (Tahap MVP Wave 1)

Sebelum masuk ke detail collection, penting dipahami bahwa tidak semua fitur di MVP Wave 1 berjalan dengan infrastruktur sungguhan. Beberapa bagian sengaja disimulasikan karena bergantung pada pihak ketiga berbayar atau infrastruktur fisik yang belum tersedia di tahap pelatihan ini. Pemetaan ini penting supaya seluruh tim punya pemahaman yang sama soal mana yang "benar-benar jalan" dan mana yang "berpura-pura jalan demi mendemonstrasikan alur".

| Komponen | Status | Alasan |
|---|---|---|
| Pembayaran (e-wallet, transfer bank) | **Simulasi** | Payment gateway sungguhan butuh biaya transaksi dan proses verifikasi bisnis/KYC yang di luar scope tim pelatihan |
| Pembayaran COD | **Riil** | Tidak butuh integrasi apapun, uang fisik berpindah tangan langsung saat penjemputan |
| Tracking posisi kendaraan | **Simulasi pergerakan geopoint** | Belum ada armada fisik dengan GPS sungguhan terpasang |
| Isi/mitra voucher (Pegadaian, CarbonEthics, dll) | **Simulasi (dummy content)** | Belum ada kerja sama bisnis riil dengan mitra pihak ketiga |
| Logic penukaran voucher (pengurangan saldo, pencatatan) | **Riil** | Murni logic internal Firestore, tidak bergantung pihak ketiga |
| Notifikasi (request pickup, acc operator) | **Riil** | Firebase Cloud Messaging gratis tanpa batas kuota signifikan, tidak butuh simulasi |
| Verifikasi manual daur ulang oleh operator | **Riil** | Cukup panel admin internal, operator sungguhan menekan approve/reject |
| Saldo ResiCoin, eco score, level system | **Riil** | Murni hasil kalkulasi Cloud Function, tidak ada ketergantungan eksternal |
| State machine status pickup (Draft/Schedule/Process/History) | **Riil** | Berjalan sesuai aksi user dan operator sesungguhnya |
| Scan AI klasifikasi barang | **Tidak relevan di Wave 1** | MVP menggunakan Skema B (verifikasi manual), bukan Skema A (AI) |

Prinsip yang dipegang: **hanya komponen yang bergantung pada infrastruktur fisik atau pihak ketiga berbayar/berbadan usaha yang disimulasikan.** Seluruh logic inti aplikasi — notifikasi, verifikasi, perhitungan koin, state transaksi — tetap dibangun sungguhan sejak awal, supaya tim mendapat pengalaman implementasi yang utuh, bukan sekadar tampilan kosong.

Field-field yang mendukung simulasi ini akan ditandai secara eksplisit di collection terkait pada bagian berikutnya, supaya jelas mana yang perlu "diganti dengan integrasi sungguhan" kalau nanti aplikasi ini dikembangkan lebih serius menjadi produk bisnis nyata.

---

## Kelompok A — Fondasi (Autentikasi & Profil)

### Collection: `users`

Path: `/users/{userId}` — `userId` mengikuti UID dari Firebase Authentication.

| Field | Tipe | Keterangan |
|---|---|---|
| `full_name` | string | Nama lengkap |
| `email` | string | Email, sinkron dengan Firebase Auth |
| `phone_number` | string | Nomor telepon |
| `gender` | string | Sesuai form Complete Profile |
| `date_of_birth` | timestamp | Tanggal lahir |
| `age` | number | Dihitung otomatis dari `date_of_birth` saat disimpan |
| `pin_hash` | string | PIN 6 digit yang di-hash (bcrypt/SHA-256), **jangan pernah simpan PIN mentah** |
| `home_address` | string | Alamat rumah (teks) |
| `location_geopoint` | geopoint | Koordinat rumah, untuk kalkulasi jarak & pencarian bank sampah terdekat |
| `profile_photo_url` | string | URL foto profil di Firebase Storage |
| `goals_selected` | array\<string\> | Pilihan dari layar "Let's start by setting your goals" |
| `waste_collection_target_kg` | number | Target mingguan/bulanan, hasil dari onboarding |
| `eco_score` | number | Skor akumulasi, di-update tiap ada aktivitas pickup/recycling |
| `recycling_level` | number | Level saat ini (lihat Kelompok C) |
| `resicoin_balance` | number | Saldo koin saat ini (juga didenormalisasi di sini untuk akses cepat) |
| `role` | string | `"resident"` — disiapkan untuk `"community"` / `"operator"` di pengembangan lanjutan (role selection UI sudah tampil semua, tapi hanya "Resident" yang aktif di Wave 1) |
| `phone_verified` | boolean | Penanda bahwa OTP simulasi sudah "diverifikasi" saat Sign Up |
| `created_at` | timestamp | Waktu akun dibuat |
| `updated_at` | timestamp | Waktu terakhir profil diubah |

**Catatan simulasi OTP:** verifikasi nomor telepon di Wave 1 disimulasikan — kode OTP ditampilkan langsung di UI/debug log, tidak benar-benar dikirim lewat SMS, karena Firebase Phone Authentication mewajibkan Blaze Plan (kartu kredit) untuk pengiriman SMS sungguhan. Identitas akun Firebase Authentication yang sesungguhnya tetap menggunakan **Email + Password**, sementara nomor telepon hanya disimpan sebagai field `phone_number` biasa di Firestore, bukan sebagai mekanisme login utama.

**Catatan keamanan penting:** validasi PIN sebaiknya tidak dilakukan di client (Flutter), melainkan lewat **Cloud Function** yang membandingkan hash di server. Kalau validasi dilakukan murni di client, PIN hash bisa diekstrak dan dianalisis dari APK.

---

## Kelompok B — Transaksional Inti

### Collection: `waste_banks` (Direktori Bank Sampah)

Path: `/waste_banks/{bankId}`

| Field | Tipe | Keterangan |
|---|---|---|
| `name` | string | Nama bank sampah, mis. "TPS 3R Rawajati" |
| `address` | string | Alamat lengkap |
| `location_geopoint` | geopoint | Koordinat untuk kalkulasi jarak & render peta |
| `operating_hours` | string | Jam operasional |
| `phone_number` | string | Kontak |
| `accepted_waste_types` | array\<string\> | Jenis sampah yang diterima |
| `rating` | number | Rata-rata rating (opsional Wave 1, disiapkan untuk nanti) |
| `photo_urls` | array\<string\> | Foto lokasi |
| `is_active` | boolean | Untuk menonaktifkan bank sampah tanpa hapus data |

Data collection ini **diisi manual oleh tim** (lewat Firebase Console) di awal, bukan dari input user — karena sifatnya master data, bukan data transaksional user.

### Collection: `pickup_requests` (Penjemputan Sampah)

Path: `/pickup_requests/{requestId}` — top-level collection, bukan subcollection user, supaya operator bisa query lintas seluruh permintaan.

| Field | Tipe | Keterangan |
|---|---|---|
| `user_id` | reference | Merujuk ke `/users/{userId}` |
| `user_name` | string | Didenormalisasi dari `users.full_name`, untuk tampilan cepat tanpa join |
| `user_phone` | string | Didenormalisasi, untuk kontak operator |
| `waste_items` | array\<map\> | Array berisi objek `{category: string, size: string}` untuk tiap jenis sampah yang dipilih user, memungkinkan satu pickup request berisi beberapa jenis sampah sekaligus dengan ukuran berbeda-beda. Contoh: `[{category: "Paper", size: "Small"}, {category: "Plastic", size: "Medium"}]`. Menggantikan field `waste_category` dan `estimated_volume` versi sebelumnya yang hanya mendukung satu jenis sampah per request |
| `vehicle_type` | string | `"motor"` / `"pickup_truck"` / `"container_truck"` sesuai filter di layar Activity |
| `pickup_address` | string | Bisa berbeda dari alamat rumah default |
| `pickup_location_geopoint` | geopoint | Untuk kalkulasi jarak & tracking |
| `scheduled_date` | timestamp | Tanggal & waktu penjemputan diinginkan |
| `additional_notes` | string | Catatan tambahan (opsional) |
| `waste_photo_urls` | array\<string\> | Foto sampah dari langkah "Put your waste in the frame" |
| `price_estimate` | number | Hasil perhitungan dynamic pricing |
| `payment_method` | string | `"e_wallet"` / `"bank_transfer"` / `"cod"` |
| `payment_status` | string | `"pending"` / `"simulated_success"` — untuk COD tetap `"pending"` sampai dibayar fisik saat penjemputan |
| `is_payment_simulated` | boolean | `true` untuk `e_wallet`/`bank_transfer` (Wave 1), `false` untuk `cod`. Penanda penting supaya tim tidak lupa ini belum integrasi sungguhan saat migrasi ke payment gateway riil nanti |
| `status` | string | State machine: `"draft"` → `"pending_acceptance"` → `"scheduled"` → `"in_process"` → `"finished"` / `"delayed"` |
| `assigned_operator_id` | string \| null | Diisi setelah operator menerima (disiapkan untuk fase login operator) |
| `created_at` | timestamp | |
| `updated_at` | timestamp | |

**Catatan mekanisme verifikasi operator (Wave 1):** karena Login Operator ditunda ke pengembangan lanjutan, verifikasi dan perubahan `status` pada `pickup_requests` dilakukan **manual lewat Firebase Console** oleh tim (bukan lewat UI aplikasi/panel admin terpisah). Tim membuka Firestore Console, memeriksa dokumen berstatus `scheduled`, melihat foto lewat URL di `waste_photo_urls`, lalu mengubah field `status` secara manual. Pendekatan ini dipilih untuk menghindari pembangunan UI operator yang berpotensi perlu dibongkar ulang saat fitur Login Operator sungguhan dibangun di Wave 3.

**Catatan simulasi pembayaran:** untuk `payment_method` selain COD, begitu user menekan "konfirmasi pembayaran" di UI, aplikasi cukup mengubah `payment_status` menjadi `"simulated_success"` setelah jeda beberapa detik (memberi kesan sedang memproses), tanpa benar-benar menghubungi API bank/e-wallet manapun. Tidak ada uang riil yang berpindah tangan lewat metode ini selama masih tahap simulasi.

**Tentang state machine status** — berdasarkan tampilan Activity (tab History/Process/Schedule/Draft dan status Finished/Delayed), berikut pemetaan status ke tab UI:

| Status di Database | Muncul di Tab |
|---|---|
| `draft` | Draft |
| `pending_acceptance` | History (menunggu operator) |
| `scheduled` | Schedule |
| `in_process` | Process |
| `finished`, `delayed` | History |

### Subcollection: `pickup_requests/{requestId}/tracking_logs`

Untuk fitur tracking real-time (5.2e). Setiap update posisi kendaraan disimpan sebagai dokumen baru di sini, bukan overwrite satu field, supaya ada histori pergerakan yang bisa diputar ulang kalau dibutuhkan untuk evaluasi nanti.

| Field | Tipe | Keterangan |
|---|---|---|
| `vehicle_geopoint` | geopoint | Posisi kendaraan saat ini |
| `timestamp` | timestamp | Waktu update posisi (`Timestamp.now()`) |
| `status` | string | `"picking_up"` (menjemput sampah) / `"returning"` (kembali ke TPS) |

**Catatan simulasi tracking:** karena belum ada armada fisik dengan GPS sungguhan, pergerakan `vehicle_geopoint` di tahap Wave 1 dihasilkan lewat service `TrackingSimulator` yang menggerakkan koordinat secara bertahap bolak-balik dari TPS terdekat ke lokasi penjemputan dan kembali ke TPS. Status pesanan otomatis diperbarui ke `finished` saat kendaraan tiba kembali di TPS. Jika pesanan dibatalkan (`cancelled`), seluruh proses simulasi dihentikan seketika. Struktur data ini sengaja dibuat identik dengan skenario tracking riil (device GPS sungguhan mengirim update posisi), sehingga saat nanti armada fisik tersedia, hanya sumber datanya yang berganti — dari script simulasi menjadi device GPS asli — tanpa perlu mengubah struktur `tracking_logs` itu sendiri.

---

## Kelompok C — Insentif & Verifikasi

### Collection: `recycling_reports` (Pelaporan Daur Ulang)

Path: `/recycling_reports/{reportId}` — top-level, supaya operator bisa query semua laporan yang perlu diverifikasi.

| Field | Tipe | Keterangan |
|---|---|---|
| `user_id` | reference | Merujuk ke `/users/{userId}` |
| `user_name` | string | Didenormalisasi |
| `item_category` | string | Plastic/Paper/Cardboard/Glass, dst sesuai breakdown di layar Recycling |
| `photo_url` | string | Foto barang daur ulang |
| `description` | string | Deskripsi dari user (field "Source (Add note)" di desain) |
| `verification_status` | string | `"pending"` → `"approved"` / `"rejected"` (Skema B, verifikasi manual) |
| `verified_by` | string \| null | ID operator yang memverifikasi |
| `coin_awarded` | number | Jumlah koin yang diberikan setelah approved (0 jika belum/ditolak) |
| `submitted_at` | timestamp | |
| `verified_at` | timestamp \| null | |

### Field tambahan di `users` untuk breakdown kategori

Karena layar Recycling (Image 7) menampilkan breakdown per kategori ("Plastic 4 items, Paper 2 items..."), ini sebaiknya disimpan sebagai **map/object** di dalam dokumen user, bukan dihitung ulang tiap kali dari `recycling_reports` (query aggregate di Firestore itu mahal dan lambat untuk real-time display):

```
recycling_breakdown: {
  plastic: 4,
  paper: 2,
  cardboard: 1,
  glass: 1
}
```

Field ini di-update lewat Cloud Function tiap kali ada `recycling_reports` baru berstatus `approved`, supaya konsisten dan tidak bisa dimanipulasi langsung dari client.

### Aturan Level System

Karena level (Level 1, Level 2, dst) mempengaruhi progres visual di aplikasi, perlu tabel referensi terpisah:

### Collection: `level_config` (Master Data, bukan per-user)

Path: `/level_config/{levelNumber}`

| Field | Tipe | Keterangan |
|---|---|---|
| `level_number` | number | 1, 2, 3, dst |
| `points_required` | number | Total eco_score/poin dibutuhkan untuk naik ke level ini |
| `badge_name` | string | Opsional, nama badge/gelar |

Ini dipisah jadi master data supaya threshold level bisa diubah tim tanpa perlu update kode aplikasi — cukup edit lewat Firebase Console.

### Collection: `resicoin_transactions` (Riwayat ResiCoin)

Path: `/resicoin_transactions/{transactionId}` — top-level, bukan subcollection, supaya transfer P2P (yang melibatkan dua user berbeda) bisa dicatat sebagai satu entri yang konsisten.

| Field | Tipe | Keterangan |
|---|---|---|
| `type` | string | `"earn_recycling"` / `"redeem_voucher"` / `"transfer_out"` / `"transfer_in"` |
| `from_user_id` | reference \| null | Diisi jika `type` adalah transfer |
| `to_user_id` | reference \| null | Diisi jika `type` adalah transfer |
| `user_id` | reference | User pemilik entri riwayat ini |
| `amount` | number | Jumlah koin (selalu positif, arah ditentukan oleh `type`) |
| `related_report_id` | reference \| null | Merujuk ke `recycling_reports` jika `type = earn_recycling` |
| `related_voucher_id` | reference \| null | Merujuk ke `vouchers` jika `type = redeem_voucher` |
| `status` | string | `"success"` / `"failed"` |
| `created_at` | timestamp | |

**Poin krusial soal transfer P2P:** operasi transfer koin **wajib** menggunakan **Firestore Transaction** (`runTransaction`), bukan dua operasi update terpisah (kurangi saldo pengirim, tambah saldo penerima). Kalau dilakukan terpisah, ada risiko race condition — misalnya dua transfer terjadi bersamaan dan saldo jadi tidak konsisten (bisa minus atau data hilang). Ini salah satu bagian yang lebih baik dikerjakan lewat Cloud Function, bukan langsung dari client Flutter, supaya validasi saldo cukup dan logic transaksi terjamin atomicity-nya.

### Collection: `vouchers`

Path: `/vouchers/{voucherId}` — master data, diisi manual oleh tim.

| Field | Tipe | Keterangan |
|---|---|---|
| `title` | string | Mis. "Redeem Coins for gold savings via Pegadaian" |
| `partner_name` | string | Mis. "Pegadaian", "CarbonEthics" |
| `category` | string | `"food"` / `"donation"` / `"e_wallet"` / `"investment"`, dst sesuai filter tab di desain |
| `coin_cost` | number | Jumlah koin dibutuhkan |
| `description` | string | |
| `image_url` | string | |
| `is_active` | boolean | |

**Catatan simulasi konten voucher:** field `partner_name` dan `description` di tahap Wave 1 diisi dengan data dummy/fiktif (belum kerja sama bisnis riil dengan Pegadaian, CarbonEthics, dst yang tampak di desain). Namun **logic penukarannya tetap riil** — pengurangan `resicoin_balance`, pencatatan di `resicoin_transactions`, dan validasi saldo cukup, semuanya berjalan sungguhan lewat Cloud Function `redeemVoucher`. Yang perlu diganti nanti hanyalah isi kontennya (mitra sungguhan) dan mekanisme pengiriman hadiah riil ke user, bukan struktur datanya.

---

## Kelompok D — Konten & Pendukung

### Collection: `green_tips` (CMS Dinamis)

Path: `/green_tips/{tipId}`

| Field | Tipe | Keterangan |
|---|---|---|
| `title` | string | Mis. "How to sort waste properly" |
| `category` | string | `"organic_non_organic"` / `"recycling"`, dst |
| `content` | string | Isi artikel (bisa markdown/rich text sederhana) |
| `read_time_minutes` | number | Estimasi waktu baca |
| `cover_image_url` | string | |
| `is_published` | boolean | Supaya artikel bisa disiapkan dulu sebelum tayang |
| `published_at` | timestamp | |

Sesuai keputusan sebelumnya, collection ini dikelola langsung lewat Firebase Console tanpa perlu backend CMS terpisah.

### Subcollection: `users/{userId}/help_tickets` (Pusat Bantuan)

Kalau fitur "Pusat Bantuan" di halaman Profile dikembangkan sebagai form pengaduan, ini cocok jadi subcollection karena sifatnya privat per user dan tidak perlu di-query lintas user oleh aplikasi (hanya oleh tim admin lewat Console).

| Field | Tipe | Keterangan |
|---|---|---|
| `subject` | string | |
| `message` | string | |
| `status` | string | `"open"` / `"resolved"` |
| `created_at` | timestamp | |

---

## Ringkasan Relasi Antar Collection

```
users (top-level)
 └─ help_tickets (subcollection)

pickup_requests (top-level, relasi ke users via user_id)
 └─ tracking_logs (subcollection)

recycling_reports (top-level, relasi ke users via user_id)

resicoin_transactions (top-level, relasi ke users via user_id/from_user_id/to_user_id,
                        relasi opsional ke recycling_reports & vouchers)

waste_banks (top-level, master data, tanpa relasi ke user)
vouchers (top-level, master data)
level_config (top-level, master data)
green_tips (top-level, master data/CMS)
```

---

## Rekomendasi Firestore Security Rules (Garis Besar)

Poin ini penting disebutkan karena keamanan data seringkali terlewat oleh tim pemula — Firestore secara default **terbuka penuh** kalau security rules tidak dikonfigurasi dengan benar, artinya siapa pun bisa baca/tulis data orang lain kalau tidak dibatasi:

- `users/{userId}`: hanya pemilik dokumen (`request.auth.uid == userId`) yang boleh baca/tulis dokumennya sendiri, kecuali field yang di-update lewat Cloud Function (seperti `resicoin_balance`, `eco_score`) sebaiknya **tidak bisa ditulis langsung dari client**, hanya lewat Cloud Function dengan Admin SDK.
- `pickup_requests`: user hanya bisa membuat dokumen dengan `user_id` miliknya sendiri, dan hanya bisa baca dokumen miliknya sendiri (operator butuh akses lebih luas, ini akan disesuaikan saat fitur login operator dibangun).
- `waste_banks`, `vouchers`, `level_config`, `green_tips`: bisa dibaca semua user terautentikasi, tapi hanya bisa ditulis lewat Firebase Console (akun admin tim), bukan dari aplikasi.
- `resicoin_transactions`: hanya bisa ditulis lewat Cloud Function, tidak pernah langsung dari client, untuk mencegah user memanipulasi saldo sendiri.

---

## Langkah Selanjutnya yang Disarankan

Setelah blueprint ini disepakati tim, urutan kerja teknis berikutnya:

1. Setup project Firebase, aktifkan Firestore, buat seluruh collection di atas (bisa dimulai dengan struktur kosong/dummy data)
2. Tulis Firestore Security Rules sesuai garis besar di atas
3. Identifikasi Cloud Functions yang dibutuhkan (validasi PIN, transfer coin, update eco_score/level, verifikasi recycling report)
4. Mulai development Kelompok A (Fondasi) sesuai urutan yang telah disepakati sebelumnya
