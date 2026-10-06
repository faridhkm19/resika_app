import 'package:cloud_firestore/cloud_firestore.dart';

// Merepresentasikan satu bank sampah dari collection waste_banks.
// Bersifat master data dan tidak berelasi langsung dengan dokumen user.
class WasteBankModel {
  final String id;
  final String name;
  final String address;
  final GeoPoint? locationGeopoint;
  final String operatingHours;
  final String phoneNumber;
  final List<String> acceptedWasteTypes;
  final double rating;
  final List<String> photoUrls;
  final bool isActive;

  const WasteBankModel({
    required this.id,
    required this.name,
    required this.address,
    this.locationGeopoint,
    required this.operatingHours,
    required this.phoneNumber,
    required this.acceptedWasteTypes,
    required this.rating,
    required this.photoUrls,
    required this.isActive,
  });

  factory WasteBankModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return WasteBankModel(
      id: doc.id,
      name: data['name'] as String? ?? '',
      address: data['address'] as String? ?? '',
      locationGeopoint: data['location_geopoint'] as GeoPoint?,
      operatingHours: data['operating_hours'] as String? ?? '',
      phoneNumber: data['phone_number'] as String? ?? '',
      acceptedWasteTypes: List<String>.from(data['accepted_waste_types'] ?? []),
      rating: (data['rating'] as num?)?.toDouble() ?? 0.0,
      photoUrls: List<String>.from(data['photo_urls'] ?? []),
      isActive: data['is_active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'address': address,
      'location_geopoint': locationGeopoint,
      'operating_hours': operatingHours,
      'phone_number': phoneNumber,
      'accepted_waste_types': acceptedWasteTypes,
      'rating': rating,
      'photo_urls': photoUrls,
      'is_active': isActive,
    };
  }

  WasteBankModel copyWith({
    String? id,
    String? name,
    String? address,
    GeoPoint? locationGeopoint,
    String? operatingHours,
    String? phoneNumber,
    List<String>? acceptedWasteTypes,
    double? rating,
    List<String>? photoUrls,
    bool? isActive,
  }) {
    return WasteBankModel(
      id: id ?? this.id,
      name: name ?? this.name,
      address: address ?? this.address,
      locationGeopoint: locationGeopoint ?? this.locationGeopoint,
      operatingHours: operatingHours ?? this.operatingHours,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      acceptedWasteTypes: acceptedWasteTypes ?? this.acceptedWasteTypes,
      rating: rating ?? this.rating,
      photoUrls: photoUrls ?? this.photoUrls,
      isActive: isActive ?? this.isActive,
    );
  }
}
