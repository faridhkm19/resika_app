import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

// Definisi threshold level berbasis eco_score
// Wave 1: threshold hardcoded (tidak perlu Firestore `level_config`)
// Wave 2: ambil dari `level_config` collection agar bisa dikonfigurasi admin
class LevelConfig {
  const LevelConfig({
    required this.level,
    required this.label,
    required this.minScore,
    required this.icon,
    required this.color,
    required this.description,
  });

  final int    level;
  final String label;
  final int    minScore;
  final IconData icon;
  final Color  color;
  final String description;
}

// Daftar level yang tersedia — urut dari terendah ke tertinggi
const List<LevelConfig> kLevels = [
  LevelConfig(
    level      : 1,
    label      : 'Pemula Hijau',
    minScore   : 0,
    icon       : Icons.eco_outlined,
    color      : Color(0xFF66B054),
    description: 'Kamu baru mulai perjalanan lingkungan!',
  ),
  LevelConfig(
    level      : 2,
    label      : 'Pejuang Sampah',
    minScore   : 50,
    icon       : Icons.recycling,
    color      : Color(0xFF5DA1D2),
    description: 'Aktif mendaur ulang — terus tingkatkan!',
  ),
  LevelConfig(
    level      : 3,
    label      : 'Agen Lingkungan',
    minScore   : 150,
    icon       : Icons.park_outlined,
    color      : Color(0xFF4CAF50),
    description: 'Kontribusimu mulai terasa berdampak besar.',
  ),
  LevelConfig(
    level      : 4,
    label      : 'Duta ResiCoin',
    minScore   : 350,
    icon       : Icons.workspace_premium_outlined,
    color      : Color(0xFFFF9800),
    description: 'Kamu adalah inspirasi bagi orang sekitarmu!',
  ),
  LevelConfig(
    level      : 5,
    label      : 'Pahlawan Bumi',
    minScore   : 700,
    icon       : Icons.military_tech_outlined,
    color      : Color(0xFFE91E63),
    description: 'Level tertinggi — terima kasih untuk bumi kita!',
  ),
];

// Service untuk kalkulasi dan pembaruan level pengguna
class LevelService {
  // Hitung level berdasarkan eco_score saat ini
  static LevelConfig getLevelForScore(int ecoScore) {
    LevelConfig result = kLevels.first;
    for (final lvl in kLevels) {
      if (ecoScore >= lvl.minScore) {
        result = lvl;
      }
    }
    return result;
  }

  // Hitung progress menuju level berikutnya (0.0 – 1.0)
  static double getProgressToNextLevel(int ecoScore) {
    LevelConfig current = kLevels.first;
    for (final lvl in kLevels) {
      if (ecoScore >= lvl.minScore) {
        current = lvl;
      }
    }

    final currentIdx = kLevels.indexOf(current);
    if (currentIdx >= kLevels.length - 1) return 1.0; // level max

    final next      = kLevels[currentIdx + 1];
    final range     = next.minScore - current.minScore;
    final progress  = ecoScore - current.minScore;
    return (progress / range).clamp(0.0, 1.0);
  }

  // Skor yang dibutuhkan untuk naik ke level berikutnya
  static int scoreNeededForNextLevel(int ecoScore) {
    LevelConfig current = kLevels.first;
    for (final lvl in kLevels) {
      if (ecoScore >= lvl.minScore) {
        current = lvl;
      }
    }
    final currentIdx = kLevels.indexOf(current);
    if (currentIdx >= kLevels.length - 1) return 0;
    return kLevels[currentIdx + 1].minScore - ecoScore;
  }

  // Perbarui recycling_level di Firestore jika berubah
  // Dipanggil saat eco_score pengguna berubah (pasca pickup/recycling approved)
  static Future<void> syncLevelIfChanged({
    required int ecoScore,
    required int currentStoredLevel,
  }) async {
    final newLevel = getLevelForScore(ecoScore).level;
    if (newLevel == currentStoredLevel) return;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'recycling_level': newLevel,
        'updated_at'     : FieldValue.serverTimestamp(),
      });
      debugPrint('LevelService: level diperbarui $currentStoredLevel -> $newLevel');
    } catch (e) {
      debugPrint('LevelService: gagal update level -- $e');
    }
  }
}
