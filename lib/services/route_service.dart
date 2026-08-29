import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/route_model.dart';

class RouteService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> add(RouteModel route) async {
    await _db.collection('routes').doc(route.routeId.isEmpty ? null : route.routeId).set(route.toFirestore());
  }

  Future<void> update(RouteModel route) async {
    await _db.collection('routes').doc(route.routeId).update(route.toFirestore());
  }

  Future<void> delete(String routeId) async {
    await _db.collection('routes').doc(routeId).delete();
  }

  Future<RouteModel?> get(String routeId) async {
    final doc = await _db.collection('routes').doc(routeId).get();
    if (!doc.exists) return null;
    return RouteModel.fromFirestore(doc);
  }

  Stream<List<RouteModel>> stream() {
    return _db.collection('routes').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => RouteModel.fromFirestore(doc)).toList();
    });
  }

  Future<List<RouteModel>> search(String query) async {
    final snapshot = await _db.collection('routes').get();
    final lowercaseQuery = query.toLowerCase();
    return snapshot.docs
        .map((doc) => RouteModel.fromFirestore(doc))
        .where((route) =>
            route.routeName.toLowerCase().contains(lowercaseQuery) ||
            route.startPoint.toLowerCase().contains(lowercaseQuery) ||
            route.endPoint.toLowerCase().contains(lowercaseQuery) ||
            route.assignedBus.toLowerCase().contains(lowercaseQuery) ||
            route.stops.any((stop) => stop.toLowerCase().contains(lowercaseQuery)))
        .toList();
  }
}
