import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/utils/app_enums.dart';
import '../../../core/utils/timestamp_utils.dart';

// Merepresentasikan satu log pergerakan kendaraan saat simulasi tracking berjalan.
// Disimpan di subcollection pickup_requests/{requestId}/tracking_logs.
class TrackingLogModel {
  final String id;
  final GeoPoint vehicleGeopoint;
  final DateTime timestamp;
  final TrackingStatus status;

  const TrackingLogModel({
    required this.id,
    required this.vehicleGeopoint,
    required this.timestamp,
    required this.status,
  });

  factory TrackingLogModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return TrackingLogModel(
      id: doc.id,
      vehicleGeopoint: data['vehicle_geopoint'] as GeoPoint? ?? const GeoPoint(0, 0),
      timestamp: TimestampUtils.toDateTimeOrNow(data['timestamp']),
      status: TrackingStatus.fromString(data['status'] as String? ?? ''),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'vehicle_geopoint': vehicleGeopoint,
      'timestamp': TimestampUtils.fromDateTime(timestamp),
      'status': status.value,
    };
  }

  TrackingLogModel copyWith({
    String? id,
    GeoPoint? vehicleGeopoint,
    DateTime? timestamp,
    TrackingStatus? status,
  }) {
    return TrackingLogModel(
      id: id ?? this.id,
      vehicleGeopoint: vehicleGeopoint ?? this.vehicleGeopoint,
      timestamp: timestamp ?? this.timestamp,
      status: status ?? this.status,
    );
  }
}
