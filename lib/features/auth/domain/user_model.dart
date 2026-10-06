import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/utils/app_enums.dart';
import '../../../core/utils/timestamp_utils.dart';

// Merepresentasikan profil pengguna dari collection users.
class UserModel {
  final String id;
  final String fullName;
  final String email;
  final String phoneNumber;
  final String gender;
  final DateTime? dateOfBirth;
  final int age;
  final String pinHash;
  final String homeAddress;
  final GeoPoint? locationGeopoint;
  final String profilePhotoUrl;
  final List<String> goalsSelected;
  final int wasteCollectionTargetKg;
  final int recyclingLevel;
  final int resicoinBalance;
  final List<String> favoriteContacts;
  final Map<String, int> recyclingBreakdown;
  final UserRole role;
  final bool phoneVerified;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? operatorStatus; // Khusus untuk kurir/operator

  const UserModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phoneNumber,
    required this.gender,
    this.dateOfBirth,
    required this.age,
    required this.pinHash,
    required this.homeAddress,
    this.locationGeopoint,
    required this.profilePhotoUrl,
    required this.goalsSelected,
    required this.wasteCollectionTargetKg,
    required this.recyclingLevel,
    required this.resicoinBalance,
    required this.favoriteContacts,
    required this.recyclingBreakdown,
    required this.role,
    required this.phoneVerified,
    required this.createdAt,
    required this.updatedAt,
    this.operatorStatus,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    
    // Parse map recycling_breakdown dengan aman
    final rawBreakdown = data['recycling_breakdown'] as Map<dynamic, dynamic>? ?? {};
    final Map<String, int> parsedBreakdown = {};
    rawBreakdown.forEach((key, value) {
      if (key is String && value is num) {
        parsedBreakdown[key] = value.toInt();
      }
    });

    return UserModel(
      id: doc.id,
      fullName: data['full_name'] as String? ?? '',
      email: data['email'] as String? ?? '',
      phoneNumber: data['phone_number'] as String? ?? '',
      gender: data['gender'] as String? ?? '',
      dateOfBirth: TimestampUtils.toDateTime(data['date_of_birth']),
      age: (data['age'] as num?)?.toInt() ?? 0,
      pinHash: data['pin_hash'] as String? ?? '',
      homeAddress: data['home_address'] as String? ?? '',
      locationGeopoint: data['location_geopoint'] as GeoPoint?,
      profilePhotoUrl: data['profile_photo_url'] as String? ?? '',
      goalsSelected: List<String>.from(data['goals_selected'] ?? []),
      wasteCollectionTargetKg: (data['waste_collection_target_kg'] as num?)?.toInt() ?? 0,
      recyclingLevel: (data['recycling_level'] as num?)?.toInt() ?? 1,
      resicoinBalance: (data['resicoin_balance'] as num?)?.toInt() ?? 0,
      favoriteContacts: List<String>.from(data['favorite_contacts'] ?? []),
      recyclingBreakdown: parsedBreakdown,
      role: UserRole.fromString(data['role'] as String? ?? ''),
      phoneVerified: data['phone_verified'] as bool? ?? false,
      createdAt: TimestampUtils.toDateTimeOrNow(data['created_at']),
      updatedAt: TimestampUtils.toDateTimeOrNow(data['updated_at']),
      operatorStatus: data['operator_status'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'full_name': fullName,
      'email': email,
      'phone_number': phoneNumber,
      'gender': gender,
      'date_of_birth': dateOfBirth != null
          ? TimestampUtils.fromDateTime(dateOfBirth!)
          : null,
      'age': age,
      'pin_hash': pinHash,
      'home_address': homeAddress,
      'location_geopoint': locationGeopoint,
      'profile_photo_url': profilePhotoUrl,
      'goals_selected': goalsSelected,
      'waste_collection_target_kg': wasteCollectionTargetKg,
      'recycling_level': recyclingLevel,
      'resicoin_balance': resicoinBalance,
      'favorite_contacts': favoriteContacts,
      'recycling_breakdown': recyclingBreakdown,
      'role': role.value,
      'phone_verified': phoneVerified,
      'created_at': TimestampUtils.fromDateTime(createdAt),
      'updated_at': TimestampUtils.fromDateTime(updatedAt),
      if (operatorStatus != null) 'operator_status': operatorStatus,
    };
  }

  UserModel copyWith({
    String? id,
    String? fullName,
    String? email,
    String? phoneNumber,
    String? gender,
    DateTime? dateOfBirth,
    int? age,
    String? pinHash,
    String? homeAddress,
    GeoPoint? locationGeopoint,
    String? profilePhotoUrl,
    List<String>? goalsSelected,
    int? wasteCollectionTargetKg,
    int? recyclingLevel,
    int? resicoinBalance,
    List<String>? favoriteContacts,
    Map<String, int>? recyclingBreakdown,
    UserRole? role,
    bool? phoneVerified,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? operatorStatus,
  }) {
    return UserModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      gender: gender ?? this.gender,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      age: age ?? this.age,
      pinHash: pinHash ?? this.pinHash,
      homeAddress: homeAddress ?? this.homeAddress,
      locationGeopoint: locationGeopoint ?? this.locationGeopoint,
      profilePhotoUrl: profilePhotoUrl ?? this.profilePhotoUrl,
      goalsSelected: goalsSelected ?? this.goalsSelected,
      wasteCollectionTargetKg: wasteCollectionTargetKg ?? this.wasteCollectionTargetKg,
      recyclingLevel: recyclingLevel ?? this.recyclingLevel,
      resicoinBalance: resicoinBalance ?? this.resicoinBalance,
      favoriteContacts: favoriteContacts ?? this.favoriteContacts,
      recyclingBreakdown: recyclingBreakdown ?? this.recyclingBreakdown,
      role: role ?? this.role,
      phoneVerified: phoneVerified ?? this.phoneVerified,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      operatorStatus: operatorStatus ?? this.operatorStatus,
    );
  }
}
