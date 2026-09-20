# Rencana Wave 2 — Resika App

Dokumen ini adalah rujukan resmi untuk seluruh pembangunan Wave 2, menyesuaikan kondisi aktual project (Wave 1 sudah 100% selesai termasuk Kelompok C & D) dan perubahan prioritas strategis: fitur Operator dimajukan dari rencana awal (semula Wave 3) ke Wave 2.

**Catatan penting:** Project ini tidak direncanakan rilis publik ke Play Store/App Store, sehingga seluruh tahap deployment publik (closed testing, submit ke Play Console) dihapus dari rencana.

---

## Konfirmasi Kondisi Awal Wave 2

- ✅ Wave 1 selesai 100%, termasuk Kelompok A (Fondasi), B (Transaksional Inti), C (Recycling, ResiCoin, PIN), D (Green Tips, Profile)
- ✅ Operator didaftarkan **manual lewat Firebase Console/Firebase Auth Admin** — tidak ada alur Sign Up publik untuk operator
- 🆕 Field `role` di collection `users` sekarang resmi mendukung `"operator"`, dengan field tambahan `operator_status`

---

## Kelompok E — Fondasi Operator (Prioritas Tertinggi)

Kelompok ini paling prioritas karena akan menggantikan seluruh mekanisme verifikasi manual lewat Firebase Console yang selama ini dipakai di Wave 1.

### E1. Login & Routing Berdasarkan Role
- Reuse `LoginScreen` yang sudah ada dari Wave 1
- Setelah `signInWithEmailAndPassword` berhasil, cek field `role` di dokumen Firestore user tersebut
- Kalau `role == "operator"` → arahkan ke `OperatorNavigationScreen` (baru)
- Kalau `role == "resident"` → arahkan ke `MainNavigationScreen` (seperti biasa, tidak berubah)

### E2. Operator Navigation & Dashboard
- Bottom Navigation terpisah khusus operator, berbeda dari 3 tab resident
- Tab yang disarankan: **Dashboard** (ringkasan), **Pickup Requests**, **Recycling Verification**, **Profile**
- Dashboard menampilkan ringkasan: jumlah `pickup_requests` berstatus `scheduled` hari ini, jumlah `recycling_reports` berstatus `pending`

### E3. Halaman Kelola Pickup Requests (Operator)
- List seluruh `pickup_requests` dengan filter status (mengadaptasi pola 4 tab Activity di sisi resident)
- Tampilkan detail lengkap per request: foto sampah, jenis+size, alamat, jadwal, kendaraan, harga
- Tombol **Approve** (ubah `status` ke `in_process`) dan **Reject** (ubah `status`, atau kembalikan ke `draft` dengan catatan alasan)
- Field `assigned_operator_id` diisi otomatis dengan UID operator yang approve

### E4. Halaman Verifikasi Recycling Reports (Operator)
- List seluruh `recycling_reports` berstatus `pending`
- Tampilkan foto barang daur ulang, kategori, deskripsi user
- Tombol **Approve/Reject** — approve akan memicu Cloud Function `onRecyclingReportApproved` yang sudah dirancang di blueprint (update saldo ResiCoin, eco_score, level)
- Field `verified_by` diisi otomatis dengan UID operator

### E5. Notifikasi ke Operator
- FCM baru: saat `pickup_requests` baru dibuat (status `scheduled`), kirim notifikasi ke seluruh user berrole `operator`
- Saat `recycling_reports` baru masuk, notifikasi serupa

---

## Kelompok G — Penyempurnaan Fitur Wave 1

Dikerjakan setelah Kelompok E selesai dan diuji.

### G1. Counting/Rekapitulasi (Fitur 5.7 Wave 1 yang Tertunda)
- Dashboard statistik personal di sisi resident: grafik tren bulanan, breakdown kategori
- Query aggregasi dari `pickup_requests` dan `recycling_reports`

### G2. Dynamic Pricing Penuh
- Ganti flat rate `vehiclePricing` dengan formula: jenis sampah + volume + **jarak** (hitung dari lokasi user ke titik operator/bank sampah) + tipe kendaraan
- Pindahkan kalkulasi ke Cloud Function, supaya harga tidak bisa dimanipulasi dari client

### G3. Tracking Real-Time Sungguhan (Evaluasi Kondisional)
- Karena sekarang operator punya akun & aplikasi sendiri, opsi ini jadi lebih realistis: operator share lokasi real-time via HP mereka saat status `in_process`
- Kalau operator belum benar-benar di lapangan, simulasi geopoint tetap dipertahankan untuk saat ini

### G4. Notifikasi Lanjutan ke Resident
- Notifikasi saat operator approve/reject pickup atau recycling report
- Notifikasi pengingat jadwal pickup mendekat

### G5. Katalog Voucher (Prioritas Rendah)
- Tetap dummy content, evaluasi hanya kalau ada waktu tersisa

---

## Urutan Eksekusi yang Disarankan

```
1. E1 — Login & Routing Berdasarkan Role
2. E2 — Operator Navigation & Dashboard
3. E3 — Kelola Pickup Requests (Approve/Reject)   ← DAMPAK PALING BESAR
4. E4 — Verifikasi Recycling Reports (Approve/Reject)
5. E5 — Notifikasi ke Operator
   --- Checkpoint: sisi Operator sudah fungsional penuh, testing end-to-end ---
6. G4 — Notifikasi Lanjutan ke Resident (nilai tambah cepat, effort kecil)
7. G1 — Counting/Rekapitulasi
8. G2 — Dynamic Pricing Penuh
9. G3 — Tracking Real-Time (evaluasi kondisional)
10. G5 — Voucher (opsional)
```

## Dihapus dari Rencana (Tidak Rilis Publik)
- ~~Tahap 9: Persiapan Deployment (Play Console, closed testing 14 hari)~~
- ~~Tahap 10: Rilis Publik~~

---

*Dokumen ini menggantikan bagian "Wave 2" pada algoritma awal yang disusun sebelum keputusan memajukan fitur Operator. Update status implementasi di sini setiap kelompok/langkah selesai dikerjakan.*
