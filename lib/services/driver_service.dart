import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/driver_model.dart';

class DriverService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> add(DriverModel driver) async {
    // Prevent duplicate License Numbers
    if (driver.licenseNumber.isNotEmpty && driver.licenseNumber != 'Unassigned') {
      final query = await _db
          .collection('drivers')
          .where('licenseNumber', isEqualTo: driver.licenseNumber)
          .get();
      if (query.docs.isNotEmpty) {
        throw FirebaseException(
          plugin: 'cloud_firestore',
          message: 'License Number ${driver.licenseNumber} is already assigned to another driver.',
        );
      }
    }

    await _db.collection('drivers').doc(driver.driverId.isEmpty ? null : driver.driverId).set(driver.toFirestore());
  }

  Future<void> update(DriverModel driver) async {
    // Prevent duplicate License Numbers on other documents
    if (driver.licenseNumber.isNotEmpty && driver.licenseNumber != 'Unassigned') {
      final query = await _db
          .collection('drivers')
          .where('licenseNumber', isEqualTo: driver.licenseNumber)
          .get();
      for (var doc in query.docs) {
        if (doc.id != driver.driverId) {
          throw FirebaseException(
            plugin: 'cloud_firestore',
            message: 'License Number ${driver.licenseNumber} already exists on another driver.',
          );
        }
      }
    }

    await _db.collection('drivers').doc(driver.driverId).update(driver.toFirestore());
  }

  Future<void> delete(String driverId) async {
    await _db.collection('drivers').doc(driverId).delete();
  }

  Future<DriverModel?> get(String driverId) async {
    final doc = await _db.collection('drivers').doc(driverId).get();
    if (!doc.exists) return null;
    return DriverModel.fromFirestore(doc);
  }

  Stream<List<DriverModel>> stream() {
    return _db.collection('drivers').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => DriverModel.fromFirestore(doc)).toList();
    });
  }

  Future<List<DriverModel>> search(String query) async {
    final snapshot = await _db.collection('drivers').get();
    final lowercaseQuery = query.toLowerCase();
    return snapshot.docs
        .map((doc) => DriverModel.fromFirestore(doc))
        .where((driver) =>
            driver.name.toLowerCase().contains(lowercaseQuery) ||
            driver.email.toLowerCase().contains(lowercaseQuery) ||
            driver.phone.toLowerCase().contains(lowercaseQuery) ||
            driver.licenseNumber.toLowerCase().contains(lowercaseQuery) ||
            driver.assignedBus.toLowerCase().contains(lowercaseQuery))
        .toList();
  }
}
