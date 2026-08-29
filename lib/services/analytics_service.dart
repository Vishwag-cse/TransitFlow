import 'package:cloud_firestore/cloud_firestore.dart';

class AnalyticsService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<int> getTotalBuses() {
    return _db.collection('buses').snapshots().map((snap) => snap.docs.length);
  }

  Stream<int> getRunningBuses() {
    return _db.collection('buses').snapshots().map((snap) {
      return snap.docs.where((doc) {
        final data = doc.data();
        return data['status'] == 'On Route';
      }).length;
    });
  }

  Stream<int> getDelayedBuses() {
    return _db.collection('buses').snapshots().map((snap) {
      return snap.docs.where((doc) {
        final data = doc.data();
        return data['status'] == 'Delayed';
      }).length;
    });
  }

  Stream<int> getInactiveBuses() {
    return _db.collection('buses').snapshots().map((snap) {
      return snap.docs.where((doc) {
        final data = doc.data();
        final status = data['status'] as String? ?? '';
        return status == 'Inactive' || status == 'Maintenance' || status == 'Stopped';
      }).length;
    });
  }

  Stream<int> getTotalDrivers() {
    return _db.collection('drivers').snapshots().map((snap) => snap.docs.length);
  }

  Stream<int> getTotalStudents() {
    return _db.collection('students').snapshots().map((snap) => snap.docs.length);
  }

  Stream<int> getTotalRoutes() {
    return _db.collection('routes').snapshots().map((snap) => snap.docs.length);
  }

  Stream<double> getFuelConsumed() {
    return _db.collection('fuelLogs').snapshots().map((snap) {
      double sum = 0.0;
      for (var doc in snap.docs) {
        final data = doc.data();
        final litresVal = data['litres'];
        if (litresVal is num) {
          sum += litresVal.toDouble();
        } else if (litresVal is String) {
          final cleaned = litresVal.replaceAll(RegExp(r'[^0-9.]'), '');
          sum += double.tryParse(cleaned) ?? 0.0;
        }
      }
      return sum;
    });
  }

  Stream<int> getTripsToday() {
    return _db.collection('trip_history').snapshots().map((snap) {
      int count = 0;
      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);
      final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
      for (var doc in snap.docs) {
        final data = doc.data();
        DateTime? tripDate;
        if (data['createdAt'] is Timestamp) {
          tripDate = (data['createdAt'] as Timestamp).toDate();
        } else if (data['date'] is String) {
          tripDate = DateTime.tryParse(data['date'] as String);
        } else if (data['timestamp'] is Timestamp) {
          tripDate = (data['timestamp'] as Timestamp).toDate();
        }
        if (tripDate != null && tripDate.isAfter(todayStart) && tripDate.isBefore(todayEnd)) {
          count++;
        }
      }
      return count;
    });
  }

  Stream<int> getStudentsCarried() {
    return _db.collection('trip_history').snapshots().map((snap) {
      int sum = 0;
      for (var doc in snap.docs) {
        final data = doc.data();
        final status = data['status'] as String? ?? '';
        if (status == 'Completed') {
          final passengers = data['passengerCount'] ?? data['passengers'];
          if (passengers is num) {
            sum += passengers.toInt();
          } else if (passengers is String) {
            sum += int.tryParse(passengers) ?? 0;
          }
        }
      }
      return sum;
    });
  }
}
