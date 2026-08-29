import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/bus_model.dart';

class BusService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> add(BusModel bus) async {
    // Prevent duplicate bus numbers
    final query = await _db
        .collection('buses')
        .where('busNumber', isEqualTo: bus.busNumber)
        .get();
    if (query.docs.isNotEmpty) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        message: 'Bus Already Exists',
      );
    }

    // Prevent duplicate registration numbers
    final regQuery = await _db
        .collection('buses')
        .where('registrationNumber', isEqualTo: bus.registrationNumber)
        .get();
    if (regQuery.docs.isNotEmpty) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        message: 'Bus Already Exists',
      );
    }

    await _db.collection('buses').doc(bus.busId.isEmpty ? null : bus.busId).set(bus.toFirestore());
  }

  Future<void> update(BusModel bus) async {
    // Prevent duplicate bus numbers on other documents
    final query = await _db
        .collection('buses')
        .where('busNumber', isEqualTo: bus.busNumber)
        .get();
    for (var doc in query.docs) {
      if (doc.id != bus.busId) {
        throw FirebaseException(
          plugin: 'cloud_firestore',
          message: 'Bus Already Exists',
        );
      }
    }

    // Prevent duplicate registration numbers on other documents
    final regQuery = await _db
        .collection('buses')
        .where('registrationNumber', isEqualTo: bus.registrationNumber)
        .get();
    for (var doc in regQuery.docs) {
      if (doc.id != bus.busId) {
        throw FirebaseException(
          plugin: 'cloud_firestore',
          message: 'Bus Already Exists',
        );
      }
    }

    await _db.collection('buses').doc(bus.busId).update(bus.toFirestore());
  }



  Future<void> delete(String busId) async {
    await _db.collection('buses').doc(busId).delete();
  }

  Future<BusModel?> get(String busId) async {
    final doc = await _db.collection('buses').doc(busId).get();
    if (!doc.exists) return null;
    return BusModel.fromFirestore(doc);
  }

  Stream<List<BusModel>> stream() {
    return _db.collection('buses').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => BusModel.fromFirestore(doc)).toList();
    });
  }

  Future<List<BusModel>> search(String query) async {
    final snapshot = await _db.collection('buses').get();
    final lowercaseQuery = query.toLowerCase();
    return snapshot.docs
        .map((doc) => BusModel.fromFirestore(doc))
        .where((bus) =>
            bus.busNumber.toLowerCase().contains(lowercaseQuery) ||
            bus.busName.toLowerCase().contains(lowercaseQuery) ||
            bus.registrationNumber.toLowerCase().contains(lowercaseQuery) ||
            bus.driverId.toLowerCase().contains(lowercaseQuery) ||
            bus.routeId.toLowerCase().contains(lowercaseQuery))
        .toList();
  }
}
