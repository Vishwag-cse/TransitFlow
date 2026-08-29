import 'package:cloud_firestore/cloud_firestore.dart';

class DriverModel {
  final String driverId;
  final String name;
  final String phone;
  final String email;
  final String licenseNumber;
  final String assignedBus;
  final String assignedRoute;
  final String experience;
  final String status; // 'Active' or 'Inactive'
  final DateTime? createdAt;
  final DateTime? updatedAt;

  DriverModel({
    required this.driverId,
    required this.name,
    required this.phone,
    required this.email,
    required this.licenseNumber,
    required this.assignedBus,
    required this.assignedRoute,
    required this.experience,
    required this.status,
    this.createdAt,
    this.updatedAt,
  });

  DriverModel copyWith({
    String? driverId,
    String? name,
    String? phone,
    String? email,
    String? licenseNumber,
    String? assignedBus,
    String? assignedRoute,
    String? experience,
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DriverModel(
      driverId: driverId ?? this.driverId,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      licenseNumber: licenseNumber ?? this.licenseNumber,
      assignedBus: assignedBus ?? this.assignedBus,
      assignedRoute: assignedRoute ?? this.assignedRoute,
      experience: experience ?? this.experience,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory DriverModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    // Fallbacks for legacy/compat keys
    final legacyId = data['id'] as String? ?? '';
    final legacyLicense = data['license'] as String? ?? 'Unassigned';
    final legacyBus = data['bus'] as String? ?? 'Unassigned';
    final legacyRoute = data['route'] as String? ?? 'Unassigned';
    final legacyIsActive = data['isActive'] as bool? ?? true;

    final parsedCreatedAt = data['createdAt'] is Timestamp
        ? (data['createdAt'] as Timestamp).toDate()
        : null;
    final parsedUpdatedAt = data['updatedAt'] is Timestamp
        ? (data['updatedAt'] as Timestamp).toDate()
        : null;

    return DriverModel(
      driverId: doc.id,
      name: data['name'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      email: data['email'] as String? ?? '',
      licenseNumber: data['licenseNumber'] as String? ?? legacyLicense,
      assignedBus: data['assignedBus'] as String? ?? legacyBus,
      assignedRoute: data['assignedRoute'] as String? ?? legacyRoute,
      experience: data['experience'] as String? ?? 'Unassigned',
      status: data['status'] as String? ?? (legacyIsActive ? 'Active' : 'Inactive'),
      createdAt: parsedCreatedAt,
      updatedAt: parsedUpdatedAt,
    );
  }

  Map<String, dynamic> toFirestore() {
    final bool isActiveBool = status == 'Active';
    return {
      'driverId': driverId,
      'id': driverId, // backward compatibility
      'name': name,
      'phone': phone,
      'email': email,
      'licenseNumber': licenseNumber,
      'license': licenseNumber, // backward compatibility
      'assignedBus': assignedBus,
      'bus': assignedBus, // backward compatibility
      'assignedRoute': assignedRoute,
      'route': assignedRoute, // backward compatibility
      'experience': experience,
      'status': status,
      'isActive': isActiveBool, // backward compatibility
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : FieldValue.serverTimestamp(),
    };
  }
}
