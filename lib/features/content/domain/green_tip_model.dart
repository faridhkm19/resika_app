import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/utils/timestamp_utils.dart';

// Merepresentasikan satu artikel di collection green_tips.
// Dikelola langsung lewat Firebase Console sebagai CMS dinamis
// tanpa membutuhkan backend CMS terpisah.
class GreenTipModel {
  final String id;
  final String title;
  final String category;
  final String content;
  final int readTimeMinutes;
  final String coverImageUrl;
  final bool isPublished;
  final DateTime? publishedAt;

  const GreenTipModel({
    required this.id,
    required this.title,
    required this.category,
    required this.content,
    required this.readTimeMinutes,
    required this.coverImageUrl,
    required this.isPublished,
    this.publishedAt,
  });

  factory GreenTipModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return GreenTipModel(
      id: doc.id,
      title: data['title'] as String? ?? '',
      category: data['category'] as String? ?? '',
      content: data['content'] as String? ?? '',
      readTimeMinutes: (data['read_time_minutes'] as num?)?.toInt() ?? 0,
      coverImageUrl: data['cover_image_url'] as String? ?? '',
      isPublished: data['is_published'] as bool? ?? false,
      publishedAt: TimestampUtils.toDateTime(data['published_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'category': category,
      'content': content,
      'read_time_minutes': readTimeMinutes,
      'cover_image_url': coverImageUrl,
      'is_published': isPublished,
      'published_at': publishedAt != null
          ? TimestampUtils.fromDateTime(publishedAt!)
          : null,
    };
  }

  GreenTipModel copyWith({
    String? id,
    String? title,
    String? category,
    String? content,
    int? readTimeMinutes,
    String? coverImageUrl,
    bool? isPublished,
    DateTime? publishedAt,
  }) {
    return GreenTipModel(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      content: content ?? this.content,
      readTimeMinutes: readTimeMinutes ?? this.readTimeMinutes,
      coverImageUrl: coverImageUrl ?? this.coverImageUrl,
      isPublished: isPublished ?? this.isPublished,
      publishedAt: publishedAt ?? this.publishedAt,
    );
  }
}
