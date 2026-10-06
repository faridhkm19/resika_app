import '../../../core/utils/app_enums.dart';

// Merepresentasikan satu jenis sampah dan ukurannya dalam array waste_items.
// Ini bukan dokumen Firestore, melainkan objek di dalam list field pickup_requests.
class WasteItemModel {
  final WasteCategory category;
  final WasteSize size;

  const WasteItemModel({
    required this.category,
    required this.size,
  });

  factory WasteItemModel.fromMap(Map<String, dynamic> map) {
    return WasteItemModel(
      category: WasteCategory.fromString(map['category'] as String? ?? ''),
      size: WasteSize.fromString(map['size'] as String? ?? ''),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'category': category.value,
      'size': size.value,
    };
  }

  WasteItemModel copyWith({
    WasteCategory? category,
    WasteSize? size,
  }) {
    return WasteItemModel(
      category: category ?? this.category,
      size: size ?? this.size,
    );
  }
}
