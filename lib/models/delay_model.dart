import 'package:cloud_firestore/cloud_firestore.dart';

class DelayModel {
  final String delayId;
  final String busId;
  final String busNumber;
  final String driverId;
  final String driverName;
  final String routeId;
  final String routeName;
  final int delayMinutes;
  final String reason;
  final String status;
  final DateTime? reportedAt;
  final String reportedBy;

  DelayModel({
    required this.delayId,
    required this.busId,
    required this.busNumber,
    required this.driverId,
    required this.driverName,
    required this.routeId,
    required this.routeName,
    required this.delayMinutes,
    required this.reason,
    required this.status,
    this.reportedAt,
    required this.reportedBy,
  });

  DelayModel copyWith({
    String? delayId,
    String? busId,
    String? busNumber,
    String? driverId,
    String? driverName,
    String? routeId,
    String? routeName,
    int? delayMinutes,
    String? reason,
    String? status,
    DateTime? reportedAt,
    String? reportedBy,
  }) {
    return DelayModel(
      delayId: delayId ?? this.delayId,
      busId: busId ?? this.busId,
      busNumber: busNumber ?? this.busNumber,
      driverId: driverId ?? this.driverId,
      driverName: driverName ?? this.driverName,
      routeId: routeId ?? this.routeId,
      routeName: routeName ?? this.routeName,
      delayMinutes: delayMinutes ?? this.delayMinutes,
      reason: reason ?? this.reason,
      status: status ?? this.status,
      reportedAt: reportedAt ?? this.reportedAt,
      reportedBy: reportedBy ?? this.reportedBy,
    );
  }

  factory DelayModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final docId = doc.id;
    
    final delayMin = data['delayMinutes'] is int
        ? data['delayMinutes'] as int
        : int.tryParse(data['delayMinutes']?.toString() ?? '0') ?? 0;

    final parsedReportedAt = data['reportedAt'] is Timestamp
        ? (data['reportedAt'] as Timestamp).toDate()
        : data['reportedAt'] is String
            ? DateTime.tryParse(data['reportedAt'] as String)
            : null;

    return DelayModel(
      delayId: docId,
      busId: data['busId'] as String? ?? '',
      busNumber: data['busNumber'] as String? ?? '',
      driverId: data['driverId'] as String? ?? '',
      driverName: data['driverName'] as String? ?? '',
      routeId: data['routeId'] as String? ?? '',
      routeName: data['routeName'] as String? ?? '',
      delayMinutes: delayMin,
      reason: data['reason'] as String? ?? '',
      status: data['status'] as String? ?? 'Active',
      reportedAt: parsedReportedAt,
      reportedBy: data['reportedBy'] as String? ?? 'Admin',
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'delayId': delayId,
      'busId': busId,
      'busNumber': busNumber,
      'driverId': driverId,
      'driverName': driverName,
      'routeId': routeId,
      'routeName': routeName,
      'delayMinutes': delayMinutes,
      'reason': reason,
      'status': status,
      'reportedAt': reportedAt != null ? Timestamp.fromDate(reportedAt!) : FieldValue.serverTimestamp(),
      'reportedBy': reportedBy,
    };
  }
}
