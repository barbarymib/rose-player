import 'package:rose_player/data/models/user_model.dart';

abstract class UserRepository {
  Future<UserModel?> getUser();
  Future<void> saveUser(UserModel user);
  Future<void> deleteUser();
  Future<bool> hasUser();
  Future<Map<String, dynamic>?> getUserPreferences();
  Future<void> saveUserPreferences(Map<String, dynamic> preferences);
  Future<void> updateUserPreferences(Map<String, dynamic> preferences);
}