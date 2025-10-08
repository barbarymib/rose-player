import 'dart:convert';
import 'package:rose_player/core/services/storage_service.dart';
import 'package:rose_player/data/models/user_model.dart';

abstract class UserLocalDataSource {
  Future<UserModel?> getUser();
  Future<void> saveUser(UserModel user);
  Future<void> deleteUser();
  Future<bool> hasUser();
  Future<Map<String, dynamic>?> getUserPreferences();
  Future<void> saveUserPreferences(Map<String, dynamic> preferences);
  Future<void> updateUserPreferences(Map<String, dynamic> preferences);
}

class UserLocalDataSourceImpl implements UserLocalDataSource {
  final StorageService storageService;
  
  static const String _userKey = 'current_user';
  static const String _userPreferencesKey = 'user_preferences';
  
  UserLocalDataSourceImpl({
    required this.storageService,
  });
  
  @override
  Future<UserModel?> getUser() async {
    try {
      final userData = await storageService.getString(_userKey);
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
      await storageService.setString(_userKey, userJson);
    } catch (e) {
      rethrow;
    }
  }
  
  @override
  Future<void> deleteUser() async {
    try {
      await storageService.remove(_userKey);
    } catch (e) {
      rethrow;
    }
  }
  
  @override
  Future<bool> hasUser() async {
    try {
      final userData = await storageService.getString(_userKey);
      return userData != null;
    } catch (e) {
      return false;
    }
  }
  
  @override
  Future<Map<String, dynamic>?> getUserPreferences() async {
    try {
      final preferencesData = await storageService.getString(_userPreferencesKey);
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
      await storageService.setString(_userPreferencesKey, preferencesJson);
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