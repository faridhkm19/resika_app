import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/utils/app_enums.dart';
import '../../../core/utils/timestamp_utils.dart';
import 'waste_item_model.dart';

// Merepresentasikan dokumen pesanan penjemputan sampah.
// Top-level collection pickup_requests.
class PickupRequestModel {
  final String id;
  final String userId;
  final String userName;
  final String userPhone;
  final List<WasteItemModel> wasteItems;
  final String vehicleType; // Menggunakan String karena field awalnya mungkin belum ada isinya saat draft
  final String pickupAddress;
  final GeoPoint? pickupLocationGeopoint;
  final DateTime scheduledDate;
  final String additionalNotes;
  final List<String> wastePhotoUrls;
  final int priceEstimate;
  final PaymentMethod paymentMethod;
  final PaymentStatus paymentStatus;
  final bool isPaymentSimulated;
  final PickupStatus status;
  final String? assignedOperatorId;
  final int resicoinUsed;
  final bool rewardsCredited;
  final DateTime createdAt;
  final DateTime updatedAt;

  const PickupRequestModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userPhone,
    required this.wasteItems,
    required this.vehicleType,
    required this.pickupAddress,
    this.pickupLocationGeopoint,
    required this.scheduledDate,
    required this.additionalNotes,
    required this.wastePhotoUrls,
    required this.priceEstimate,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.isPaymentSimulated,
    required this.status,
    this.assignedOperatorId,
    required this.resicoinUsed,
    required this.rewardsCredited,
    required this.createdAt,
    required this.updatedAt,
  });

  factory PickupRequestModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    
    // Parse array map menjadi list objek model
    final rawWasteItems = data['waste_items'] as List<dynamic>? ?? [];
    final parsedWasteItems = rawWasteItems.map((e) {
      if (e is Map<String, dynamic>) {
        return WasteItemModel.fromMap(e);
      }
      return const WasteItemModel(category: WasteCategory.plastic, size: WasteSize.small);
    }).toList();

    return PickupRequestModel(
      id: doc.id,
      userId: data['user_id'] as String? ?? '',
      userName: data['user_name'] as String? ?? '',
      userPhone: data['user_phone'] as String? ?? '',
      wasteItems: parsedWasteItems,
      vehicleType: data['vehicle_type'] as String? ?? '',
      pickupAddress: data['pickup_address'] as String? ?? '',
      pickupLocationGeopoint: data['pickup_location_geopoint'] as GeoPoint?,
      scheduledDate: TimestampUtils.toDateTimeOrNow(data['scheduled_date']),
      additionalNotes: data['additional_notes'] as String? ?? '',
      wastePhotoUrls: List<String>.from(data['waste_photo_urls'] ?? []),
      priceEstimate: (data['price_estimate'] as num?)?.toInt() ?? 0,
      paymentMethod: PaymentMethod.fromString(data['payment_method'] as String? ?? ''),
      paymentStatus: PaymentStatus.fromString(data['payment_status'] as String? ?? ''),
      isPaymentSimulated: data['is_payment_simulated'] as bool? ?? false,
      status: PickupStatus.fromString(data['status'] as String? ?? ''),
      assignedOperatorId: data['assigned_operator_id'] as String?,
      resicoinUsed: (data['resicoin_used'] as num?)?.toInt() ?? 0,
      rewardsCredited: data['rewards_credited'] as bool? ?? false,
      createdAt: TimestampUtils.toDateTimeOrNow(data['created_at']),
      updatedAt: TimestampUtils.toDateTimeOrNow(data['updated_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'user_name': userName,
      'user_phone': userPhone,
      'waste_items': wasteItems.map((e) => e.toMap()).toList(),
      'vehicle_type': vehicleType,
      'pickup_address': pickupAddress,
      'pickup_location_geopoint': pickupLocationGeopoint,
      'scheduled_date': TimestampUtils.fromDateTime(scheduledDate),
      'additional_notes': additionalNotes,
      'waste_photo_urls': wastePhotoUrls,
      'price_estimate': priceEstimate,
      'payment_method': paymentMethod.value,
      'payment_status': paymentStatus.value,
      'is_payment_simulated': isPaymentSimulated,
      'status': status.value,
      'assigned_operator_id': assignedOperatorId,
      'resicoin_used': resicoinUsed,
      'rewards_credited': rewardsCredited,
      'created_at': TimestampUtils.fromDateTime(createdAt),
      'updated_at': TimestampUtils.fromDateTime(updatedAt),
    };
  }

  PickupRequestModel copyWith({
    String? id,
    String? userId,
    String? userName,
    String? userPhone,
    List<WasteItemModel>? wasteItems,
    String? vehicleType,
    String? pickupAddress,
    GeoPoint? pickupLocationGeopoint,
    DateTime? scheduledDate,
    String? additionalNotes,
    List<String>? wastePhotoUrls,
    int? priceEstimate,
    PaymentMethod? paymentMethod,
    PaymentStatus? paymentStatus,
    bool? isPaymentSimulated,
    PickupStatus? status,
    String? assignedOperatorId,
    int? resicoinUsed,
    bool? rewardsCredited,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PickupRequestModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userPhone: userPhone ?? this.userPhone,
      wasteItems: wasteItems ?? this.wasteItems,
      vehicleType: vehicleType ?? this.vehicleType,
      pickupAddress: pickupAddress ?? this.pickupAddress,
      pickupLocationGeopoint: pickupLocationGeopoint ?? this.pickupLocationGeopoint,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      additionalNotes: additionalNotes ?? this.additionalNotes,
      wastePhotoUrls: wastePhotoUrls ?? this.wastePhotoUrls,
      priceEstimate: priceEstimate ?? this.priceEstimate,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      isPaymentSimulated: isPaymentSimulated ?? this.isPaymentSimulated,
      status: status ?? this.status,
      assignedOperatorId: assignedOperatorId ?? this.assignedOperatorId,
      resicoinUsed: resicoinUsed ?? this.resicoinUsed,
      rewardsCredited: rewardsCredited ?? this.rewardsCredited,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
