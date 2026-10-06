import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/utils/timestamp_utils.dart';

// Merepresentasikan riwayat penukaran voucher pengguna.
// Data ini disimpan di subcollection users/{userId}/used_vouchers.
class UsedVoucherModel {
  final String id;
  final String voucherId;
  final String voucherName;
  final int coinCost;
  final DateTime redeemedAt;
  final String code;

  const UsedVoucherModel({
    required this.id,
    required this.voucherId,
    required this.voucherName,
    required this.coinCost,
    required this.redeemedAt,
    required this.code,
  });

  factory UsedVoucherModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return UsedVoucherModel(
      id: doc.id,
      voucherId: data['voucher_id'] as String? ?? '',
      voucherName: data['voucher_name'] as String? ?? '',
      coinCost: (data['coin_cost'] as num?)?.toInt() ?? 0,
      redeemedAt: TimestampUtils.toDateTimeOrNow(data['redeemed_at']),
      code: data['code'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'voucher_id': voucherId,
      'voucher_name': voucherName,
      'coin_cost': coinCost,
      'redeemed_at': TimestampUtils.fromDateTime(redeemedAt),
      'code': code,
    };
  }

  UsedVoucherModel copyWith({
    String? id,
    String? voucherId,
    String? voucherName,
    int? coinCost,
    DateTime? redeemedAt,
    String? code,
  }) {
    return UsedVoucherModel(
      id: id ?? this.id,
      voucherId: voucherId ?? this.voucherId,
      voucherName: voucherName ?? this.voucherName,
      coinCost: coinCost ?? this.coinCost,
      redeemedAt: redeemedAt ?? this.redeemedAt,
      code: code ?? this.code,
    );
  }
}
