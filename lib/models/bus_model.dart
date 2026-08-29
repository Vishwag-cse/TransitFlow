import 'package:cloud_firestore/cloud_firestore.dart';

class BusModel {
  final String busId;
  final String busNumber;
  final String busName;
  final String registrationNumber;
  final String driverId;
  final String routeId;
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  BusModel({
    required this.busId,
    required this.busNumber,
    required this.busName,
    required this.registrationNumber,
    required this.driverId,
    required this.routeId,
    required this.status,
    this.createdAt,
    this.updatedAt,
  });

  BusModel copyWith({
    String? busId,
    String? busNumber,
    String? busName,
    String? registrationNumber,
    String? driverId,
    String? routeId,
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return BusModel(
      busId: busId ?? this.busId,
      busNumber: busNumber ?? this.busNumber,
      busName: busName ?? this.busName,
      registrationNumber: registrationNumber ?? this.registrationNumber,
      driverId: driverId ?? this.driverId,
      routeId: routeId ?? this.routeId,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory BusModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final docId = doc.id;
    final busNum = data['busNumber'] as String? ?? data['number'] as String? ?? '';
    final route = data['route'] as String? ?? data['routeId'] as String? ?? '';
    final driver = data['driver'] as String? ?? data['driverId'] as String? ?? '';
    final status = data['status'] as String? ?? 'Idle';
    final parsedCreatedAt = data['createdAt'] is Timestamp
        ? (data['createdAt'] as Timestamp).toDate()
        : null;
    final parsedUpdatedAt = data['updatedAt'] is Timestamp
        ? (data['updatedAt'] as Timestamp).toDate()
        : null;

    return BusModel(
      busId: docId,
      busNumber: busNum,
      busName: busNum,
      registrationNumber: data['registrationNumber'] as String? ?? 'REG-${busNum.replaceAll(' ', '')}',
      driverId: driver,
      routeId: route,
      status: status,
      createdAt: parsedCreatedAt,
      updatedAt: parsedUpdatedAt,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'documentId': busId,
      'busId': busId,
      'id': busId, // compatibility field
      'busNumber': busNumber,
      'number': busNumber, // backward compatibility
      'busName': busName,
      'registrationNumber': registrationNumber,
      'driverId': driverId,
      'driver': driverId, // backward compatibility
      'routeId': routeId,
      'route': routeId, // backward compatibility
      'status': status,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : FieldValue.serverTimestamp(),
    };
  }
}
