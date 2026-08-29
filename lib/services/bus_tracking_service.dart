import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/bus_location_model.dart';

/// Service handling the real-time coordinates, validation, and snapshot streams of buses.
class BusTrackingService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Updates or inserts a bus's live coordinates.
  /// Validates latitude/longitude scopes and performs delta-updates (only modified fields write).
  Future<void> updateBusLocation(BusLocationModel location) async {
    // Validate latitude (-90 to 90) and longitude (-180 to 180) coordinates
    if (location.latitude < -90.0 || location.latitude > 90.0) {
      throw ArgumentError('Latitude must be between -90.0 and 90.0');
    }
    if (location.longitude < -180.0 || location.longitude > 180.0) {
      throw ArgumentError('Longitude must be between -180.0 and 180.0');
    }

    try {
      final docRef = _db.collection('bus_locations').doc(location.busId);
      final doc = await docRef.get();

      if (!doc.exists) {
        // Document does not exist: Write initial dataset
        await docRef.set(location.toFirestore());
      } else {
        // Document exists: Compute the diff and write changes only
        final currentData = doc.data() ?? {};
        final updates = <String, dynamic>{};

        if (currentData['driverId'] != location.driverId) {
          updates['driverId'] = location.driverId;
        }
        if ((currentData['latitude'] as num?)?.toDouble() != location.latitude) {
          updates['latitude'] = location.latitude;
        }
        if ((currentData['longitude'] as num?)?.toDouble() != location.longitude) {
          updates['longitude'] = location.longitude;
        }
        if ((currentData['speed'] as num?)?.toDouble() != location.speed) {
          updates['speed'] = location.speed;
        }
        if ((currentData['heading'] as num?)?.toDouble() != location.heading) {
          updates['heading'] = location.heading;
        }
        if ((currentData['accuracy'] as num?)?.toDouble() != location.accuracy) {
          updates['accuracy'] = location.accuracy;
        }
        if (currentData['routeId'] != location.routeId) {
          updates['routeId'] = location.routeId;
        }
        if (currentData['status'] != location.status) {
          updates['status'] = location.status;
        }
        if (currentData['isTracking'] != location.isTracking) {
          updates['isTracking'] = location.isTracking;
        }

        // Apply edits only if delta updates are present
        if (updates.isNotEmpty) {
          updates['timestamp'] = FieldValue.serverTimestamp();
          await docRef.update(updates);
        }
      }
    } catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        message: 'Failed to update bus location: ${e.toString()}',
      );
    }
  }

  /// Retreives the current snapshot of a bus's coordinates.
  Future<BusLocationModel?> getBusLocation(String busId) async {
    try {
      final doc = await _db.collection('bus_locations').doc(busId).get();
      if (!doc.exists) return null;
      return BusLocationModel.fromFirestore(doc);
    } catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        message: 'Failed to get bus location: ${e.toString()}',
      );
    }
  }

  /// Streams the location update of a single bus in real time.
  Stream<BusLocationModel?> streamBusLocation(String busId) {
    return _db
        .collection('bus_locations')
        .doc(busId)
        .snapshots()
        .map((doc) => doc.exists ? BusLocationModel.fromFirestore(doc) : null);
  }

  /// Streams location updates for all active buses.
  Stream<List<BusLocationModel>> streamAllBusLocations() {
    return _db
        .collection('bus_locations')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => BusLocationModel.fromFirestore(doc))
            .toList());
  }

  /// Deletes a bus location record.
  Future<void> deleteBusLocation(String busId) async {
    try {
      await _db.collection('bus_locations').doc(busId).delete();
    } catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        message: 'Failed to delete bus location: ${e.toString()}',
      );
    }
  }
}
