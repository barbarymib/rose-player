import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../logging/logger.dart';
import '../performance/performance_manager.dart';
import '../settings/settings_manager.dart';
import '../cache/cache_manager.dart';
import '../app_manager.dart';

/// User manager for Rose Player
class UserManager {
  static final UserManager _instance = UserManager._internal();
  factory UserManager() => _instance;
  UserManager._internal();

  final Logger _logger = Logger();
  final PerformanceManager _performanceManager = PerformanceManager();
  final SettingsManager _settingsManager = SettingsManager();
  final CacheManager _cacheManager = CacheManager();
  final AppManager _appManager = AppManager();
  
  final StreamController<UserEvent> _eventController = StreamController<UserEvent>.broadcast();
  
  User? _currentUser;
  String? _sessionToken;
  DateTime? _sessionExpiry;
  bool _isInitialized = false;
  
  final String _userApiBaseUrl = 'https://api.roseplayer.com/users';
  final Duration _sessionTimeout = const Duration(hours: 24);
  final int _maxFailedAttempts = 5;
  final Duration _lockoutDuration = const Duration(minutes: 15);

  Stream<UserEvent> get eventStream => _eventController.stream;
  User? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null && _sessionToken != null && !_isSessionExpired();
  bool get isInitialized => _isInitialized;

  /// Initialize the user manager
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      await _loadUserSession();
      await _validateCurrentSession();
      
      _isInitialized = true;
      _logger.info('UserManager initialized successfully');
      _emitEvent(UserEvent.initialized());
    } catch (e, stackTrace) {
      _logger.error('Failed to initialize UserManager', error: e, stackTrace: stackTrace);
    }
  }

  /// Load user session from storage
  Future<void> _loadUserSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      final userData = prefs.getString('current_user');
      final sessionToken = prefs.getString('session_token');
      final sessionExpiry = prefs.getString('session_expiry');
      
      if (userData != null && sessionToken != null) {
        final user = User.fromJson(jsonDecode(userData));
        final expiry = DateTime.tryParse(sessionExpiry ?? '');
        
        if (expiry != null && expiry.isAfter(DateTime.now())) {
          _currentUser = user;
          _sessionToken = sessionToken;
          _sessionExpiry = expiry;
          
          _logger.info('User session loaded: ${user.email}');
        } else {
          await _clearUserSession();
        }
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to load user session', error: e, stackTrace: stackTrace);
    }
  }

  /// Save user session to storage
  Future<void> _saveUserSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      if (_currentUser != null && _sessionToken != null) {
        await prefs.setString('current_user', jsonEncode(_currentUser!.toJson()));
        await prefs.setString('session_token', _sessionToken!);
        await prefs.setString('session_expiry', _sessionExpiry!.toIso8601String());
      } else {
        await _clearUserSession();
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to save user session', error: e, stackTrace: stackTrace);
    }
  }

  /// Clear user session from storage
  Future<void> _clearUserSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      await prefs.remove('current_user');
      await prefs.remove('session_token');
      await prefs.remove('session_expiry');
      
      _currentUser = null;
      _sessionToken = null;
      _sessionExpiry = null;
      
      _logger.info('User session cleared');
    } catch (e, stackTrace) {
      _logger.error('Failed to clear user session', error: e, stackTrace: stackTrace);
    }
  }

  /// Validate current session
  Future<void> _validateCurrentSession() async {
    if (!isLoggedIn) return;

    try {
      final response = await http.get(
        Uri.parse('$_userApiBaseUrl/session/validate'),
        headers: {
          'Authorization': 'Bearer $_sessionToken',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 30));
      
      if (response.statusCode != 200) {
        await logout();
        _logger.warning('Session validation failed, user logged out');
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to validate session', error: e, stackTrace: stackTrace);
    }
  }

  /// Check if session is expired
  bool _isSessionExpired() {
    return _sessionExpiry == null || DateTime.now().isAfter(_sessionExpiry!);
  }

  /// Update session expiry
  void _updateSessionExpiry() {
    _sessionExpiry = DateTime.now().add(_sessionTimeout);
  }

  /// Register new user
  Future<UserRegistrationResult> register({
    required String email,
    required String password,
    required String username,
    String? firstName,
    String? lastName,
    DateTime? dateOfBirth,
    String? country,
    String? language,
  }) async {
    try {
      updateActivity(); // Update app activity
      
      // Validate input
      if (!_isValidEmail(email)) {
        return UserRegistrationResult.error('Invalid email address');
      }
      
      if (!_isValidPassword(password)) {
        return UserRegistrationResult.error('Password must be at least 8 characters with mixed case and numbers');
      }
      
      if (!_isValidUsername(username)) {
        return UserRegistrationResult.error('Username must be 3-20 characters, alphanumeric only');
      }
      
      // Check if email already exists
      if (await _isEmailExists(email)) {
        return UserRegistrationResult.error('Email already registered');
      }
      
      // Check if username already exists
      if (await _isUsernameExists(username)) {
        return UserRegistrationResult.error('Username already taken');
      }
      
      // Create user
      final userData = {
        'email': email,
        'password': password,
        'username': username,
        'first_name': firstName,
        'last_name': lastName,
        'date_of_birth': dateOfBirth?.toIso8601String(),
        'country': country,
        'language': language ?? 'en',
        'device_info': await _getDeviceInfo(),
        'app_version': _appManager.appVersion,
      };
      
      final response = await http.post(
        Uri.parse('$_userApiBaseUrl/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(userData),
      ).timeout(const Duration(seconds: 30));
      
      if (response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final user = User.fromJson(data['user']);
        final sessionToken = data['session_token'];
        
        _currentUser = user;
        _sessionToken = sessionToken;
        _updateSessionExpiry();
        
        await _saveUserSession();
        
        _logger.info('User registered successfully: ${user.email}');
        _emitEvent(UserEvent.userRegistered(user));
        
        return UserRegistrationResult.success(user);
      } else {
        final errorData = jsonDecode(response.body);
        return UserRegistrationResult.error(errorData['error'] ?? 'Registration failed');
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to register user', error: e, stackTrace: stackTrace);
      return UserRegistrationResult.error('Registration failed. Please try again.');
    }
  }

  /// Login user
  Future<UserLoginResult> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    try {
      updateActivity(); // Update app activity
      
      // Validate input
      if (!_isValidEmail(email)) {
        return UserLoginResult.error('Invalid email address');
      }
      
      if (password.isEmpty) {
        return UserLoginResult.error('Password is required');
      }
      
      // Check for lockout
      final lockoutInfo = await _getLockoutInfo(email);
      if (lockoutInfo.isLockedOut) {
        return UserLoginResult.error('Account locked. Please try again in ${lockoutInfo.timeRemaining.inMinutes} minutes.');
      }
      
      // Attempt login
      final loginData = {
        'email': email,
        'password': password,
        'device_info': await _getDeviceInfo(),
        'app_version': _appManager.appVersion,
      };
      
      final response = await http.post(
        Uri.parse('$_userApiBaseUrl/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(loginData),
      ).timeout(const Duration(seconds: 30));
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final user = User.fromJson(data['user']);
        final sessionToken = data['session_token'];
        
        _currentUser = user;
        _sessionToken = sessionToken;
        _updateSessionExpiry();
        
        await _saveUserSession();
        await _clearFailedAttempts(email);
        
        _logger.info('User logged in successfully: ${user.email}');
        _emitEvent(UserEvent.userLoggedIn(user));
        
        return UserLoginResult.success(user);
      } else {
        await _recordFailedAttempt(email);
        
        final errorData = jsonDecode(response.body);
        return UserLoginResult.error(errorData['error'] ?? 'Login failed');
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to login user', error: e, stackTrace: stackTrace);
      return UserLoginResult.error('Login failed. Please try again.');
    }
  }

  /// Logout user
  Future<void> logout() async {
    try {
      if (_currentUser != null && _sessionToken != null) {
        await http.post(
          Uri.parse('$_userApiBaseUrl/logout'),
          headers: {
            'Authorization': 'Bearer $_sessionToken',
            'Content-Type': 'application/json',
          },
        ).timeout(const Duration(seconds: 10));
      }
      
      await _clearUserSession();
      
      _logger.info('User logged out');
      _emitEvent(UserEvent.userLoggedOut());
    } catch (e, stackTrace) {
      _logger.error('Failed to logout user', error: e, stackTrace: stackTrace);
    }
  }

  /// Update user profile
  Future<UserProfileUpdateResult> updateProfile({
    String? firstName,
    String? lastName,
    String? username,
    String? country,
    String? language,
    DateTime? dateOfBirth,
    String? bio,
    String? avatarUrl,
  }) async {
    if (!isLoggedIn) {
      return UserProfileUpdateResult.error('User not logged in');
    }

    try {
      updateActivity(); // Update app activity
      
      // Validate username if provided
      if (username != null && !_isValidUsername(username)) {
        return UserProfileUpdateResult.error('Username must be 3-20 characters, alphanumeric only');
      }
      
      // Check if username already exists
      if (username != null && username != _currentUser!.username) {
        if (await _isUsernameExists(username)) {
          return UserProfileUpdateResult.error('Username already taken');
        }
      }
      
      final updateData = {
        if (firstName != null) 'first_name': firstName,
        if (lastName != null) 'last_name': lastName,
        if (username != null) 'username': username,
        if (country != null) 'country': country,
        if (language != null) 'language': language,
        if (dateOfBirth != null) 'date_of_birth': dateOfBirth.toIso8601String(),
        if (bio != null) 'bio': bio,
        if (avatarUrl != null) 'avatar_url': avatarUrl,
      };
      
      final response = await http.patch(
        Uri.parse('$_userApiBaseUrl/profile'),
        headers: {
          'Authorization': 'Bearer $_sessionToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(updateData),
      ).timeout(const Duration(seconds: 30));
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final updatedUser = User.fromJson(data['user']);
        
        _currentUser = updatedUser;
        await _saveUserSession();
        
        _logger.info('User profile updated: ${updatedUser.email}');
        _emitEvent(UserEvent.userProfileUpdated(updatedUser));
        
        return UserProfileUpdateResult.success(updatedUser);
      } else {
        final errorData = jsonDecode(response.body);
        return UserProfileUpdateResult.error(errorData['error'] ?? 'Profile update failed');
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to update user profile', error: e, stackTrace: stackTrace);
      return UserProfileUpdateResult.error('Profile update failed. Please try again.');
    }
  }

  /// Change user password
  Future<UserPasswordChangeResult> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (!isLoggedIn) {
      return UserPasswordChangeResult.error('User not logged in');
    }

    try {
      updateActivity(); // Update app activity
      
      // Validate new password
      if (!_isValidPassword(newPassword)) {
        return UserPasswordChangeResult.error('Password must be at least 8 characters with mixed case and numbers');
      }
      
      if (currentPassword == newPassword) {
        return UserPasswordChangeResult.error('New password must be different from current password');
      }
      
      final passwordData = {
        'current_password': currentPassword,
        'new_password': newPassword,
      };
      
      final response = await http.patch(
        Uri.parse('$_userApiBaseUrl/password'),
        headers: {
          'Authorization': 'Bearer $_sessionToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(passwordData),
      ).timeout(const Duration(seconds: 30));
      
      if (response.statusCode == 200) {
        _logger.info('User password changed successfully: ${_currentUser!.email}');
        _emitEvent(UserEvent.userPasswordChanged());
        
        return UserPasswordChangeResult.success();
      } else {
        final errorData = jsonDecode(response.body);
        return UserPasswordChangeResult.error(errorData['error'] ?? 'Password change failed');
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to change user password', error: e, stackTrace: stackTrace);
      return UserPasswordChangeResult.error('Password change failed. Please try again.');
    }
  }

  /// Reset user password
  Future<UserPasswordResetResult> resetPassword({
    required String email,
  }) async {
    try {
      updateActivity(); // Update app activity
      
      // Validate email
      if (!_isValidEmail(email)) {
        return UserPasswordResetResult.error('Invalid email address');
      }
      
      final resetData = {
        'email': email,
        'device_info': await _getDeviceInfo(),
      };
      
      final response = await http.post(
        Uri.parse('$_userApiBaseUrl/password/reset'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(resetData),
      ).timeout(const Duration(seconds: 30));
      
      if (response.statusCode == 200) {
        _logger.info('Password reset requested for: $email');
        _emitEvent(UserEvent.userPasswordResetRequested(email));
        
        return UserPasswordResetResult.success();
      } else {
        final errorData = jsonDecode(response.body);
        return UserPasswordResetResult.error(errorData['error'] ?? 'Password reset failed');
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to reset user password', error: e, stackTrace: stackTrace);
      return UserPasswordResetResult.error('Password reset failed. Please try again.');
    }
  }

  /// Get user preferences
  Future<UserPreferences?> getUserPreferences() async {
    if (!isLoggedIn) return null;

    try {
      final response = await http.get(
        Uri.parse('$_userApiBaseUrl/preferences'),
        headers: {
          'Authorization': 'Bearer $_sessionToken',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 30));
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return UserPreferences.fromJson(data['preferences']);
      } else {
        _logger.warning('Failed to get user preferences: ${response.statusCode}');
        return null;
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to get user preferences', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  /// Update user preferences
  Future<bool> updateUserPreferences(UserPreferences preferences) async {
    if (!isLoggedIn) return false;

    try {
      updateActivity(); // Update app activity
      
      final response = await http.patch(
        Uri.parse('$_userApiBaseUrl/preferences'),
        headers: {
          'Authorization': 'Bearer $_sessionToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(preferences.toJson()),
      ).timeout(const Duration(seconds: 30));
      
      if (response.statusCode == 200) {
        _logger.info('User preferences updated: ${_currentUser!.email}');
        _emitEvent(UserEvent.userPreferencesUpdated(preferences));
        return true;
      } else {
        _logger.warning('Failed to update user preferences: ${response.statusCode}');
        return false;
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to update user preferences', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// Get user watch history
  Future<List<WatchHistoryItem>> getWatchHistory({int? limit, int? offset}) async {
    if (!isLoggedIn) return [];

    try {
      final uri = Uri.parse('$_userApiBaseUrl/history').replace(
        queryParameters: {
          if (limit != null) 'limit': limit.toString(),
          if (offset != null) 'offset': offset.toString(),
        },
      );
      
      final response = await http.get(
        uri,
        headers: {
          'Authorization': 'Bearer $_sessionToken',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 30));
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<dynamic> historyList = data['history'] ?? [];
        
        return historyList.map((item) => WatchHistoryItem.fromJson(item)).toList();
      } else {
        _logger.warning('Failed to get watch history: ${response.statusCode}');
        return [];
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to get watch history', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// Add to watch history
  Future<bool> addToWatchHistory({
    required String contentId,
    required String contentTitle,
    required Duration watchDuration,
    required Duration totalDuration,
    double? progress,
    DateTime? watchedAt,
  }) async {
    if (!isLoggedIn) return false;

    try {
      updateActivity(); // Update app activity
      
      final historyData = {
        'content_id': contentId,
        'content_title': contentTitle,
        'watch_duration': watchDuration.inSeconds,
        'total_duration': totalDuration.inSeconds,
        'progress': progress ?? (watchDuration.inSeconds / totalDuration.inSeconds),
        'watched_at': (watchedAt ?? DateTime.now()).toIso8601String(),
      };
      
      final response = await http.post(
        Uri.parse('$_userApiBaseUrl/history'),
        headers: {
          'Authorization': 'Bearer $_sessionToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(historyData),
      ).timeout(const Duration(seconds: 30));
      
      if (response.statusCode == 201) {
        _logger.info('Added to watch history: $contentTitle');
        return true;
      } else {
        _logger.warning('Failed to add to watch history: ${response.statusCode}');
        return false;
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to add to watch history', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// Clear watch history
  Future<bool> clearWatchHistory() async {
    if (!isLoggedIn) return false;

    try {
      final response = await http.delete(
        Uri.parse('$_userApiBaseUrl/history'),
        headers: {
          'Authorization': 'Bearer $_sessionToken',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 30));
      
      if (response.statusCode == 200) {
        _logger.info('Watch history cleared: ${_currentUser!.email}');
        return true;
      } else {
        _logger.warning('Failed to clear watch history: ${response.statusCode}');
        return false;
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to clear watch history', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// Get user favorites
  Future<List<FavoriteItem>> getUserFavorites({int? limit, int? offset}) async {
    if (!isLoggedIn) return [];

    try {
      final uri = Uri.parse('$_userApiBaseUrl/favorites').replace(
        queryParameters: {
          if (limit != null) 'limit': limit.toString(),
          if (offset != null) 'offset': offset.toString(),
        },
      );
      
      final response = await http.get(
        uri,
        headers: {
          'Authorization': 'Bearer $_sessionToken',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 30));
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<dynamic> favoritesList = data['favorites'] ?? [];
        
        return favoritesList.map((item) => FavoriteItem.fromJson(item)).toList();
      } else {
        _logger.warning('Failed to get user favorites: ${response.statusCode}');
        return [];
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to get user favorites', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// Add to favorites
  Future<bool> addToFavorites({
    required String contentId,
    required String contentTitle,
    String? contentType,
    String? thumbnailUrl,
    DateTime? addedAt,
  }) async {
    if (!isLoggedIn) return false;

    try {
      updateActivity(); // Update app activity
      
      final favoriteData = {
        'content_id': contentId,
        'content_title': contentTitle,
        'content_type': contentType ?? 'video',
        'thumbnail_url': thumbnailUrl,
        'added_at': (addedAt ?? DateTime.now()).toIso8601String(),
      };
      
      final response = await http.post(
        Uri.parse('$_userApiBaseUrl/favorites'),
        headers: {
          'Authorization': 'Bearer $_sessionToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(favoriteData),
      ).timeout(const Duration(seconds: 30));
      
      if (response.statusCode == 201) {
        _logger.info('Added to favorites: $contentTitle');
        return true;
      } else {
        _logger.warning('Failed to add to favorites: ${response.statusCode}');
        return false;
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to add to favorites', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// Remove from favorites
  Future<bool> removeFromFavorites(String contentId) async {
    if (!isLoggedIn) return false;

    try {
      final response = await http.delete(
        Uri.parse('$_userApiBaseUrl/favorites/$contentId'),
        headers: {
          'Authorization': 'Bearer $_sessionToken',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 30));
      
      if (response.statusCode == 200) {
        _logger.info('Removed from favorites: $contentId');
        return true;
      } else {
        _logger.warning('Failed to remove from favorites: ${response.statusCode}');
        return false;
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to remove from favorites', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// Get user statistics
  Future<UserStatistics?> getUserStatistics() async {
    if (!isLoggedIn) return null;

    try {
      final response = await http.get(
        Uri.parse('$_userApiBaseUrl/statistics'),
        headers: {
          'Authorization': 'Bearer $_sessionToken',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 30));
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return UserStatistics.fromJson(data['statistics']);
      } else {
        _logger.warning('Failed to get user statistics: ${response.statusCode}');
        return null;
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to get user statistics', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  /// Delete user account
  Future<UserAccountDeletionResult> deleteAccount({
    required String password,
    required String reason,
  }) async {
    if (!isLoggedIn) {
      return UserAccountDeletionResult.error('User not logged in');
    }

    try {
      updateActivity(); // Update app activity
      
      final deletionData = {
        'password': password,
        'reason': reason,
        'device_info': await _getDeviceInfo(),
      };
      
      final response = await http.delete(
        Uri.parse('$_userApiBaseUrl/account'),
        headers: {
          'Authorization': 'Bearer $_sessionToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(deletionData),
      ).timeout(const Duration(seconds: 30));
      
      if (response.statusCode == 200) {
        await logout();
        
        _logger.info('User account deleted: ${_currentUser!.email}');
        _emitEvent(UserEvent.userAccountDeleted());
        
        return UserAccountDeletionResult.success();
      } else {
        final errorData = jsonDecode(response.body);
        return UserAccountDeletionResult.error(errorData['error'] ?? 'Account deletion failed');
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to delete user account', error: e, stackTrace: stackTrace);
      return UserAccountDeletionResult.error('Account deletion failed. Please try again.');
    }
  }

  /// Validate email format
  bool _isValidEmail(String email) {
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    return emailRegex.hasMatch(email);
  }

  /// Validate password strength
  bool _isValidPassword(String password) {
    if (password.length < 8) return false;
    if (!password.contains(RegExp(r'[A-Z]'))) return false;
    if (!password.contains(RegExp(r'[a-z]'))) return false;
    if (!password.contains(RegExp(r'[0-9]'))) return false;
    return true;
  }

  /// Validate username format
  bool _isValidUsername(String username) {
    final usernameRegex = RegExp(r'^[a-zA-Z0-9_]{3,20}$');
    return usernameRegex.hasMatch(username);
  }

  /// Check if email exists
  Future<bool> _isEmailExists(String email) async {
    try {
      final response = await http.get(
        Uri.parse('$_userApiBaseUrl/check-email').replace(
          queryParameters: {'email': email},
        ),
      ).timeout(const Duration(seconds: 10));
      
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Check if username exists
  Future<bool> _isUsernameExists(String username) async {
    try {
      final response = await http.get(
        Uri.parse('$_userApiBaseUrl/check-username').replace(
          queryParameters: {'username': username},
        ),
      ).timeout(const Duration(seconds: 10));
      
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Get device information
  Future<Map<String, dynamic>> _getDeviceInfo() async {
    return {
      'platform': 'flutter',
      'device_model': 'unknown',
      'os_version': 'unknown',
      'app_version': _appManager.appVersion,
      'timestamp': DateTime.now().toIso8601String(),
    };
  }

  /// Get lockout information
  Future<LockoutInfo> _getLockoutInfo(String email) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'login_attempts_$email';
      final lockoutKey = 'lockout_until_$email';
      
      final attempts = prefs.getInt(key) ?? 0;
      final lockoutUntil = prefs.getString(lockoutKey);
      
      if (lockoutUntil != null) {
        final lockoutTime = DateTime.parse(lockoutUntil);
        if (lockoutTime.isAfter(DateTime.now())) {
          return LockoutInfo(
            isLockedOut: true,
            failedAttempts: attempts,
            timeRemaining: lockoutTime.difference(DateTime.now()),
          );
        }
      }
      
      return LockoutInfo(
        isLockedOut: false,
        failedAttempts: attempts,
        timeRemaining: Duration.zero,
      );
    } catch (e) {
      return LockoutInfo(
        isLockedOut: false,
        failedAttempts: 0,
        timeRemaining: Duration.zero,
      );
    }
  }

  /// Record failed login attempt
  Future<void> _recordFailedAttempt(String email) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'login_attempts_$email';
      final lockoutKey = 'lockout_until_$email';
      
      final attempts = (prefs.getInt(key) ?? 0) + 1;
      await prefs.setInt(key, attempts);
      
      if (attempts >= _maxFailedAttempts) {
        final lockoutUntil = DateTime.now().add(_lockoutDuration);
        await prefs.setString(lockoutKey, lockoutUntil.toIso8601String());
      }
    } catch (e) {
      // Ignore errors
    }
  }

  /// Clear failed login attempts
  Future<void> _clearFailedAttempts(String email) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'login_attempts_$email';
      final lockoutKey = 'lockout_until_$email';
      
      await prefs.remove(key);
      await prefs.remove(lockoutKey);
    } catch (e) {
      // Ignore errors
    }
  }

  /// Update app activity
  void updateActivity() {
    _appManager.updateActivity();
  }

  /// Emit user event
  void _emitEvent(UserEvent event) {
    if (!_eventController.isClosed) {
      _eventController.add(event);
    }
  }

  /// Dispose the user manager
  Future<void> dispose() async {
    try {
      if (!_eventController.isClosed) {
        await _eventController.close();
      }
      
      _logger.info('UserManager disposed successfully');
    } catch (e, stackTrace) {
      _logger.error('Failed to dispose UserManager', error: e, stackTrace: stackTrace);
    }
  }
}

/// User model
class User {
  final String id;
  final String email;
  final String username;
  final String? firstName;
  final String? lastName;
  final String? country;
  final String? language;
  final DateTime? dateOfBirth;
  final String? bio;
  final String? avatarUrl;
  final UserStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? lastLoginAt;
  final bool isEmailVerified;
  final bool isPremium;
  final DateTime? premiumExpiry;
  final Map<String, dynamic>? metadata;

  User({
    required this.id,
    required this.email,
    required this.username,
    this.firstName,
    this.lastName,
    this.country,
    this.language,
    this.dateOfBirth,
    this.bio,
    this.avatarUrl,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.lastLoginAt,
    required this.isEmailVerified,
    required this.isPremium,
    this.premiumExpiry,
    this.metadata,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] ?? '',
      email: json['email'] ?? '',
      username: json['username'] ?? '',
      firstName: json['first_name'],
      lastName: json['last_name'],
      country: json['country'],
      language: json['language'],
      dateOfBirth: json['date_of_birth'] != null ? DateTime.parse(json['date_of_birth']) : null,
      bio: json['bio'],
      avatarUrl: json['avatar_url'],
      status: json['status'] != null ? UserStatus.values.firstWhere(
        (status) => status.name == json['status'],
        orElse: () => UserStatus.active,
      ) : UserStatus.active,
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at']) : DateTime.now(),
      updatedAt: json['updated_at'] != null ? DateTime.parse(json['updated_at']) : DateTime.now(),
      lastLoginAt: json['last_login_at'] != null ? DateTime.parse(json['last_login_at']) : null,
      isEmailVerified: json['is_email_verified'] ?? false,
      isPremium: json['is_premium'] ?? false,
      premiumExpiry: json['premium_expiry'] != null ? DateTime.parse(json['premium_expiry']) : null,
      metadata: json['metadata'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'username': username,
      'first_name': firstName,
      'last_name': lastName,
      'country': country,
      'language': language,
      'date_of_birth': dateOfBirth?.toIso8601String(),
      'bio': bio,
      'avatar_url': avatarUrl,
      'status': status.name,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'last_login_at': lastLoginAt?.toIso8601String(),
      'is_email_verified': isEmailVerified,
      'is_premium': isPremium,
      'premium_expiry': premiumExpiry?.toIso8601String(),
      'metadata': metadata,
    };
  }

  String get displayName {
    if (firstName != null && lastName != null) {
      return '$firstName $lastName';
    } else if (firstName != null) {
      return firstName!;
    } else {
      return username;
    }
  }

  bool get isPremiumActive {
    return isPremium && (premiumExpiry == null || premiumExpiry!.isAfter(DateTime.now()));
  }
}

/// User preferences
class UserPreferences {
  final String language;
  final String region;
  final String theme;
  final bool autoplay;
  final bool notifications;
  final bool downloadOnWifi;
  final String videoQuality;
  final String audioQuality;
  final bool subtitles;
  final String subtitleLanguage;
  final double playbackSpeed;
  final Map<String, dynamic>? customSettings;

  UserPreferences({
    required this.language,
    required this.region,
    required this.theme,
    required this.autoplay,
    required this.notifications,
    required this.downloadOnWifi,
    required this.videoQuality,
    required this.audioQuality,
    required this.subtitles,
    required this.subtitleLanguage,
    required this.playbackSpeed,
    this.customSettings,
  });

  factory UserPreferences.fromJson(Map<String, dynamic> json) {
    return UserPreferences(
      language: json['language'] ?? 'en',
      region: json['region'] ?? 'US',
      theme: json['theme'] ?? 'system',
      autoplay: json['autoplay'] ?? true,
      notifications: json['notifications'] ?? true,
      downloadOnWifi: json['download_on_wifi'] ?? true,
      videoQuality: json['video_quality'] ?? 'auto',
      audioQuality: json['audio_quality'] ?? 'high',
      subtitles: json['subtitles'] ?? false,
      subtitleLanguage: json['subtitle_language'] ?? 'en',
      playbackSpeed: json['playback_speed']?.toDouble() ?? 1.0,
      customSettings: json['custom_settings'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'language': language,
      'region': region,
      'theme': theme,
      'autoplay': autoplay,
      'notifications': notifications,
      'download_on_wifi': downloadOnWifi,
      'video_quality': videoQuality,
      'audio_quality': audioQuality,
      'subtitles': subtitles,
      'subtitle_language': subtitleLanguage,
      'playback_speed': playbackSpeed,
      'custom_settings': customSettings,
    };
  }
}

/// Watch history item
class WatchHistoryItem {
  final String contentId;
  final String contentTitle;
  final Duration watchDuration;
  final Duration totalDuration;
  final double progress;
  final DateTime watchedAt;
  final String? thumbnailUrl;
  final String? contentType;
  final Map<String, dynamic>? metadata;

  WatchHistoryItem({
    required this.contentId,
    required this.contentTitle,
    required this.watchDuration,
    required this.totalDuration,
    required this.progress,
    required this.watchedAt,
    this.thumbnailUrl,
    this.contentType,
    this.metadata,
  });

  factory WatchHistoryItem.fromJson(Map<String, dynamic> json) {
    return WatchHistoryItem(
      contentId: json['content_id'] ?? '',
      contentTitle: json['content_title'] ?? '',
      watchDuration: Duration(seconds: json['watch_duration'] ?? 0),
      totalDuration: Duration(seconds: json['total_duration'] ?? 0),
      progress: json['progress']?.toDouble() ?? 0.0,
      watchedAt: json['watched_at'] != null ? DateTime.parse(json['watched_at']) : DateTime.now(),
      thumbnailUrl: json['thumbnail_url'],
      contentType: json['content_type'],
      metadata: json['metadata'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'content_id': contentId,
      'content_title': contentTitle,
      'watch_duration': watchDuration.inSeconds,
      'total_duration': totalDuration.inSeconds,
      'progress': progress,
      'watched_at': watchedAt.toIso8601String(),
      'thumbnail_url': thumbnailUrl,
      'content_type': contentType,
      'metadata': metadata,
    };
  }
}

/// Favorite item
class FavoriteItem {
  final String contentId;
  final String contentTitle;
  final String? contentType;
  final String? thumbnailUrl;
  final DateTime addedAt;
  final Map<String, dynamic>? metadata;

  FavoriteItem({
    required this.contentId,
    required this.contentTitle,
    this.contentType,
    this.thumbnailUrl,
    required this.addedAt,
    this.metadata,
  });

  factory FavoriteItem.fromJson(Map<String, dynamic> json) {
    return FavoriteItem(
      contentId: json['content_id'] ?? '',
      contentTitle: json['content_title'] ?? '',
      contentType: json['content_type'],
      thumbnailUrl: json['thumbnail_url'],
      addedAt: json['added_at'] != null ? DateTime.parse(json['added_at']) : DateTime.now(),
      metadata: json['metadata'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'content_id': contentId,
      'content_title': contentTitle,
      'content_type': contentType,
      'thumbnail_url': thumbnailUrl,
      'added_at': addedAt.toIso8601String(),
      'metadata': metadata,
    };
  }
}

/// User statistics
class UserStatistics {
  final int totalWatchTime;
  final int contentWatched;
  final int favoritesCount;
  final int downloadsCount;
  final DateTime? lastActive;
  final Map<String, int>? categoryWatchCounts;
  final Map<String, dynamic>? customStats;

  UserStatistics({
    required this.totalWatchTime,
    required this.contentWatched,
    required this.favoritesCount,
    required this.downloadsCount,
    this.lastActive,
    this.categoryWatchCounts,
    this.customStats,
  });

  factory UserStatistics.fromJson(Map<String, dynamic> json) {
    return UserStatistics(
      totalWatchTime: json['total_watch_time'] ?? 0,
      contentWatched: json['content_watched'] ?? 0,
      favoritesCount: json['favorites_count'] ?? 0,
      downloadsCount: json['downloads_count'] ?? 0,
      lastActive: json['last_active'] != null ? DateTime.parse(json['last_active']) : null,
      categoryWatchCounts: json['category_watch_counts'] != null 
          ? Map<String, int>.from(json['category_watch_counts'])
          : null,
      customStats: json['custom_stats'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'total_watch_time': totalWatchTime,
      'content_watched': contentWatched,
      'favorites_count': favoritesCount,
      'downloads_count': downloadsCount,
      'last_active': lastActive?.toIso8601String(),
      'category_watch_counts': categoryWatchCounts,
      'custom_stats': customStats,
    };
  }
}

/// User registration result
class UserRegistrationResult {
  final bool success;
  final User? user;
  final String? error;

  UserRegistrationResult._({required this.success, this.user, this.error});

  factory UserRegistrationResult.success(User user) {
    return UserRegistrationResult._(success: true, user: user);
  }

  factory UserRegistrationResult.error(String error) {
    return UserRegistrationResult._(success: false, error: error);
  }
}

/// User login result
class UserLoginResult {
  final bool success;
  final User? user;
  final String? error;

  UserLoginResult._({required this.success, this.user, this.error});

  factory UserLoginResult.success(User user) {
    return UserLoginResult._(success: true, user: user);
  }

  factory UserLoginResult.error(String error) {
    return UserLoginResult._(success: false, error: error);
  }
}

/// User profile update result
class UserProfileUpdateResult {
  final bool success;
  final User? user;
  final String? error;

  UserProfileUpdateResult._({required this.success, this.user, this.error});

  factory UserProfileUpdateResult.success(User user) {
    return UserProfileUpdateResult._(success: true, user: user);
  }

  factory UserProfileUpdateResult.error(String error) {
    return UserProfileUpdateResult._(success: false, error: error);
  }
}

/// User password change result
class UserPasswordChangeResult {
  final bool success;
  final String? error;

  UserPasswordChangeResult._({required this.success, this.error});

  factory UserPasswordChangeResult.success() {
    return UserPasswordChangeResult._(success: true);
  }

  factory UserPasswordChangeResult.error(String error) {
    return UserPasswordChangeResult._(success: false, error: error);
  }
}

/// User password reset result
class UserPasswordResetResult {
  final bool success;
  final String? error;

  UserPasswordResetResult._({required this.success, this.error});

  factory UserPasswordResetResult.success() {
    return UserPasswordResetResult._(success: true);
  }

  factory UserPasswordResetResult.error(String error) {
    return UserPasswordResetResult._(success: false, error: error);
  }
}

/// User account deletion result
class UserAccountDeletionResult {
  final bool success;
  final String? error;

  UserAccountDeletionResult._({required this.success, this.error});

  factory UserAccountDeletionResult.success() {
    return UserAccountDeletionResult._(success: true);
  }

  factory UserAccountDeletionResult.error(String error) {
    return UserAccountDeletionResult._(success: false, error: error);
  }
}

/// User status
enum UserStatus {
  active,
  inactive,
  suspended,
  banned,
  pending,
  deleted,
}

/// User event
class UserEvent {
  final UserEventType type;
  final dynamic data;

  UserEvent._(this.type, this.data);

  factory UserEvent.initialized() => UserEvent._(UserEventType.initialized, null);
  factory UserEvent.userRegistered(User user) => UserEvent._(UserEventType.userRegistered, user);
  factory UserEvent.userLoggedIn(User user) => UserEvent._(UserEventType.userLoggedIn, user);
  factory UserEvent.userLoggedOut() => UserEvent._(UserEventType.userLoggedOut, null);
  factory UserEvent.userProfileUpdated(User user) => UserEvent._(UserEventType.userProfileUpdated, user);
  factory UserEvent.userPasswordChanged() => UserEvent._(UserEventType.userPasswordChanged, null);
  factory UserEvent.userPasswordResetRequested(String email) => UserEvent._(UserEventType.userPasswordResetRequested, email);
  factory UserEvent.userPreferencesUpdated(UserPreferences preferences) => UserEvent._(UserEventType.userPreferencesUpdated, preferences);
  factory UserEvent.userAccountDeleted() => UserEvent._(UserEventType.userAccountDeleted, null);
}

/// User event type
enum UserEventType {
  initialized,
  userRegistered,
  userLoggedIn,
  userLoggedOut,
  userProfileUpdated,
  userPasswordChanged,
  userPasswordResetRequested,
  userPreferencesUpdated,
  userAccountDeleted,
}

/// Lockout information
class LockoutInfo {
  final bool isLockedOut;
  final int failedAttempts;
  final Duration timeRemaining;

  LockoutInfo({
    required this.isLockedOut,
    required this.failedAttempts,
    required this.timeRemaining,
  });
}