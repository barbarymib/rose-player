import 'dart:convert';
import 'package:rose_player/core/services/storage_service.dart';
import 'package:rose_player/data/models/user_model.dart';
import 'package:rose_player/domain/repositories/user_repository.dart';

class UserRepositoryImpl implements UserRepository {
  final StorageService storageService;
  
  UserRepositoryImpl({
    required this.storageService,
  });
  
  @override
  Future<UserModel?> getUser() async {
    try {
      final userData = await storageService.getString('current_user');
      if (userData == null) return null;
      
      final Map<String, dynamic> userMap = json.decode(userData);
      return UserModel.fromJson(userMap);
    } catch (e) {
      return null;
    }
  }
  
  @override
  Future<void> saveUser(UserModel user) async {
    try {
      final userJson = json.encode(user.toJson());
      await storageService.setString('current_user', userJson);
    } catch (e) {
      rethrow;
    }
  }
  
  @override
  Future<void> deleteUser() async {
    try {
      await storageService.remove('current_user');
    } catch (e) {
      rethrow;
    }
  }
  
  @override
  Future<bool> hasUser() async {
    try {
      final userData = await storageService.getString('current_user');
      return userData != null;
    } catch (e) {
      return false;
    }
  }
  
  @override
  Future<Map<String, dynamic>?> getUserPreferences() async {
    try {
      final preferencesData = await storageService.getString('user_preferences');
      if (preferencesData == null) return {};
      
      return json.decode(preferencesData);
    } catch (e) {
      return {};
    }
  }
  
  @override
  Future<void> saveUserPreferences(Map<String, dynamic> preferences) async {
    try {
      final preferencesJson = json.encode(preferences);
      await storageService.setString('user_preferences', preferencesJson);
    } catch (e) {
      rethrow;
    }
  }
  
  @override
  Future<void> updateUserPreferences(Map<String, dynamic> preferences) async {
    try {
      final currentPreferences = await getUserPreferences() ?? {};
      final updatedPreferences = Map<String, dynamic>.from(currentPreferences)..addAll(preferences);
      await saveUserPreferences(updatedPreferences);
    } catch (e) {
      rethrow;
    }
  }
}