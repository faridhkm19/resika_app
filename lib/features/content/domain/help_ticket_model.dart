import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/utils/timestamp_utils.dart';

// Merepresentasikan pengaduan bantuan dari pengguna.
// Data ini disimpan di subcollection users/{userId}/help_tickets.
class HelpTicketModel {
  final String id;
  final String subject;
  final String message;
  final String status;
  final DateTime createdAt;

  const HelpTicketModel({
    required this.id,
    required this.subject,
    required this.message,
    required this.status,
    required this.createdAt,
  });

  factory HelpTicketModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return HelpTicketModel(
      id: doc.id,
      subject: data['subject'] as String? ?? '',
      message: data['message'] as String? ?? '',
      status: data['status'] as String? ?? 'open',
      createdAt: TimestampUtils.toDateTimeOrNow(data['created_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'subject': subject,
      'message': message,
      'status': status,
      'created_at': TimestampUtils.fromDateTime(createdAt),
    };
  }

  HelpTicketModel copyWith({
    String? id,
    String? subject,
    String? message,
    String? status,
    DateTime? createdAt,
  }) {
    return HelpTicketModel(
      id: id ?? this.id,
      subject: subject ?? this.subject,
      message: message ?? this.message,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
