import '../models/user_model.dart';
import '../services/user_service.dart';

class UserRepository {
  final UserService _service = UserService();

  Future<void> addUser(UserModel user) => _service.add(user);
  Future<void> updateUser(UserModel user) => _service.update(user);
  Future<void> deleteUser(String uid) => _service.delete(uid);
  Future<UserModel?> getUser(String uid) => _service.get(uid);
  Stream<List<UserModel>> streamUsers() => _service.stream();
  Future<List<UserModel>> searchUsers(String query) => _service.search(query);
}
