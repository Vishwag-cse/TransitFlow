import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

class UserService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> add(UserModel user) async {
    await _db.collection('users').doc(user.uid.isEmpty ? null : user.uid).set(user.toFirestore());
  }

  Future<void> update(UserModel user) async {
    await _db.collection('users').doc(user.uid).update(user.toFirestore());
  }

  Future<void> delete(String uid) async {
    await _db.collection('users').doc(uid).delete();
  }

  Future<UserModel?> get(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return UserModel.fromFirestore(doc);
  }

  Stream<List<UserModel>> stream() {
    return _db.collection('users').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => UserModel.fromFirestore(doc)).toList();
    });
  }

  Future<List<UserModel>> search(String query) async {
    final snapshot = await _db.collection('users').get();
    final lowercaseQuery = query.toLowerCase();
    return snapshot.docs
        .map((doc) => UserModel.fromFirestore(doc))
        .where((user) =>
            user.name.toLowerCase().contains(lowercaseQuery) ||
            user.email.toLowerCase().contains(lowercaseQuery) ||
            user.phone.toLowerCase().contains(lowercaseQuery) ||
            user.role.toLowerCase().contains(lowercaseQuery))
        .toList();
  }
}
