import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

// ── Konstanta reward ──────────────────────────────────────────────────────────

/// Jumlah ResiCoin per upload berdasarkan level tanaman saat approval.
/// Level 1 → 10 | Level 2 → 20 | Level 3 → 30 | Level 4 → 40 | Level 5 → 50
int _coinsForPlantLevel(int level) => level * 10;

/// Menghitung level tanaman berdasarkan total item yang telah didaur ulang.
/// Logika identik dengan _getLevel() di recycling_screen.dart.
/// Level 1 = 0–5 item | Level 2 = 6–10 | Level 3 = 11–15 | Level 4 = 16–20 | Level 5 = 21+
int _getPlantLevel(int total) {
  if (total >= 21) return 5;
  if (total >= 16) return 4;
  if (total >= 11) return 3;
  if (total >= 6)  return 2;
  return 1;
}

// ── RecyclingRewardService ────────────────────────────────────────────────────

/// Service untuk memproses Daur Ulang setelah operator menyetujui laporan.
///
/// Satu pemanggilan [processApproval] secara atomik (Firestore transaction):
/// 1. Membaca [recycling_reports/{reportId}] — verifikasi guard idempotency
/// 2. Membaca [users/{userId}]               — mengambil recycling_breakdown & resicoin_balance
/// 3. Menghitung level tanaman saat approval (sebelum item baru ditambah)
/// 4. Mengincrementasi [recycling_breakdown[category]] di dokumen user
/// 5. Menambah [resicoin_balance] sebesar coins yang dihitung
/// 6. Menulis [coin_awarded] ke dokumen laporan
/// 7. Membuat record baru di [resicoin_transactions]
///
/// Guard Idempotency: transaksi dibatalkan jika [coin_awarded > 0],
/// sehingga aman dipanggil berkali-kali (duplikasi reward tidak akan terjadi).
class RecyclingRewardService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Memproses reward untuk laporan daur ulang yang sudah disetujui operator.
  ///
  /// - [reportId]  : ID dokumen di collection `recycling_reports`
  /// - [userId]    : UID pemilik laporan (dari field `user_id`)
  /// - [category]  : Nilai `item_category` (mis. 'Plastic', 'Paper', 'Metal')
  ///
  /// Mengembalikan jumlah coin yang diberikan (> 0), atau 0 jika laporan
  /// sudah diproses sebelumnya maupun terjadi error.
  static Future<int> processApproval({
    required String reportId,
    required String userId,
    required String category,
  }) async {
    if (reportId.isEmpty || userId.isEmpty) return 0;

    int awarded = 0;

    try {
      await _db.runTransaction((tx) async {
        // ── 1. Baca dokumen laporan ────────────────────────────────────────
        final reportRef  = _db.collection('recycling_reports').doc(reportId);
        final reportSnap = await tx.get(reportRef);

        if (!reportSnap.exists) {
          debugPrint('RecyclingRewardService: laporan $reportId tidak ditemukan.');
          return;
        }

        final coinAwarded = (reportSnap.data()!['coin_awarded'] as num?)?.toInt() ?? 0;

        // Guard idempotency: jika coin_awarded sudah > 0, laporan sudah diproses
        if (coinAwarded > 0) {
          awarded = coinAwarded;
          debugPrint(
            'RecyclingRewardService: laporan $reportId sudah diproses '
            '($coinAwarded coins), skip.',
          );
          return;
        }

        // ── 2. Baca dokumen user ───────────────────────────────────────────
        final userRef  = _db.collection('users').doc(userId);
        final userSnap = await tx.get(userRef);

        final userData  = userSnap.data() ?? <String, dynamic>{};
        final breakdown = Map<String, dynamic>.from(
          (userData['recycling_breakdown'] as Map?) ?? <String, dynamic>{},
        );
        final balance = (userData['resicoin_balance'] as num?)?.toInt() ?? 0;

        // ── 3. Hitung level SEBELUM penambahan item → tentukan reward ──────
        final currentTotal = breakdown.values.fold<int>(
          0, (sum, v) => sum + ((v as num?)?.toInt() ?? 0),
        );
        final plantLevel = _getPlantLevel(currentTotal);
        final coins      = _coinsForPlantLevel(plantLevel);

        // ── 4. Increment kategori di breakdown ─────────────────────────────
        breakdown[category] = ((breakdown[category] as num?)?.toInt() ?? 0) + 1;

        // ── 5. Tulis pembaruan ke dokumen laporan ──────────────────────────
        tx.update(reportRef, {
          'coin_awarded': coins,
          'verified_at' : FieldValue.serverTimestamp(),
        });

        // ── 6. Tulis pembaruan ke dokumen user ─────────────────────────────
        tx.update(userRef, {
          'recycling_breakdown': breakdown,
          'resicoin_balance'   : balance + coins,
          'eco_score'          : FieldValue.increment(coins),
        });

        // ── 7. Buat record transaksi ResiCoin ──────────────────────────────
        tx.set(_db.collection('resicoin_transactions').doc(), {
          'user_id'       : userId,
          'type'          : 'earn_recycling',
          'amount'        : coins,
          'status'        : 'completed',
          'report_id'     : reportId,
          'category'      : category,
          'level_at_award': plantLevel,
          'created_at'    : FieldValue.serverTimestamp(),
        });

        awarded = coins;
        debugPrint(
          'RecyclingRewardService: ✓ reward diproses — '
          'level=$plantLevel coins=$coins category=$category report=$reportId',
        );
      });
    } catch (e) {
      debugPrint('RecyclingRewardService: error saat processApproval -- $e');
    }

    return awarded;
  }
}

