import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rose_player/core/services/storage_service.dart';

class ParentalControlService {
  final StorageService _storageService;
  static const String _parentalControlsKey = 'parental_controls';
  static const String _pinCodeKey = 'parental_pin';
  static const String _blockedContentKey = 'blocked_content';
  static const String _contentRatingKey = 'content_rating';
  static const String _timeRestrictionsKey = 'time_restrictions';
  static const String _enabledKey = 'parental_enabled';

  ParentalControlService(this._storageService);

  Future<Map<String, dynamic>> getParentalControls() async {
    final prefs = await SharedPreferences.getInstance();
    
    return {
      'enabled': prefs.getBool(_enabledKey) ?? false,
      'pinCode': prefs.getString(_pinCodeKey),
      'contentRating': prefs.getString(_contentRatingKey),
      'blockedContent': _getBlockedContentList(prefs),
      'timeRestrictions': _getTimeRestrictions(prefs),
    };
  }

  List<dynamic> _getBlockedContentList(SharedPreferences prefs) {
    final blockedContentString = prefs.getString(_blockedContentKey);
    if (blockedContentString != null) {
      try {
        return json.decode(blockedContentString) as List<dynamic>;
      } catch (e) {
        return [];
      }
    }
    return [];
  }

  Map<String, dynamic>? _getTimeRestrictions(SharedPreferences prefs) {
    final restrictionsString = prefs.getString(_timeRestrictionsKey);
    if (restrictionsString != null) {
      try {
        return json.decode(restrictionsString) as Map<String, dynamic>;
      } catch (e) {
        return null;
      }
    }
    return null;
  }

  Future<void> enableParentalControls(String pinCode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey, true);
    await prefs.setString(_pinCodeKey, pinCode);
  }

  Future<void> disableParentalControls() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey, false);
  }

  Future<void> setPinCode(String pinCode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pinCodeKey, pinCode);
  }

  Future<bool> verifyPin(String pinCode) async {
    final prefs = await SharedPreferences.getInstance();
    final storedPin = prefs.getString(_pinCodeKey);
    return storedPin != null && storedPin == pinCode;
  }

  Future<void> addBlockedContent(String contentId, String contentType) async {
    final prefs = await SharedPreferences.getInstance();
    final blockedContent = _getBlockedContentList(prefs);
    
    final contentItem = {
      'id': contentId,
      'type': contentType,
      'blockedAt': DateTime.now().toIso8601String(),
    };
    
    blockedContent.add(contentItem);
    await prefs.setString(_blockedContentKey, json.encode(blockedContent));
  }

  Future<void> removeBlockedContent(String contentId) async {
    final prefs = await SharedPreferences.getInstance();
    final blockedContent = _getBlockedContentList(prefs);
    
    blockedContent.removeWhere((item) => item['id'] == contentId);
    await prefs.setString(_blockedContentKey, json.encode(blockedContent));
  }

  Future<void> setContentRating(String rating) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_contentRatingKey, rating);
  }

  Future<void> setTimeRestrictions(Map<String, dynamic> restrictions) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_timeRestrictionsKey, json.encode(restrictions));
  }

  Future<void> clearTimeRestrictions() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_timeRestrictionsKey);
  }

  Future<void> resetToDefaults() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_enabledKey);
    await prefs.remove(_pinCodeKey);
    await prefs.remove(_blockedContentKey);
    await prefs.remove(_contentRatingKey);
    await prefs.remove(_timeRestrictionsKey);
  }

  bool isContentBlocked(String contentId) {
    final prefs = SharedPreferences.getInstance() as SharedPreferences;
    final blockedContent = _getBlockedContentList(prefs);
    return blockedContent.any((item) => item['id'] == contentId);
  }

  bool isTimeRestricted() {
    final prefs = SharedPreferences.getInstance() as SharedPreferences;
    final timeRestrictions = _getTimeRestrictions(prefs);
    
    if (timeRestrictions == null) return false;
    
    final now = DateTime.now();
    final currentTime = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    
    final restrictedHours = timeRestrictions['hours'] as List<dynamic>?;
    if (restrictedHours != null) {
      return restrictedHours.contains(currentTime);
    }
    
    final startTime = timeRestrictions['startTime'] as String?;
    final endTime = timeRestrictions['endTime'] as String?;
    
    if (startTime != null && endTime != null) {
      return _isTimeInRange(currentTime, startTime, endTime);
    }
    
    return false;
  }

  bool _isTimeInRange(String currentTime, String startTime, String endTime) {
    final current = _timeToMinutes(currentTime);
    final start = _timeToMinutes(startTime);
    final end = _timeToMinutes(endTime);
    
    if (start <= end) {
      return current >= start && current <= end;
    } else {
      return current >= start || current <= end;
    }
  }

  int _timeToMinutes(String time) {
    final parts = time.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  Future<bool> shouldBlockContent(String contentId, String? contentRating) async {
    final controls = await getParentalControls();
    
    if (!(controls['enabled'] as bool)) return false;
    
    if (isContentBlocked(contentId)) return true;
    
    if (isTimeRestricted()) return true;
    
    final storedRating = controls['contentRating'] as String?;
    if (storedRating != null && contentRating != null) {
      return _isRatingBlocked(contentRating, storedRating);
    }
    
    return false;
  }

  bool _isRatingBlocked(String contentRating, String maxAllowedRating) {
    final ratingOrder = ['G', 'PG', 'PG-13', 'R', 'NC-17', 'X'];
    
    final contentIndex = ratingOrder.indexOf(contentRating.toUpperCase());
    val maxIndex = ratingOrder.indexOf(maxAllowedRating.toUpperCase());
    
    if (contentIndex == -1 || maxIndex == -1) return false;
    
    return contentIndex > maxIndex;
  }
}