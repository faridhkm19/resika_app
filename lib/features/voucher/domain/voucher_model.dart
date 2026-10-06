import 'package:cloud_firestore/cloud_firestore.dart';

// Merepresentasikan voucher master data dari collection vouchers.
class VoucherModel {
  final String id;
  final String title;
  final String partnerName;
  final String category;
  final int coinCost;
  final String description;
  final String imageUrl;
  final bool isActive;
  final int stock;
  final String code;

  const VoucherModel({
    required this.id,
    required this.title,
    required this.partnerName,
    required this.category,
    required this.coinCost,
    required this.description,
    required this.imageUrl,
    required this.isActive,
    required this.stock,
    required this.code,
  });

  factory VoucherModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return VoucherModel(
      id: doc.id,
      title: data['title'] as String? ?? '',
      partnerName: data['partner_name'] as String? ?? '',
      category: data['category'] as String? ?? '',
      coinCost: (data['coin_cost'] as num?)?.toInt() ?? 0,
      description: data['description'] as String? ?? '',
      imageUrl: data['image_url'] as String? ?? '',
      isActive: data['is_active'] as bool? ?? true,
      stock: (data['stock'] as num?)?.toInt() ?? 0,
      code: data['code'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'partner_name': partnerName,
      'category': category,
      'coin_cost': coinCost,
      'description': description,
      'image_url': imageUrl,
      'is_active': isActive,
      'stock': stock,
      'code': code,
    };
  }

  VoucherModel copyWith({
    String? id,
    String? title,
    String? partnerName,
    String? category,
    int? coinCost,
    String? description,
    String? imageUrl,
    bool? isActive,
    int? stock,
    String? code,
  }) {
    return VoucherModel(
      id: id ?? this.id,
      title: title ?? this.title,
      partnerName: partnerName ?? this.partnerName,
      category: category ?? this.category,
      coinCost: coinCost ?? this.coinCost,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      isActive: isActive ?? this.isActive,
      stock: stock ?? this.stock,
      code: code ?? this.code,
    );
  }
}
