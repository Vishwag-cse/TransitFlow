import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/assignment_model.dart';

/// Service class handling Firestore CRUD and transaction validation for Bus Assignments.
class AssignmentService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Assigns a bus to a driver with real-time transaction validations.
  /// Throws [FirebaseException] if driver or bus already has an active assignment.
  Future<void> assignBus(AssignmentModel assignment) async {
    try {
      await _db.runTransaction((transaction) async {
        // 1. Check if driver is already assigned to another active bus
        final driverQuery = await _db
            .collection('bus_assignments')
            .where('driverId', isEqualTo: assignment.driverId)
            .where('status', isEqualTo: 'Active')
            .get();

        if (driverQuery.docs.isNotEmpty) {
          throw FirebaseException(
            plugin: 'cloud_firestore',
            message: 'Driver is already assigned to an active bus.',
          );
        }

        // 2. Check if bus is already assigned to another active driver
        final busQuery = await _db
            .collection('bus_assignments')
            .where('busId', isEqualTo: assignment.busId)
            .where('status', isEqualTo: 'Active')
            .get();

        if (busQuery.docs.isNotEmpty) {
          throw FirebaseException(
            plugin: 'cloud_firestore',
            message: 'Bus is already assigned to an active driver.',
          );
        }

        // 3. Create document with unique auto-generated ID
        final docRef = _db.collection('bus_assignments').doc();
        final newAssignment = assignment.copyWith(assignmentId: docRef.id);

        transaction.set(docRef, newAssignment.toFirestore());
      });
    } catch (e) {
      if (e is FirebaseException) rethrow;
      throw FirebaseException(
        plugin: 'cloud_firestore',
        message: 'Failed to assign bus: ${e.toString()}',
      );
    }
  }

  /// Updates an assignment's details or status.
  /// Throws [FirebaseException] if the update violates active assignment exclusivity constraint.
  Future<void> updateAssignment(AssignmentModel assignment) async {
    try {
      await _db.runTransaction((transaction) async {
        if (assignment.status == 'Active') {
          // 1. Check if driver has another active bus assignment
          final driverQuery = await _db
              .collection('bus_assignments')
              .where('driverId', isEqualTo: assignment.driverId)
              .where('status', isEqualTo: 'Active')
              .get();

          for (var doc in driverQuery.docs) {
            if (doc.id != assignment.assignmentId) {
              throw FirebaseException(
                plugin: 'cloud_firestore',
                message: 'Driver is already assigned to an active bus.',
              );
            }
          }

          // 2. Check if bus has another active driver assignment
          final busQuery = await _db
              .collection('bus_assignments')
              .where('busId', isEqualTo: assignment.busId)
              .where('status', isEqualTo: 'Active')
              .get();

          for (var doc in busQuery.docs) {
            if (doc.id != assignment.assignmentId) {
              throw FirebaseException(
                plugin: 'cloud_firestore',
                message: 'Bus is already assigned to an active driver.',
              );
            }
          }
        }

        final docRef = _db.collection('bus_assignments').doc(assignment.assignmentId);
        transaction.update(docRef, assignment.toFirestore());
      });
    } catch (e) {
      if (e is FirebaseException) rethrow;
      throw FirebaseException(
        plugin: 'cloud_firestore',
        message: 'Failed to update assignment: ${e.toString()}',
      );
    }
  }

  /// Deletes a bus assignment from the collection.
  Future<void> deleteAssignment(String assignmentId) async {
    try {
      await _db.collection('bus_assignments').doc(assignmentId).delete();
    } catch (e) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        message: 'Failed to delete assignment: ${e.toString()}',
      );
    }
  }

  /// Returns a stream of all assignments in the collection for real-time UI synchronization.
  Stream<QuerySnapshot> getAssignments() {
    return _db.collection('bus_assignments').orderBy('assignedDate', descending: true).snapshots();
  }

  /// Returns a real-time stream of assignments specific to a driver.
  Stream<QuerySnapshot> getAssignmentsByDriver(String driverId) {
    return _db
        .collection('bus_assignments')
        .where('driverId', isEqualTo: driverId)
        .snapshots();
  }

  /// Returns a real-time stream of assignments specific to a bus.
  Stream<QuerySnapshot> getAssignmentByBus(String busId) {
    return _db
        .collection('bus_assignments')
        .where('busId', isEqualTo: busId)
        .snapshots();
  }
}
