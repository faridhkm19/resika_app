import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/utils/app_enums.dart';
import '../../../core/utils/timestamp_utils.dart';

// Merepresentasikan riwayat transaksi saldo koin.
// Disimpan di top-level collection resicoin_transactions untuk kemudahan 
// kueri lintas pengguna (seperti transfer antar akun).
class ResicoinTransactionModel {
  final String id;
  final TransactionType type;
  final String? fromUserId;
  final String? toUserId;
  final String userId; // Pemilik riwayat entri ini
  final int amount;
  final String? relatedReportId;
  final String? relatedVoucherId;
  final TransactionStatus status;
  final DateTime createdAt;

  const ResicoinTransactionModel({
    required this.id,
    required this.type,
    this.fromUserId,
    this.toUserId,
    required this.userId,
    required this.amount,
    this.relatedReportId,
    this.relatedVoucherId,
    required this.status,
    required this.createdAt,
  });

  factory ResicoinTransactionModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return ResicoinTransactionModel(
      id: doc.id,
      type: TransactionType.fromString(data['type'] as String? ?? ''),
      fromUserId: data['from_user_id'] as String?,
      toUserId: data['to_user_id'] as String?,
      userId: data['user_id'] as String? ?? '',
      amount: (data['amount'] as num?)?.toInt() ?? 0,
      relatedReportId: data['related_report_id'] as String?,
      relatedVoucherId: data['related_voucher_id'] as String?,
      status: TransactionStatus.fromString(data['status'] as String? ?? ''),
      createdAt: TimestampUtils.toDateTimeOrNow(data['created_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'type': type.value,
      'from_user_id': fromUserId,
      'to_user_id': toUserId,
      'user_id': userId,
      'amount': amount,
      'related_report_id': relatedReportId,
      'related_voucher_id': relatedVoucherId,
      'status': status.value,
      'created_at': TimestampUtils.fromDateTime(createdAt),
    };
  }

  ResicoinTransactionModel copyWith({
    String? id,
    TransactionType? type,
    String? fromUserId,
    String? toUserId,
    String? userId,
    int? amount,
    String? relatedReportId,
    String? relatedVoucherId,
    TransactionStatus? status,
    DateTime? createdAt,
  }) {
    return ResicoinTransactionModel(
      id: id ?? this.id,
      type: type ?? this.type,
      fromUserId: fromUserId ?? this.fromUserId,
      toUserId: toUserId ?? this.toUserId,
      userId: userId ?? this.userId,
      amount: amount ?? this.amount,
      relatedReportId: relatedReportId ?? this.relatedReportId,
      relatedVoucherId: relatedVoucherId ?? this.relatedVoucherId,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
