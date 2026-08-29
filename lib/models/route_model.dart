import 'package:cloud_firestore/cloud_firestore.dart';

class RouteModel {
  final String routeId;
  final String routeName;
  final String startPoint;
  final String endPoint;
  final List<String> stops;
  final double distance;
  final String estimatedTime;
  final String assignedBus;
  final String assignedDriver;
  final String status; // 'Active' or 'Inactive'
  final DateTime? createdAt;

  RouteModel({
    required this.routeId,
    required this.routeName,
    required this.startPoint,
    required this.endPoint,
    required this.stops,
    required this.distance,
    required this.estimatedTime,
    required this.assignedBus,
    required this.assignedDriver,
    required this.status,
    this.createdAt,
  });

  RouteModel copyWith({
    String? routeId,
    String? routeName,
    String? startPoint,
    String? endPoint,
    List<String>? stops,
    double? distance,
    String? estimatedTime,
    String? assignedBus,
    String? assignedDriver,
    String? status,
    DateTime? createdAt,
  }) {
    return RouteModel(
      routeId: routeId ?? this.routeId,
      routeName: routeName ?? this.routeName,
      startPoint: startPoint ?? this.startPoint,
      endPoint: endPoint ?? this.endPoint,
      stops: stops ?? this.stops,
      distance: distance ?? this.distance,
      estimatedTime: estimatedTime ?? this.estimatedTime,
      assignedBus: assignedBus ?? this.assignedBus,
      assignedDriver: assignedDriver ?? this.assignedDriver,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory RouteModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    final routeId = doc.id;
    final routeName = data['routeName'] as String? ?? data['name'] as String? ?? '';
    final startPoint = data['startPoint'] as String? ?? data['startLocation'] as String? ?? data['from'] as String? ?? '';
    final endPoint = data['endPoint'] as String? ?? data['endLocation'] as String? ?? data['to'] as String? ?? '';

    final legacyStops = data['stops'];
    List<String> parsedStops = [];
    if (legacyStops is List) {
      parsedStops = legacyStops.map((e) => e.toString()).toList();
    } else if (legacyStops is String) {
      parsedStops = legacyStops.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    }

    double parsedDistance = 0.0;
    if (data['distance'] != null) {
      if (data['distance'] is num) {
        parsedDistance = (data['distance'] as num).toDouble();
      } else if (data['distance'] is String) {
        final cleaned = (data['distance'] as String).replaceAll(RegExp(r'[^0-9.]'), '');
        parsedDistance = double.tryParse(cleaned) ?? 0.0;
      }
    }

    final estimatedTime = data['estimatedTime'] as String? ?? data['time'] as String? ?? '30 mins';
    final assignedBus = data['assignedBus'] as String? ?? data['bus'] as String? ?? 'Unassigned';
    final assignedDriver = data['assignedDriver'] as String? ?? data['driver'] as String? ?? 'Unassigned';
    final status = data['status'] as String? ?? 'Active';

    final parsedCreatedAt = data['createdAt'] is Timestamp
        ? (data['createdAt'] as Timestamp).toDate()
        : null;

    return RouteModel(
      routeId: routeId,
      routeName: routeName,
      startPoint: startPoint,
      endPoint: endPoint,
      stops: parsedStops,
      distance: parsedDistance,
      estimatedTime: estimatedTime,
      assignedBus: assignedBus,
      assignedDriver: assignedDriver,
      status: status,
      createdAt: parsedCreatedAt,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'routeId': routeId,
      'id': routeId, // backward compatibility
      'routeName': routeName,
      'name': routeName, // backward compatibility
      'startPoint': startPoint,
      'startLocation': startPoint, // backward compatibility
      'from': startPoint, // backward compatibility
      'endPoint': endPoint,
      'endLocation': endPoint, // backward compatibility
      'to': endPoint, // backward compatibility
      'stops': stops,
      'stopsString': stops.join(', '), // backward compatibility
      'distance': distance,
      'estimatedTime': estimatedTime,
      'time': estimatedTime, // backward compatibility
      'assignedBus': assignedBus,
      'bus': assignedBus, // backward compatibility
      'assignedDriver': assignedDriver,
      'driver': assignedDriver, // backward compatibility
      'status': status,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
    };
  }
}
