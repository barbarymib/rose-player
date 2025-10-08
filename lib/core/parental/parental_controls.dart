import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Content rating levels
enum ContentRating {
  allAges,      // Suitable for all ages
  parentalGuidance, // Parental guidance suggested
  teen,         // Suitable for ages 13+
  mature,       // Suitable for ages 17+
  adultsOnly,   // Adults only (18+)
}

/// Parental control settings
class ParentalSettings {
  final bool enabled;
  final ContentRating maxRating;
  final bool requirePinForPlayback;
  final bool requirePinForSettings;
  final bool blockLiveTV;
  final bool blockPurchases;
  final List<String> blockedCategories;
  final List<String> blockedChannels;
  final List<String> blockedKeywords;
  final Duration sessionTimeout;
  final int pinLength;
  final bool biometricAuth;
  final DateTime? lastPinEntry;
  final bool pinRequired;

  const ParentalSettings({
    this.enabled = false,
    this.maxRating = ContentRating.allAges,
    this.requirePinForPlayback = true,
    this.requirePinForSettings = true,
    this.blockLiveTV = false,
    this.blockPurchases = true,
    this.blockedCategories = const [],
    this.blockedChannels = const [],
    this.blockedKeywords = const [],
    this.sessionTimeout = const Duration(hours: 4),
    this.pinLength = 4,
    this.biometricAuth = false,
    this.lastPinEntry,
    this.pinRequired = false,
  });

  /// Create a copy with updated fields
  ParentalSettings copyWith({
    bool? enabled,
    ContentRating? maxRating,
    bool? requirePinForPlayback,
    bool? requirePinForSettings,
    bool? blockLiveTV,
    bool? blockPurchases,
    List<String>? blockedCategories,
    List<String>? blockedChannels,
    List<String>? blockedKeywords,
    Duration? sessionTimeout,
    int? pinLength,
    bool? biometricAuth,
    DateTime? lastPinEntry,
    bool? pinRequired,
  }) {
    return ParentalSettings(
      enabled: enabled ?? this.enabled,
      maxRating: maxRating ?? this.maxRating,
      requirePinForPlayback: requirePinForPlayback ?? this.requirePinForPlayback,
      requirePinForSettings: requirePinForSettings ?? this.requirePinForSettings,
      blockLiveTV: blockLiveTV ?? this.blockLiveTV,
      blockPurchases: blockPurchases ?? this.blockPurchases,
      blockedCategories: blockedCategories ?? this.blockedCategories,
      blockedChannels: blockedChannels ?? this.blockedChannels,
      blockedKeywords: blockedKeywords ?? this.blockedKeywords,
      sessionTimeout: sessionTimeout ?? this.sessionTimeout,
      pinLength: pinLength ?? this.pinLength,
      biometricAuth: biometricAuth ?? this.biometricAuth,
      lastPinEntry: lastPinEntry ?? this.lastPinEntry,
      pinRequired: pinRequired ?? this.pinRequired,
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'enabled': enabled,
      'maxRating': maxRating.name,
      'requirePinForPlayback': requirePinForPlayback,
      'requirePinForSettings': requirePinForSettings,
      'blockLiveTV': blockLiveTV,
      'blockPurchases': blockPurchases,
      'blockedCategories': blockedCategories,
      'blockedChannels': blockedChannels,
      'blockedKeywords': blockedKeywords,
      'sessionTimeout': sessionTimeout.inMilliseconds,
      'pinLength': pinLength,
      'biometricAuth': biometricAuth,
      'lastPinEntry': lastPinEntry?.toIso8601String(),
      'pinRequired': pinRequired,
    };
  }

  /// Create from JSON
  factory ParentalSettings.fromJson(Map<String, dynamic> json) {
    return ParentalSettings(
      enabled: json['enabled'] ?? false,
      maxRating: ContentRating.values.firstWhere(
        (e) => e.name == json['maxRating'],
        orElse: () => ContentRating.allAges,
      ),
      requirePinForPlayback: json['requirePinForPlayback'] ?? true,
      requirePinForSettings: json['requirePinForSettings'] ?? true,
      blockLiveTV: json['blockLiveTV'] ?? false,
      blockPurchases: json['blockPurchases'] ?? true,
      blockedCategories: List<String>.from(json['blockedCategories'] ?? []),
      blockedChannels: List<String>.from(json['blockedChannels'] ?? []),
      blockedKeywords: List<String>.from(json['blockedKeywords'] ?? []),
      sessionTimeout: Duration(milliseconds: json['sessionTimeout'] ?? 14400000),
      pinLength: json['pinLength'] ?? 4,
      biometricAuth: json['biometricAuth'] ?? false,
      lastPinEntry: json['lastPinEntry'] != null 
          ? DateTime.parse(json['lastPinEntry']) 
          : null,
      pinRequired: json['pinRequired'] ?? false,
    );
  }
}

/// Content filtering result
class ContentFilterResult {
  final bool allowed;
  final String? reason;
  final ContentRating? contentRating;
  final bool requiresPin;

  const ContentFilterResult({
    required this.allowed,
    this.reason,
    this.contentRating,
    this.requiresPin = false,
  });

  /// Create allowed result
  factory ContentFilterResult.allowed({ContentRating? rating}) {
    return ContentFilterResult(
      allowed: true,
      contentRating: rating,
    );
  }

  /// Create blocked result
  factory ContentFilterResult.blocked({
    required String reason,
    bool requiresPin = false,
  }) {
    return ContentFilterResult(
      allowed: false,
      reason: reason,
      requiresPin: requiresPin,
    );
  }
}

/// Parental controls manager
class ParentalControls extends ChangeNotifier {
  static const String _settingsKey = 'parental_settings';
  static const String _pinHashKey = 'parental_pin_hash';
  static const String _sessionKey = 'parental_session';
  
  ParentalSettings _settings = const ParentalSettings();
  String? _pinHash;
  DateTime? _sessionStart;
  Timer? _sessionTimer;

  ParentalControls() {
    _loadSettings();
  }

  /// Current settings
  ParentalSettings get settings => _settings;

  /// Check if parental controls are active
  bool get isActive => _settings.enabled;

  /// Check if PIN is required
  bool get isPinRequired => _settings.pinRequired;

  /// Check if session is active
  bool get isSessionActive {
    if (_sessionStart == null) return false;
    
    final now = DateTime.now();
    final sessionDuration = now.difference(_sessionStart!);
    return sessionDuration < _settings.sessionTimeout;
  }

  /// Load settings from storage
  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Load settings
      final settingsJson = prefs.getString(_settingsKey);
      if (settingsJson != null) {
        final settingsMap = json.decode(settingsJson);
        _settings = ParentalSettings.fromJson(settingsMap);
      }
      
      // Load PIN hash
      _pinHash = prefs.getString(_pinHashKey);
      
      // Load session
      final sessionJson = prefs.getString(_sessionKey);
      if (sessionJson != null) {
        final sessionMap = json.decode(sessionJson);
        _sessionStart = DateTime.parse(sessionMap['startTime']);
        
        // Check if session is still valid
        if (!isSessionActive) {
          _sessionStart = null;
          await prefs.remove(_sessionKey);
        }
      }
      
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading parental settings: $e');
    }
  }

  /// Save settings to storage
  Future<void> _saveSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_settingsKey, json.encode(_settings.toJson()));
      
      if (_sessionStart != null) {
        final sessionData = {
          'startTime': _sessionStart!.toIso8601String(),
        };
        await prefs.setString(_sessionKey, json.encode(sessionData));
      } else {
        await prefs.remove(_sessionKey);
      }
    } catch (e) {
      debugPrint('Error saving parental settings: $e');
    }
  }

  /// Set PIN
  Future<bool> setPin(String pin) async {
    try {
      if (pin.length != _settings.pinLength) {
        return false;
      }
      
      final hash = _hashPin(pin);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_pinHashKey, hash);
      
      _pinHash = hash;
      _settings = _settings.copyWith(pinRequired: true);
      await _saveSettings();
      
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error setting PIN: $e');
      return false;
    }
  }

  /// Verify PIN
  Future<bool> verifyPin(String pin) async {
    try {
      if (_pinHash == null) {
        return false;
      }
      
      final hash = _hashPin(pin);
      final isValid = hash == _pinHash;
      
      if (isValid) {
        // Start session
        _sessionStart = DateTime.now();
        _startSessionTimer();
        await _saveSettings();
      }
      
      return isValid;
    } catch (e) {
      debugPrint('Error verifying PIN: $e');
      return false;
    }
  }

  /// Hash PIN
  String _hashPin(String pin) {
    final bytes = utf8.encode(pin);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Start session timer
  void _startSessionTimer() {
    _sessionTimer?.cancel();
    
    _sessionTimer = Timer(_settings.sessionTimeout, () {
      _sessionStart = null;
      _saveSettings();
      notifyListeners();
    });
  }

  /// End session
  Future<void> endSession() async {
    _sessionTimer?.cancel();
    _sessionStart = null;
    await _saveSettings();
    notifyListeners();
  }

  /// Update settings
  Future<void> updateSettings(ParentalSettings newSettings) async {
    _settings = newSettings;
    await _saveSettings();
    notifyListeners();
  }

  /// Enable parental controls
  Future<void> enableControls() async {
    _settings = _settings.copyWith(enabled: true);
    await _saveSettings();
    notifyListeners();
  }

  /// Disable parental controls
  Future<void> disableControls() async {
    _settings = _settings.copyWith(enabled: false);
    await _saveSettings();
    notifyListeners();
  }

  /// Check if content is allowed
  ContentFilterResult checkContent({
    required String title,
    String? description,
    ContentRating? rating,
    List<String>? categories,
    String? channel,
    bool isLive = false,
    bool isPurchase = false,
  }) {
    if (!_settings.enabled) {
      return ContentFilterResult.allowed(rating: rating);
    }

    // Check if PIN is required
    final requiresPin = !isSessionActive && 
                       (_settings.requirePinForPlayback || isPurchase);

    // Check content rating
    if (rating != null && _isRatingBlocked(rating)) {
      return ContentFilterResult.blocked(
        reason: 'Content rated ${rating.name} is blocked',
        requiresPin: requiresPin,
      );
    }

    // Check blocked categories
    if (categories != null && _hasBlockedCategory(categories)) {
      return ContentFilterResult.blocked(
        reason: 'Content category is blocked',
        requiresPin: requiresPin,
      );
    }

    // Check blocked channels
    if (channel != null && _isChannelBlocked(channel)) {
      return ContentFilterResult.blocked(
        reason: 'Channel is blocked',
        requiresPin: requiresPin,
      );
    }

    // Check blocked keywords
    if (_hasBlockedKeyword(title) || 
        (description != null && _hasBlockedKeyword(description))) {
      return ContentFilterResult.blocked(
        reason: 'Content contains blocked keywords',
        requiresPin: requiresPin,
      );
    }

    // Check live TV
    if (isLive && _settings.blockLiveTV) {
      return ContentFilterResult.blocked(
        reason: 'Live TV is blocked',
        requiresPin: requiresPin,
      );
    }

    // Check purchases
    if (isPurchase && _settings.blockPurchases) {
      return ContentFilterResult.blocked(
        reason: 'Purchases are blocked',
        requiresPin: requiresPin,
      );
    }

    return ContentFilterResult.allowed(rating: rating);
  }

  /// Check if rating is blocked
  bool _isRatingBlocked(ContentRating rating) {
    final ratingOrder = [
      ContentRating.allAges,
      ContentRating.parentalGuidance,
      ContentRating.teen,
      ContentRating.mature,
      ContentRating.adultsOnly,
    ];
    
    final maxRatingIndex = ratingOrder.indexOf(_settings.maxRating);
    final contentRatingIndex = ratingOrder.indexOf(rating);
    
    return contentRatingIndex > maxRatingIndex;
  }

  /// Check if category is blocked
  bool _hasBlockedCategory(List<String> categories) {
    return categories.any((category) => 
        _settings.blockedCategories.contains(category.toLowerCase()));
  }

  /// Check if channel is blocked
  bool _isChannelBlocked(String channel) {
    return _settings.blockedChannels.contains(channel.toLowerCase());
  }

  /// Check if content contains blocked keywords
  bool _hasBlockedKeyword(String content) {
    final lowerContent = content.toLowerCase();
    return _settings.blockedKeywords.any((keyword) => 
        lowerContent.contains(keyword.toLowerCase()));
  }

  /// Add blocked category
  Future<void> addBlockedCategory(String category) async {
    final blockedCategories = List<String>.from(_settings.blockedCategories);
    if (!blockedCategories.contains(category.toLowerCase())) {
      blockedCategories.add(category.toLowerCase());
      _settings = _settings.copyWith(blockedCategories: blockedCategories);
      await _saveSettings();
      notifyListeners();
    }
  }

  /// Remove blocked category
  Future<void> removeBlockedCategory(String category) async {
    final blockedCategories = List<String>.from(_settings.blockedCategories);
    blockedCategories.remove(category.toLowerCase());
    _settings = _settings.copyWith(blockedCategories: blockedCategories);
    await _saveSettings();
    notifyListeners();
  }

  /// Add blocked channel
  Future<void> addBlockedChannel(String channel) async {
    final blockedChannels = List<String>.from(_settings.blockedChannels);
    if (!blockedChannels.contains(channel.toLowerCase())) {
      blockedChannels.add(channel.toLowerCase());
      _settings = _settings.copyWith(blockedChannels: blockedChannels);
      await _saveSettings();
      notifyListeners();
    }
  }

  /// Remove blocked channel
  Future<void> removeBlockedChannel(String channel) async {
    final blockedChannels = List<String>.from(_settings.blockedChannels);
    blockedChannels.remove(channel.toLowerCase());
    _settings = _settings.copyWith(blockedChannels: blockedChannels);
    await _saveSettings();
    notifyListeners();
  }

  /// Add blocked keyword
  Future<void> addBlockedKeyword(String keyword) async {
    final blockedKeywords = List<String>.from(_settings.blockedKeywords);
    if (!blockedKeywords.contains(keyword.toLowerCase())) {
      blockedKeywords.add(keyword.toLowerCase());
      _settings = _settings.copyWith(blockedKeywords: blockedKeywords);
      await _saveSettings();
      notifyListeners();
    }
  }

  /// Remove blocked keyword
  Future<void> removeBlockedKeyword(String keyword) async {
    final blockedKeywords = List<String>.from(_settings.blockedKeywords);
    blockedKeywords.remove(keyword.toLowerCase());
    _settings = _settings.copyWith(blockedKeywords: blockedKeywords);
    await _saveSettings();
    notifyListeners();
  }

  /// Check if PIN is set
  bool get hasPin => _pinHash != null;

  /// Reset PIN
  Future<void> resetPin() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pinHashKey);
    _pinHash = null;
    _settings = _settings.copyWith(pinRequired: false);
    await _saveSettings();
    notifyListeners();
  }

  @override
  void dispose() {
    _sessionTimer?.cancel();
    super.dispose();
  }
}