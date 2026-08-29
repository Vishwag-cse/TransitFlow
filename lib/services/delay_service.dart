import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/delay_model.dart';

class DelayService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> add(DelayModel delay) async {
    final docRef = _db.collection('delay_reports').doc();
    final delayWithId = delay.copyWith(delayId: docRef.id);
    await docRef.set(delayWithId.toFirestore());

    // Sync with delay_notifications
    final eta = (delayWithId.reportedAt ?? DateTime.now())
        .add(Duration(minutes: delayWithId.delayMinutes));
    await _db.collection('delay_notifications').doc(docRef.id).set({
      'notificationId': docRef.id,
      'busId': delayWithId.busNumber,
      'driverId': delayWithId.driverId,
      'routeId': delayWithId.routeName,
      'delayMinutes': delayWithId.delayMinutes,
      'reason': delayWithId.reason,
      'expectedArrivalTime': Timestamp.fromDate(eta),
      'createdAt': delayWithId.reportedAt != null
          ? Timestamp.fromDate(delayWithId.reportedAt!)
          : FieldValue.serverTimestamp(),
      'status': delayWithId.status,
    });
  }

  Future<void> update(DelayModel delay) async {
    await _db
        .collection('delay_reports')
        .doc(delay.delayId)
        .update(delay.toFirestore());

    // Sync with delay_notifications
    final eta = (delay.reportedAt ?? DateTime.now())
        .add(Duration(minutes: delay.delayMinutes));
    await _db.collection('delay_notifications').doc(delay.delayId).set({
      'notificationId': delay.delayId,
      'busId': delay.busNumber,
      'driverId': delay.driverId,
      'routeId': delay.routeName,
      'delayMinutes': delay.delayMinutes,
      'reason': delay.reason,
      'expectedArrivalTime': Timestamp.fromDate(eta),
      'createdAt': delay.reportedAt != null
          ? Timestamp.fromDate(delay.reportedAt!)
          : FieldValue.serverTimestamp(),
      'status': delay.status,
    }, SetOptions(merge: true));
  }

  Future<void> delete(String delayId) async {
    await _db.collection('delay_reports').doc(delayId).delete();
    await _db.collection('delay_notifications').doc(delayId).delete();
  }

  Stream<List<DelayModel>> stream() {
    return _db
        .collection('delay_reports')
        .orderBy('reportedAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => DelayModel.fromFirestore(doc)).toList();
    });
  }
}
