import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Jumlah koin daur ulang per level tanaman
int _coinsForPlantLevel(int level) => level * 10;

/// Hitung level tanaman dari total item
int _getPlantLevel(int total) {
  if (total >= 21) return 5;
  if (total >= 16) return 4;
  if (total >= 11) return 3;
  if (total >= 6)  return 2;
  return 1;
}

/// Layanan pemrosesan koin daur ulang
class RecyclingRewardService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Proses pemberian koin daur ulang
  static Future<int> processApproval({
    required String reportId,
    required String userId,
    required String category,
  }) async {
    if (reportId.isEmpty || userId.isEmpty) return 0;

    int awarded = 0;

    try {
      await _db.runTransaction((tx) async {
        // Baca dokumen laporan
        final reportRef  = _db.collection('recycling_reports').doc(reportId);
        final reportSnap = await tx.get(reportRef);

        if (!reportSnap.exists) {
          debugPrint('RecyclingRewardService: laporan $reportId tidak ditemukan.');
          return;
        }

        final coinAwarded = (reportSnap.data()!['coin_awarded'] as num?)?.toInt() ?? 0;

        // Cek jika koin sudah diberikan
        if (coinAwarded > 0) {
          awarded = coinAwarded;
          debugPrint(
            'RecyclingRewardService: laporan $reportId sudah diproses '
            '($coinAwarded coins), skip.',
          );
          return;
        }

        // Baca dokumen pengguna
        final userRef  = _db.collection('users').doc(userId);
        final userSnap = await tx.get(userRef);

        final userData  = userSnap.data() ?? <String, dynamic>{};
        final breakdown = Map<String, dynamic>.from(
          (userData['recycling_breakdown'] as Map?) ?? <String, dynamic>{},
        );
        final balance = (userData['resicoin_balance'] as num?)?.toInt() ?? 0;

        // Hitung perolehan koin
        final currentTotal = breakdown.values.fold<int>(
          0, (sum, v) => sum + ((v as num?)?.toInt() ?? 0),
        );
        final plantLevel = _getPlantLevel(currentTotal);
        final coins      = _coinsForPlantLevel(plantLevel);

        // Tambah jumlah kategori
        breakdown[category] = ((breakdown[category] as num?)?.toInt() ?? 0) + 1;

        // Perbarui dokumen laporan
        tx.update(reportRef, {
          'coin_awarded': coins,
          'verified_at' : FieldValue.serverTimestamp(),
        });

        // Perbarui saldo koin pengguna
        tx.update(userRef, {
          'recycling_breakdown': breakdown,
          'resicoin_balance'   : balance + coins,
          'eco_score'          : FieldValue.increment(coins),
        });

        // Catat riwayat transaksi koin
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


