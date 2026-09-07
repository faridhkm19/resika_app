# Analisis Resika App — Struktur Data & Next Task

## 1. Gambaran Arsitektur

Resika App dibangun dengan Flutter (screen-based layering) dan backend BaaS:
- **Firebase** → Auth, Firestore, FCM
- **Supabase** → Storage foto (pengganti Firebase Storage)
- **Cloud Functions** → Logika bisnis kritis (ResiCoin, PIN, eco score)

---

## 2. Peta Struktur Data (Firestore)

### 8 Collection + 2 Subcollection

```
users/{userId}
 └─ help_tickets/{ticketId}        ← subcollection, privat per user

pickup_requests/{requestId}
 └─ tracking_logs/{logId}          ← subcollection, histori posisi kendaraan

recycling_reports/{reportId}       ← top-level, query lintas user oleh operator
resicoin_transactions/{txId}       ← top-level, hanya tulis via Cloud Function
waste_banks/{bankId}               ← master data, read-only dari client
vouchers/{voucherId}               ← master data, read-only dari client
level_config/{levelNumber}         ← master data, read-only dari client
green_tips/{tipId}                 ← master data / CMS, read-only dari client
```

---

## 3. Detail Field Per Collection

### `users` — Paling Sentral

| Field | Tipe | Status |
|---|---|---|
| `full_name` | string | ✅ Aktif dipakai |
| `email` | string | ✅ Aktif dipakai |
| `phone_number` | string | ✅ Aktif dipakai |
| `gender` | string | ✅ Aktif dipakai |
| `date_of_birth` | timestamp | ✅ Aktif dipakai |
| `age` | number | ✅ Dihitung saat save profil |
| `pin_hash` | string | ⏳ Field ada di schema, screen PIN belum dibangun |
| `home_address` | string | ✅ Aktif dipakai |
| `location_geopoint` | geopoint | ✅ Aktif dipakai |
| `profile_photo_url` | string | ⏳ Field ada, fitur upload foto profil belum ada di UI |
| `goals_selected` | array<string> | ✅ Aktif dipakai |
| `waste_collection_target_kg` | number | ✅ Aktif dipakai |
| `eco_score` | number | ⏳ Tersimpan, tapi belum pernah diupdate (hanya via Cloud Function) |
| `recycling_level` | number | ⏳ Tersimpan, tapi belum pernah diupdate |
| `resicoin_balance` | number | ⏳ Tersimpan, tapi belum ada earning/spending |
| `recycling_breakdown` | map | ⏳ Tersimpan, tapi belum diisi (butuh Cloud Function) |
| `role` | string | ✅ Aktif dipakai (`"resident"`) |
| `phone_verified` | boolean | ✅ Diset `true` setelah simulasi OTP |
| `created_at` | timestamp | ✅ Aktif dipakai |
| `updated_at` | timestamp | ✅ Aktif dipakai |

> **Catatan keamanan:** `resicoin_balance`, `eco_score`, `recycling_level` — wajib tulis via Cloud Function, tidak boleh dari Flutter client.

---

### `pickup_requests` — Paling Kompleks

| Field | Tipe | Status |
|---|---|---|
| `user_id` | reference | ✅ |
| `user_name`, `user_phone` | string | ✅ denormalisasi |
| `waste_items` | array<map> | ✅ `[{category, size}]` |
| `vehicle_type` | string | ✅ |
| `pickup_address` | string | ✅ |
| `pickup_location_geopoint` | geopoint | ✅ |
| `scheduled_date` | timestamp | ✅ |
| `additional_notes` | string | ✅ |
| `waste_photo_urls` | array<string> | ✅ URL Supabase |
| `price_estimate` | number | ✅ |
| `payment_method` | string | ✅ `e_wallet/bank_transfer/cod` |
| `payment_status` | string | ✅ `pending/simulated_success` |
| `is_payment_simulated` | boolean | ✅ |
| `status` | string | ✅ State machine lengkap |
| `assigned_operator_id` | string/null | ✅ (null di Wave 1) |

**State Machine `status`:**
```
draft → pending_acceptance → scheduled → in_process → finished
                                                    ↘ delayed
                     cancelled (dari status manapun)
```

---

### `tracking_logs` — Subcollection Pickup

| Field | Tipe | Status |
|---|---|---|
| `vehicle_geopoint` | geopoint | ✅ Diisi TrackingSimulator |
| `timestamp` | timestamp | ✅ |
| `status` | string | ✅ `picking_up / returning` |

---

### `recycling_reports` — Belum Diimplementasi di UI

| Field | Tipe | Status |
|---|---|---|
| `user_id` | reference | ⏳ Belum ada screen |
| `item_category` | string | ⏳ Plastic/Paper/Cardboard/Glass |
| `photo_url` | string | ⏳ |
| `verification_status` | string | ⏳ `pending/approved/rejected` |
| `coin_awarded` | number | ⏳ |

---

### `resicoin_transactions` — Belum Diimplementasi

| Field | Tipe | Status |
|---|---|---|
| `type` | string | ⏳ `earn_recycling/redeem_voucher/transfer_out/transfer_in` |
| `user_id` | reference | ⏳ |
| `amount` | number | ⏳ |
| `status` | string | ⏳ `success/failed` |

---

### Master Data (Belum Ada UI)

| Collection | Status |
|---|---|
| `vouchers` | ⏳ Data ada di Console, UI penukaran belum dibangun |
| `level_config` | ⏳ Data ada di Console, sistem level belum aktif |
| `green_tips` | ⏳ Placeholder screen, data & UI belum dibangun |

---

## 4. Layer Kode yang Ada

```
lib/
├── main.dart              ← Entry point + auth routing (StreamBuilder)
├── firebase_options.dart  ← Auto-generated
├── screens/               ← 28 file layar
│   ├── [Auth] onboarding, sign_up_*, login*, verify*, role_selection
│   ├── [Profil] complete_biodata, setting_goals, profile (placeholder)
│   ├── [Home] home_screen, main_navigation_screen
│   ├── [Pickup] pickup_waste, pickup_location, pickup_address_map,
│   │           pickup_booking_success, live_tracking_screen
│   ├── [Direktori] waste_bank_directory, waste_bank_full_map
│   ├── [Activity] activity_screen
│   └── [Placeholder] recycling, resi_coin, green_tips
├── services/
│   └── tracking_simulator.dart ← Background GPS simulator
└── widgets/               ← 7 komponen reusable
    ├── gradient_continue_button.dart
    ├── resika_text_field.dart
    ├── resika_page_header.dart
    ├── resika_back_button.dart
    ├── resika_help_button.dart
    ├── resika_selectable_option.dart
    └── pickup_summary_sheet.dart ← 3 sheet (summary, vehicle, payment)
```

---

## 5. Analisis TODO — Status Tahap Saat Ini

| Tahap | Status |
|---|---|
| 1 — Setup Environment | ✅ SELESAI |
| 2 — Setup Firebase & Supabase | ✅ SELESAI |
| 3 — Firestore Security Rules | 🟡 SEBAGIAN (hanya `users`) |
| 4 — Fondasi Auth & Profil | ✅ SELESAI |
| 5 — Pickup & Direktori | ✅ SELESAI |
| **6 — ResiCoin & Daur Ulang** | **🔴 BELUM DIMULAI** |
| 7 — Konten & Profil | 🔴 BELUM DIMULAI (cleanup 3/4 ✅) |
| 8-10 — Testing & Deploy | 🔴 BELUM DIMULAI |

---

## 6. Task Berikutnya yang Siap Dikerjakan (TAHAP 6)

Berdasarkan urutan TODO.md, **TAHAP 6 — Kelompok C: Insentif dan Verifikasi** adalah kelompok berikutnya.

### 6.1 Prioritas Pertama: PIN Screen

> **Kenapa PIN dulu?** PIN adalah pre-requisite untuk ResiCoin transfer. Tanpa PIN, transaksi koin tidak aman.

- [ ] Buat `sign_up_pin_screen.dart` — layar input 6-digit PIN saat Sign Up
- [ ] Sambungkan ke alur Sign Up (setelah `sign_up_password_screen.dart`)
- [ ] Hash PIN sebelum disimpan ke Firestore (`pin_hash` field sudah siap di schema)
- [ ] Cloud Function `validatePin` — verifikasi PIN di server-side

### 6.2 Prioritas Kedua: UI Scan/Recycling

- [ ] Buat UI Scan: pilih kategori barang daur ulang (Plastic/Paper/Cardboard/Glass)
- [ ] Upload foto recycling ke Supabase Storage
- [ ] Simpan ke collection `recycling_reports` dengan status `pending`
- [ ] Tampilkan status laporan ke user (pending/approved/rejected)

### 6.3 Prioritas Ketiga: Cloud Functions

- [ ] `onRecyclingReportApproved` — trigger saat operator approve laporan di Console
- [ ] `validatePin` — HTTP call dari Flutter untuk verifikasi PIN
- [ ] `transferResiCoin` — Firestore Transaction atomik
- [ ] `redeemVoucher` — validasi saldo & kurangi

### 6.4 Prioritas Keempat: UI ResiCoin

- [ ] Layar saldo, breakdown per kategori, riwayat transaksi
- [ ] UI penukaran voucher
- [ ] UI transfer ke pengguna lain

### 6.5 Task Kecil yang Bisa Dikerjakan Paralel (TAHAP 7)

- [ ] Hapus folder `iconpendukung/` (1 task cleanup tersisa dari Tahap 7)

---

## 7. Rekomendasi Urutan Pengerjaan

```
1. sign_up_pin_screen.dart  → integrasi ke alur Sign Up
2. recycling_screen.dart    → UI lengkap (kategori + upload foto)
3. Setup Cloud Functions    → onRecyclingReportApproved (paling krusial)
4. resi_coin_screen.dart    → saldo & riwayat transaksi
5. UI voucher & transfer    → butuh Cloud Function selesai dulu
6. profile_screen.dart      → fitur profil lengkap (Tahap 7 paralel)
7. green_tips_screen.dart   → artikel edukasi (Tahap 7 paralel)
```
