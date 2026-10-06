import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/utils/app_enums.dart';
import '../../../core/utils/timestamp_utils.dart';

// Merepresentasikan laporan daur ulang mandiri yang dikirim pengguna.
// Disimpan di top-level collection recycling_reports.
class RecyclingReportModel {
  final String id;
  final String userId;
  final String userName;
  final WasteCategory itemCategory;
  final String photoUrl;
  final String description;
  final RecyclingVerificationStatus verificationStatus;
  final String? verifiedBy;
  final int coinAwarded;
  final DateTime submittedAt;
  final DateTime? verifiedAt;

  const RecyclingReportModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.itemCategory,
    required this.photoUrl,
    required this.description,
    required this.verificationStatus,
    this.verifiedBy,
    required this.coinAwarded,
    required this.submittedAt,
    this.verifiedAt,
  });

  factory RecyclingReportModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return RecyclingReportModel(
      id: doc.id,
      userId: data['user_id'] as String? ?? '',
      userName: data['user_name'] as String? ?? '',
      itemCategory: WasteCategory.fromString(data['item_category'] as String? ?? ''),
      photoUrl: data['photo_url'] as String? ?? '',
      description: data['description'] as String? ?? '',
      verificationStatus: RecyclingVerificationStatus.fromString(
        data['verification_status'] as String? ?? '',
      ),
      verifiedBy: data['verified_by'] as String?,
      coinAwarded: (data['coin_awarded'] as num?)?.toInt() ?? 0,
      submittedAt: TimestampUtils.toDateTimeOrNow(data['submitted_at']),
      verifiedAt: TimestampUtils.toDateTime(data['verified_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'user_name': userName,
      'item_category': itemCategory.value,
      'photo_url': photoUrl,
      'description': description,
      'verification_status': verificationStatus.value,
      'verified_by': verifiedBy,
      'coin_awarded': coinAwarded,
      'submitted_at': TimestampUtils.fromDateTime(submittedAt),
      'verified_at': verifiedAt != null
          ? TimestampUtils.fromDateTime(verifiedAt!)
          : null,
    };
  }

  RecyclingReportModel copyWith({
    String? id,
    String? userId,
    String? userName,
    WasteCategory? itemCategory,
    String? photoUrl,
    String? description,
    RecyclingVerificationStatus? verificationStatus,
    String? verifiedBy,
    int? coinAwarded,
    DateTime? submittedAt,
    DateTime? verifiedAt,
  }) {
    return RecyclingReportModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      itemCategory: itemCategory ?? this.itemCategory,
      photoUrl: photoUrl ?? this.photoUrl,
      description: description ?? this.description,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      verifiedBy: verifiedBy ?? this.verifiedBy,
      coinAwarded: coinAwarded ?? this.coinAwarded,
      submittedAt: submittedAt ?? this.submittedAt,
      verifiedAt: verifiedAt ?? this.verifiedAt,
    );
  }
}
