import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../logging/logger.dart';

/// Comprehensive parental controls system
class ParentalControls {
  static final ParentalControls _instance = ParentalControls._internal();
  factory ParentalControls() => _instance;
  ParentalControls._internal();

  final Logger _logger = Logger();
  final StreamController<ParentalControlEvent> _eventStreamController = StreamController<ParentalControlEvent>.broadcast();

  bool _isInitialized = false;
  bool _isEnabled = false;
  String? _pinCode;
  int _failedAttempts = 0;
  DateTime? _lockoutEndTime;
  final Map<ContentCategory, bool> _contentRestrictions = {};
  final Map<String, bool> _appRestrictions = {};
  final List<BlockedContent> _blockedContent = [];
  final List<ViewingSession> _viewingSessions = [];
  Duration _maxDailyScreenTime = const Duration(hours: 4);
  TimeOfDay _restrictedStartTime = const TimeOfDay(hour: 22, minute: 0); // 10 PM
  TimeOfDay _restrictedEndTime = const TimeOfDay(hour: 6, minute: 0);   // 6 AM
  bool _requirePinForPurchases = true;
  bool _requirePinForSettings = true;

  Stream<ParentalControlEvent> get eventStream => _eventStreamController.stream;
  bool get isEnabled => _isEnabled;
  bool get isLockedOut => _lockoutEndTime != null && DateTime.now().isBefore(_lockoutEndTime!);
  Duration get maxDailyScreenTime => _maxDailyScreenTime;

  /// Initialize parental controls
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      await _loadParentalControlSettings();
      await _loadBlockedContent();
      await _loadViewingSessions();
      
      _isInitialized = true;
      _logger.info('ParentalControls initialized successfully');
    } catch (e, stackTrace) {
      _logger.error('Failed to initialize ParentalControls', error: e, stackTrace: stackTrace);
    }
  }

  /// Load parental control settings from SharedPreferences
  Future<void> _loadParentalControlSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isEnabled = prefs.getBool('parental_controls_enabled') ?? false;
      _pinCode = prefs.getString('parental_controls_pin');
      _failedAttempts = prefs.getInt('parental_controls_failed_attempts') ?? 0;
      
      final lockoutTimestamp = prefs.getInt('parental_controls_lockout_end_time');
      if (lockoutTimestamp != null) {
        _lockoutEndTime = DateTime.fromMillisecondsSinceEpoch(lockoutTimestamp);
      }

      // Load content restrictions
      for (final category in ContentCategory.values) {
        _contentRestrictions[category] = prefs.getBool('content_restriction_${category.name}') ?? false;
      }

      // Load app restrictions
      _requirePinForPurchases = prefs.getBool('require_pin_for_purchases') ?? true;
      _requirePinForSettings = prefs.getBool('require_pin_for_settings') ?? true;

      // Load time restrictions
      final maxScreenTimeMinutes = prefs.getInt('max_daily_screen_time_minutes') ?? 240; // 4 hours
      _maxDailyScreenTime = Duration(minutes: maxScreenTimeMinutes);
      
      final restrictedStartMinutes = prefs.getInt('restricted_start_time_minutes') ?? 1320; // 22:00
      _restrictedStartTime = TimeOfDay(hour: restrictedStartMinutes ~/ 60, minute: restrictedStartMinutes % 60);
      
      final restrictedEndMinutes = prefs.getInt('restricted_end_time_minutes') ?? 360; // 06:00
      _restrictedEndTime = TimeOfDay(hour: restrictedEndMinutes ~/ 60, minute: restrictedEndMinutes % 60);
    } catch (e, stackTrace) {
      _logger.error('Failed to load parental control settings', error: e, stackTrace: stackTrace);
    }
  }

  /// Load blocked content from SharedPreferences
  Future<void> _loadBlockedContent() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final blockedContentJson = prefs.getString('blocked_content');
      
      if (blockedContentJson != null) {
        final List<dynamic> blockedList = jsonDecode(blockedContentJson);
        _blockedContent.clear();
        _blockedContent.addAll(
          blockedList.map((item) => BlockedContent.fromJson(item)).toList()
        );
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to load blocked content', error: e, stackTrace: stackTrace);
    }
  }

  /// Load viewing sessions from SharedPreferences
  Future<void> _loadViewingSessions() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final sessionsJson = prefs.getString('viewing_sessions');
      
      if (sessionsJson != null) {
        final List<dynamic> sessionsList = jsonDecode(sessionsJson);
        _viewingSessions.clear();
        _viewingSessions.addAll(
          sessionsList.map((item) => ViewingSession.fromJson(item)).toList()
        );
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to load viewing sessions', error: e, stackTrace: stackTrace);
    }
  }

  /// Save parental control settings to SharedPreferences
  Future<void> _saveParentalControlSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('parental_controls_enabled', _isEnabled);
      
      if (_pinCode != null) {
        await prefs.setString('parental_controls_pin', _pinCode!);
      }
      
      await prefs.setInt('parental_controls_failed_attempts', _failedAttempts);
      
      if (_lockoutEndTime != null) {
        await prefs.setInt('parental_controls_lockout_end_time', _lockoutEndTime!.millisecondsSinceEpoch);
      }

      // Save content restrictions
      for (final entry in _contentRestrictions.entries) {
        await prefs.setBool('content_restriction_${entry.key.name}', entry.value);
      }

      await prefs.setBool('require_pin_for_purchases', _requirePinForPurchases);
      await prefs.setBool('require_pin_for_settings', _requirePinForSettings);
      await prefs.setInt('max_daily_screen_time_minutes', _maxDailyScreenTime.inMinutes);
      
      await prefs.setInt('restricted_start_time_minutes', _restrictedStartTime.hour * 60 + _restrictedStartTime.minute);
      await prefs.setInt('restricted_end_time_minutes', _restrictedEndTime.hour * 60 + _restrictedEndTime.minute);
    } catch (e, stackTrace) {
      _logger.error('Failed to save parental control settings', error: e, stackTrace: stackTrace);
    }
  }

  /// Save blocked content to SharedPreferences
  Future<void> _saveBlockedContent() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final blockedContentJson = jsonEncode(_blockedContent.map((item) => item.toJson()).toList());
      await prefs.setString('blocked_content', blockedContentJson);
    } catch (e, stackTrace) {
      _logger.error('Failed to save blocked content', error: e, stackTrace: stackTrace);
    }
  }

  /// Save viewing sessions to SharedPreferences
  Future<void> _saveViewingSessions() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final sessionsJson = jsonEncode(_viewingSessions.map((session) => session.toJson()).toList());
      await prefs.setString('viewing_sessions', sessionsJson);
    } catch (e, stackTrace) {
      _logger.error('Failed to save viewing sessions', error: e, stackTrace: stackTrace);
    }
  }

  /// Enable parental controls
  Future<bool> enableParentalControls(String pinCode) async {
    try {
      if (pinCode.length < 4) {
        _logger.warning('PIN code must be at least 4 characters');
        return false;
      }

      _isEnabled = true;
      _pinCode = pinCode;
      _failedAttempts = 0;
      _lockoutEndTime = null;

      await _saveParentalControlSettings();
      
      _emitEvent(ParentalControlEvent.enabled());
      _logger.info('Parental controls enabled');
      
      return true;
    } catch (e, stackTrace) {
      _logger.error('Failed to enable parental controls', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// Disable parental controls
  Future<bool> disableParentalControls(String pinCode) async {
    try {
      if (!await verifyPin(pinCode)) {
        return false;
      }

      _isEnabled = false;
      _pinCode = null;
      _failedAttempts = 0;
      _lockoutEndTime = null;

      await _saveParentalControlSettings();
      
      _emitEvent(ParentalControlEvent.disabled());
      _logger.info('Parental controls disabled');
      
      return true;
    } catch (e, stackTrace) {
      _logger.error('Failed to disable parental controls', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// Verify PIN code
  Future<bool> verifyPin(String pinCode) async {
    try {
      if (isLockedOut) {
        _logger.warning('PIN verification failed: account locked out');
        return false;
      }

      if (_pinCode == null) {
        _logger.warning('PIN verification failed: no PIN set');
        return false;
      }

      if (pinCode == _pinCode) {
        _failedAttempts = 0;
        _lockoutEndTime = null;
        return true;
      } else {
        _failedAttempts++;
        
        // Implement lockout after 5 failed attempts
        if (_failedAttempts >= 5) {
          _lockoutEndTime = DateTime.now().add(const Duration(minutes: 30));
          _logger.warning('Account locked out due to too many failed PIN attempts');
        }
        
        return false;
      }
    } catch (e, stackTrace) {
      _logger.error('PIN verification failed', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// Check if content is restricted
  bool isContentRestricted(String contentId, ContentCategory category) {
    if (!_isEnabled) return false;

    // Check category restrictions
    if (_contentRestrictions[category] ?? false) {
      return true;
    }

    // Check blocked content list
    return _blockedContent.any((blocked) => 
      blocked.contentId == contentId && blocked.isActive
    );
  }

  /// Check if current time is restricted
  bool isTimeRestricted() {
    if (!_isEnabled) return false;

    final now = TimeOfDay.now();
    final currentMinutes = now.hour * 60 + now.minute;
    final startMinutes = _restrictedStartTime.hour * 60 + _restrictedStartTime.minute;
    final endMinutes = _restrictedEndTime.hour * 60 + _restrictedEndTime.minute;

    // Handle overnight restrictions (e.g., 22:00 to 06:00)
    if (startMinutes > endMinutes) {
      return currentMinutes >= startMinutes || currentMinutes <= endMinutes;
    } else {
      return currentMinutes >= startMinutes && currentMinutes <= endMinutes;
    }
  }

  /// Check if screen time limit exceeded
  bool isScreenTimeLimitExceeded() {
    if (!_isEnabled) return false;

    final today = DateTime.now();
    final todaySessions = _viewingSessions.where((session) {
      return session.date.year == today.year && 
             session.date.month == today.month && 
             session.date.day == today.day;
    }).toList();

    final totalScreenTime = todaySessions.fold(Duration.zero, (sum, session) {
      return sum + session.duration;
    });

    return totalScreenTime >= _maxDailyScreenTime;
  }

  /// Record viewing session
  Future<void> recordViewingSession(Duration duration) async {
    try {
      final session = ViewingSession(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        date: DateTime.now(),
        duration: duration,
      );

      _viewingSessions.add(session);
      
      // Keep only last 30 days of sessions
      final cutoffDate = DateTime.now().subtract(const Duration(days: 30));
      _viewingSessions.removeWhere((session) => session.date.isBefore(cutoffDate));

      await _saveViewingSessions();
    } catch (e, stackTrace) {
      _logger.error('Failed to record viewing session', error: e, stackTrace: stackTrace);
    }
  }

  /// Block specific content
  Future<bool> blockContent(String contentId, String title, ContentCategory category) async {
    try {
      final blockedContent = BlockedContent(
        contentId: contentId,
        title: title,
        category: category,
        blockedAt: DateTime.now(),
        isActive: true,
      );

      _blockedContent.add(blockedContent);
      await _saveBlockedContent();
      
      _emitEvent(ParentalControlEvent.contentBlocked(blockedContent));
      _logger.info('Content blocked: $title');
      
      return true;
    } catch (e, stackTrace) {
      _logger.error('Failed to block content', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// Unblock content
  Future<bool> unblockContent(String contentId) async {
    try {
      final blockedIndex = _blockedContent.indexWhere((blocked) => 
        blocked.contentId == contentId && blocked.isActive
      );
      
      if (blockedIndex == -1) {
        _logger.warning('Content not found in blocked list: $contentId');
        return false;
      }

      _blockedContent[blockedIndex] = BlockedContent(
        contentId: _blockedContent[blockedIndex].contentId,
        title: _blockedContent[blockedIndex].title,
        category: _blockedContent[blockedIndex].category,
        blockedAt: _blockedContent[blockedIndex].blockedAt,
        isActive: false,
      );

      await _saveBlockedContent();
      
      _emitEvent(ParentalControlEvent.contentUnblocked(contentId));
      _logger.info('Content unblocked: $contentId');
      
      return true;
    } catch (e, stackTrace) {
      _logger.error('Failed to unblock content', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// Set content category restriction
  Future<bool> setContentRestriction(ContentCategory category, bool restricted) async {
    try {
      _contentRestrictions[category] = restricted;
      await _saveParentalControlSettings();
      
      _emitEvent(ParentalControlEvent.contentRestrictionChanged(category, restricted));
      _logger.info('Content restriction updated: ${category.name} = $restricted');
      
      return true;
    } catch (e, stackTrace) {
      _logger.error('Failed to set content restriction', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// Set time restrictions
  Future<bool> setTimeRestrictions(TimeOfDay startTime, TimeOfDay endTime) async {
    try {
      _restrictedStartTime = startTime;
      _restrictedEndTime = endTime;
      await _saveParentalControlSettings();
      
      _emitEvent(ParentalControlEvent.timeRestrictionsChanged(startTime, endTime));
      _logger.info('Time restrictions updated: $startTime - $endTime');
      
      return true;
    } catch (e, stackTrace) {
      _logger.error('Failed to set time restrictions', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// Set maximum daily screen time
  Future<bool> setMaxDailyScreenTime(Duration maxTime) async {
    try {
      _maxDailyScreenTime = maxTime;
      await _saveParentalControlSettings();
      
      _emitEvent(ParentalControlEvent.screenTimeLimitChanged(maxTime));
      _logger.info('Screen time limit updated: ${maxTime.inHours} hours');
      
      return true;
    } catch (e, stackTrace) {
      _logger.error('Failed to set screen time limit', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// Get current screen time usage
  Duration getCurrentScreenTimeUsage() {
    final today = DateTime.now();
    final todaySessions = _viewingSessions.where((session) {
      return session.date.year == today.year && 
             session.date.month == today.month && 
             session.date.day == today.day;
    }).toList();

    return todaySessions.fold(Duration.zero, (sum, session) {
      return sum + session.duration;
    });
  }

  /// Get blocked content list
  List<BlockedContent> getBlockedContent() {
    return _blockedContent.where((blocked) => blocked.isActive).toList();
  }

  /// Get viewing history
  List<ViewingSession> getViewingHistory({int days = 7}) {
    final cutoffDate = DateTime.now().subtract(Duration(days: days));
    return _viewingSessions.where((session) => session.date.isAfter(cutoffDate)).toList();
  }

  /// Emit event
  void _emitEvent(ParentalControlEvent event) {
    if (!_eventStreamController.isClosed) {
      _eventStreamController.add(event);
    }
  }

  /// Dispose
  Future<void> dispose() async {
    if (!_eventStreamController.isClosed) {
      await _eventStreamController.close();
    }
  }
}

/// Blocked content model
class BlockedContent {
  final String contentId;
  final String title;
  final ContentCategory category;
  final DateTime blockedAt;
  final bool isActive;

  BlockedContent({
    required this.contentId,
    required this.title,
    required this.category,
    required this.blockedAt,
    required this.isActive,
  });

  factory BlockedContent.fromJson(Map<String, dynamic> json) {
    return BlockedContent(
      contentId: json['contentId'] ?? '',
      title: json['title'] ?? '',
      category: ContentCategory.values.firstWhere(
        (category) => category.name == json['category'],
        orElse: () => ContentCategory.other,
      ),
      blockedAt: DateTime.parse(json['blockedAt'] ?? DateTime.now().toIso8601String()),
      isActive: json['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'contentId': contentId,
      'title': title,
      'category': category.name,
      'blockedAt': blockedAt.toIso8601String(),
      'isActive': isActive,
    };
  }
}

/// Viewing session model
class ViewingSession {
  final String id;
  final DateTime date;
  final Duration duration;

  ViewingSession({
    required this.id,
    required this.date,
    required this.duration,
  });

  factory ViewingSession.fromJson(Map<String, dynamic> json) {
    return ViewingSession(
      id: json['id'] ?? '',
      date: DateTime.parse(json['date'] ?? DateTime.now().toIso8601String()),
      duration: Duration(milliseconds: json['duration'] ?? 0),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'duration': duration.inMilliseconds,
    };
  }
}

/// Parental control event
class ParentalControlEvent {
  final ParentalControlEventType type;
  final dynamic data;

  ParentalControlEvent._(this.type, this.data);

  factory ParentalControlEvent.enabled() => ParentalControlEvent._(ParentalControlEventType.enabled, null);
  factory ParentalControlEvent.disabled() => ParentalControlEvent._(ParentalControlEventType.disabled, null);
  factory ParentalControlEvent.contentBlocked(BlockedContent content) => ParentalControlEvent._(ParentalControlEventType.contentBlocked, content);
  factory ParentalControlEvent.contentUnblocked(String contentId) => ParentalControlEvent._(ParentalControlEventType.contentUnblocked, contentId);
  factory ParentalControlEvent.contentRestrictionChanged(ContentCategory category, bool restricted) => ParentalControlEvent._(ParentalControlEventType.contentRestrictionChanged, {'category': category, 'restricted': restricted});
  factory ParentalControlEvent.timeRestrictionsChanged(TimeOfDay startTime, TimeOfDay endTime) => ParentalControlEvent._(ParentalControlEventType.timeRestrictionsChanged, {'startTime': startTime, 'endTime': endTime});
  factory ParentalControlEvent.screenTimeLimitChanged(Duration limit) => ParentalControlEvent._(ParentalControlEventType.screenTimeLimitChanged, limit);
}

/// Parental control event type
enum ParentalControlEventType {
  enabled,
  disabled,
  contentBlocked,
  contentUnblocked,
  contentRestrictionChanged,
  timeRestrictionsChanged,
  screenTimeLimitChanged,
}

/// Content category
enum ContentCategory {
  violence,
  adult,
  profanity,
  drugs,
  horror,
  matureThemes,
  other,
}

/// Time of day helper
class TimeOfDay {
  final int hour;
  final int minute;

  const TimeOfDay({required this.hour, required this.minute});

  factory TimeOfDay.now() {
    final now = DateTime.now();
    return TimeOfDay(hour: now.hour, minute: now.minute);
  }

  @override
  String toString() => '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}