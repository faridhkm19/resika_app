import 'package:cloud_firestore/cloud_firestore.dart';

// Merepresentasikan satu dokumen di collection level_config.
// Digunakan untuk menentukan threshold kenaikan level pengguna
// tanpa perlu update kode aplikasi, cukup edit di Firebase Console.
class LevelConfigModel {
  final String id;
  final int levelNumber;
  final String badgeName;

  const LevelConfigModel({
    required this.id,
    required this.levelNumber,
    required this.badgeName,
  });

  factory LevelConfigModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return LevelConfigModel(
      id: doc.id,
      levelNumber: (data['level_number'] as num?)?.toInt() ?? 0,
      badgeName: data['badge_name'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'level_number': levelNumber,
      'badge_name': badgeName,
    };
  }

  LevelConfigModel copyWith({
    String? id,
    int? levelNumber,
    String? badgeName,
  }) {
    return LevelConfigModel(
      id: id ?? this.id,
      levelNumber: levelNumber ?? this.levelNumber,
      badgeName: badgeName ?? this.badgeName,
    );
  }
}
