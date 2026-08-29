import 'package:cloud_firestore/cloud_firestore.dart';

class AssignmentModel {
  final String assignmentId;
  final String busId;
  final String driverId;
  final String routeName;
  final DateTime assignedDate;
  final String status; // 'Active' or 'Inactive'

  AssignmentModel({
    required this.assignmentId,
    required this.busId,
    required this.driverId,
    required this.routeName,
    required this.assignedDate,
    required this.status,
  });

  factory AssignmentModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final date = data['assignedDate'] is Timestamp
        ? (data['assignedDate'] as Timestamp).toDate()
        : DateTime.now();

    return AssignmentModel(
      assignmentId: doc.id,
      busId: data['busId'] as String? ?? '',
      driverId: data['driverId'] as String? ?? '',
      routeName: data['routeName'] as String? ?? '',
      assignedDate: date,
      status: data['status'] as String? ?? 'Active',
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'assignmentId': assignmentId,
      'busId': busId,
      'driverId': driverId,
      'routeName': routeName,
      'assignedDate': Timestamp.fromDate(assignedDate),
      'status': status,
    };
  }

  AssignmentModel copyWith({
    String? assignmentId,
    String? busId,
    String? driverId,
    String? routeName,
    DateTime? assignedDate,
    String? status,
  }) {
    return AssignmentModel(
      assignmentId: assignmentId ?? this.assignmentId,
      busId: busId ?? this.busId,
      driverId: driverId ?? this.driverId,
      routeName: routeName ?? this.routeName,
      assignedDate: assignedDate ?? this.assignedDate,
      status: status ?? this.status,
    );
  }
}
