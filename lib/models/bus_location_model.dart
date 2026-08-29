import 'package:cloud_firestore/cloud_firestore.dart';

class BusLocationModel {
  final String busId;
  final String driverId;
  final double latitude;
  final double longitude;
  final double speed;
  final double heading;
  final double accuracy;
  final DateTime? timestamp;
  final String routeId;
  final String status; // Running, Idle, Offline
  final bool isTracking;

  BusLocationModel({
    required this.busId,
    required this.driverId,
    required this.latitude,
    required this.longitude,
    required this.speed,
    required this.heading,
    required this.accuracy,
    this.timestamp,
    required this.routeId,
    required this.status,
    required this.isTracking,
  });

  factory BusLocationModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final parsedTimestamp = data['timestamp'] is Timestamp
        ? (data['timestamp'] as Timestamp).toDate()
        : null;

    final String statusVal = data['status'] as String? ?? 'Offline';

    return BusLocationModel(
      busId: doc.id,
      driverId: data['driverId'] as String? ?? '',
      latitude: (data['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (data['longitude'] as num?)?.toDouble() ?? 0.0,
      speed: (data['speed'] as num?)?.toDouble() ?? 0.0,
      heading: (data['heading'] as num?)?.toDouble() ?? 0.0,
      accuracy: (data['accuracy'] as num?)?.toDouble() ?? 0.0,
      timestamp: parsedTimestamp,
      routeId: data['routeId'] as String? ?? '',
      status: statusVal,
      isTracking: data['isTracking'] as bool? ?? (statusVal == 'Running' || statusVal == 'On Route' || statusVal == 'Trip Started'),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'busId': busId,
      'driverId': driverId,
      'latitude': latitude,
      'longitude': longitude,
      'speed': speed,
      'heading': heading,
      'accuracy': accuracy,
      'timestamp': timestamp != null ? Timestamp.fromDate(timestamp!) : FieldValue.serverTimestamp(),
      'routeId': routeId,
      'status': status,
      'isTracking': isTracking,
    };
  }

  BusLocationModel copyWith({
    String? busId,
    String? driverId,
    double? latitude,
    double? longitude,
    double? speed,
    double? heading,
    double? accuracy,
    DateTime? timestamp,
    String? routeId,
    String? status,
    bool? isTracking,
  }) {
    return BusLocationModel(
      busId: busId ?? this.busId,
      driverId: driverId ?? this.driverId,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      speed: speed ?? this.speed,
      heading: heading ?? this.heading,
      accuracy: accuracy ?? this.accuracy,
      timestamp: timestamp ?? this.timestamp,
      routeId: routeId ?? this.routeId,
      status: status ?? this.status,
      isTracking: isTracking ?? this.isTracking,
    );
  }
}
