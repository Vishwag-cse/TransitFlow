import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/driver_location_model.dart';

/// Service class handling real-time driver coordinates and online status telemetry.
class DriverLocationService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Updates or sets a driver's live GPS coordinates.
  /// Validates latitude/longitude coordinates and updates the server timestamp.
  Future<void> updateDriverLocation(DriverLocationModel location) async {
    // Validate latitude (-90 to 90) and longitude (-180 to 180) coordinates
    if (location.latitude < -90.0 || location.latitude > 90.0) {
      throw ArgumentError('Latitude must be between -90.0 and 90.0');
    }
    if (location.longitude < -180.0 || location.longitude > 180.0) {
      throw ArgumentError('Longitude must be between -180.0 and 180.0');
    }

    try {
      await _db
          .collection('driver_locations')
          .doc(location.driverId)
          .set(location.toFirestore(), SetOptions(merge: true));
    } catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        message: 'Failed to update driver location: ${e.toString()}',
      );
    }
  }

  /// Streams real-time updates for a specific driver.
  Stream<QuerySnapshot> streamDriverLocation(String driverId) {
    return _db
        .collection('driver_locations')
        .where('driverId', isEqualTo: driverId)
        .snapshots();
  }

  /// Streams real-time updates for all drivers.
  Stream<QuerySnapshot> streamAllDriverLocations() {
    return _db.collection('driver_locations').snapshots();
  }

  /// Retrieves the latest location snapshot for a specific driver.
  Future<DriverLocationModel?> getLatestDriverLocation(String driverId) async {
    try {
      final doc = await _db.collection('driver_locations').doc(driverId).get();
      if (!doc.exists) return null;
      return DriverLocationModel.fromFirestore(doc);
    } catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        message: 'Failed to retrieve driver location: ${e.toString()}',
      );
    }
  }

  /// Sets a driver status to offline.
  Future<void> setDriverOffline(String driverId) async {
    try {
      await _db.collection('driver_locations').doc(driverId).update({
        'isOnline': false,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        message: 'Failed to set driver offline: ${e.toString()}',
      );
    }
  }

  /// Deletes a driver location document.
  Future<void> deleteDriverLocation(String driverId) async {
    try {
      await _db.collection('driver_locations').doc(driverId).delete();
    } catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        message: 'Failed to delete driver location: ${e.toString()}',
      );
    }
  }
}
