import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../logging/logger.dart';
import '../performance/performance_manager.dart';
import '../download/download_manager.dart';
import '../offline/offline_playback_manager.dart';
import '../cache/cache_manager.dart';

/// Comprehensive settings manager for Rose Player
class SettingsManager {
  static final SettingsManager _instance = SettingsManager._internal();
  factory SettingsManager() => _instance;
  SettingsManager._internal();

  final Logger _logger = Logger();
  final PerformanceManager _performanceManager = PerformanceManager();
  final DownloadManager _downloadManager = DownloadManager();
  final OfflinePlaybackManager _offlinePlaybackManager = OfflinePlaybackManager();
  final CacheManager _cacheManager = CacheManager();
  final StreamController<SettingsEvent> _eventController = StreamController<SettingsEvent>.broadcast();

  bool _isInitialized = false;
  final Map<String, dynamic> _settings = {};
  final Map<String, dynamic> _defaultSettings = {
    // General Settings
    'app_theme': 'system',
    'language': 'en',
    'auto_play': true,
    'auto_skip_intro': false,
    'auto_skip_credits': false,
    'skip_duration_seconds': 10,
    'playback_speed': 1.0,
    'volume_level': 1.0,
    'brightness_level': 1.0,
    'subtitle_size': 18.0,
    'subtitle_color': '#FFFFFF',
    'subtitle_background_color': '#000000',
    'subtitle_position': 'bottom',
    
    // Video Settings
    'video_quality': 'auto',
    'preferred_resolution': '1080p',
    'enable_hardware_acceleration': true,
    'enable_software_fallback': true,
    'buffer_size_mb': 50,
    'max_buffer_duration_seconds': 120,
    'seek_interval_seconds': 10,
    'enable_chapter_support': true,
    'enable_thumbnail_preview': true,
    
    // Audio Settings
    'audio_quality': 'high',
    'preferred_audio_codec': 'aac',
    'enable_audio_normalization': true,
    'audio_output_device': 'system',
    'enable_audio_visualization': false,
    'audio_delay_ms': 0,
    
    // Network Settings
    'preferred_network_type': 'wifi',
    'enable_data_saver': false,
    'max_download_concurrent': 3,
    'download_quality': 'medium',
    'wifi_only_downloads': true,
    'enable_network_caching': true,
    'network_timeout_seconds': 30,
    
    // Performance Settings
    'enable_performance_optimization': true,
    'memory_optimization_level': 'balanced',
    'cpu_optimization_level': 'balanced',
    'enable_lazy_loading': true,
    'enable_code_splitting': true,
    'max_memory_cache_size_mb': 200,
    'max_disk_cache_size_mb': 1000,
    'cache_expiry_hours': 24,
    
    // Download Settings
    'max_storage_gb': 5,
    'auto_cleanup_enabled': true,
    'auto_cleanup_days': 30,
    'download_location': 'internal',
    'enable_download_notifications': true,
    'download_overwrite_existing': false,
    
    // Parental Controls
    'parental_controls_enabled': false,
    'parental_control_pin': '',
    'content_rating_limit': 'PG-13',
    'enable_time_restrictions': false,
    'daily_screen_time_limit_minutes': 120,
    'bedtime_start': '22:00',
    'bedtime_end': '07:00',
    'blocked_categories': <String>[],
    
    // Accessibility Settings
    'enable_high_contrast': false,
    'enable_large_text': false,
    'enable_screen_reader_support': true,
    'enable_keyboard_navigation': true,
    'enable_voice_commands': false,
    'preferred_font_size': 16.0,
    
    // Privacy Settings
    'enable_analytics': false,
    'enable_crash_reporting': true,
    'enable_usage_tracking': false,
    'data_retention_days': 30,
    'enable_advertising_id': false,
    'enable_personalized_ads': false,
    
    // Notification Settings
    'enable_push_notifications': true,
    'enable_email_notifications': false,
    'enable_download_notifications': true,
    'enable_update_notifications': true,
    'enable_recommendation_notifications': false,
    'notification_sound_enabled': true,
    'notification_vibration_enabled': true,
    
    // Search Settings
    'enable_search_history': true,
    'enable_search_suggestions': true,
    'enable_fuzzy_search': true,
    'search_result_limit': 50,
    'enable_search_filters': true,
    'default_search_type': 'all',
    
    // Playlist Settings
    'enable_auto_play_next': true,
    'enable_shuffle_by_default': false,
    'enable_repeat_by_default': false,
    'enable_crossfade': false,
    'crossfade_duration_seconds': 3,
    'enable_gapless_playback': true,
    
    // Advanced Settings
    'enable_debug_mode': false,
    'enable_verbose_logging': false,
    'enable_experimental_features': false,
    'enable_beta_features': false,
    'auto_update_check_interval_hours': 24,
    'enable_background_sync': true,
  };

  Stream<SettingsEvent> get eventStream => _eventController.stream;

  /// Initialize the settings manager
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      await _loadSettings();
      await _initializeDependencies();
      
      _isInitialized = true;
      _logger.info('SettingsManager initialized successfully');
      
      _emitEvent(SettingsEvent.initialized());
    } catch (e, stackTrace) {
      _logger.error('Failed to initialize SettingsManager', error: e, stackTrace: stackTrace);
    }
  }

  /// Load settings from SharedPreferences
  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Load all settings from SharedPreferences
      for (final key in _defaultSettings.keys) {
        final dynamic value = prefs.get(key);
        if (value != null) {
          _settings[key] = value;
        } else {
          _settings[key] = _defaultSettings[key];
        }
      }
      
      _logger.info('Settings loaded successfully');
    } catch (e, stackTrace) {
      _logger.error('Failed to load settings', error: e, stackTrace: stackTrace);
      
      // Fallback to default settings
      _settings.clear();
      _settings.addAll(Map.from(_defaultSettings));
    }
  }

  /// Initialize dependencies based on settings
  Future<void> _initializeDependencies() async {
    try {
      // Initialize performance manager with settings
      final performanceSettings = PerformanceSettings(
        enableOptimization: getSetting('enable_performance_optimization'),
        memoryOptimizationLevel: getSetting('memory_optimization_level'),
        cpuOptimizationLevel: getSetting('cpu_optimization_level'),
        enableLazyLoading: getSetting('enable_lazy_loading'),
        enableCodeSplitting: getSetting('enable_code_splitting'),
        maxMemoryCacheSize: getSetting('max_memory_cache_size_mb') * 1024 * 1024,
        maxDiskCacheSize: getSetting('max_disk_cache_size_mb') * 1024 * 1024,
        cacheExpiryDuration: Duration(hours: getSetting('cache_expiry_hours')),
      );
      
      await _performanceManager.initialize(performanceSettings);
      
      // Initialize cache manager with settings
      await _cacheManager.initialize(
        maxMemoryCacheSize: getSetting('max_memory_cache_size_mb') * 1024 * 1024,
        maxDiskCacheSize: getSetting('max_disk_cache_size_mb') * 1024 * 1024,
        defaultCacheDuration: Duration(hours: getSetting('cache_expiry_hours')),
      );
      
      // Initialize download manager with settings
      await _downloadManager.initialize();
      
      // Initialize offline playback manager
      await _offlinePlaybackManager.initialize();
      
      _logger.info('Dependencies initialized with settings');
    } catch (e, stackTrace) {
      _logger.error('Failed to initialize dependencies', error: e, stackTrace: stackTrace);
    }
  }

  /// Get setting value
  T getSetting<T>(String key) {
    if (!_settings.containsKey(key)) {
      if (_defaultSettings.containsKey(key)) {
        return _defaultSettings[key] as T;
      }
      throw ArgumentError('Setting key not found: $key');
    }
    return _settings[key] as T;
  }

  /// Set setting value
  Future<bool> setSetting<T>(String key, T value) async {
    try {
      if (!_defaultSettings.containsKey(key)) {
        _logger.warning('Unknown setting key: $key');
        return false;
      }
      
      final oldValue = _settings[key];
      _settings[key] = value;
      
      // Save to SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await _saveSettingToPrefs(prefs, key, value);
      
      // Apply setting changes
      await _applySettingChange(key, value, oldValue);
      
      _emitEvent(SettingsEvent.settingChanged(key, value, oldValue));
      _logger.info('Setting changed: $key = $value');
      
      return true;
    } catch (e, stackTrace) {
      _logger.error('Failed to set setting', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// Save setting to SharedPreferences
  Future<void> _saveSettingToPrefs(SharedPreferences prefs, String key, dynamic value) async {
    try {
      if (value is String) {
        await prefs.setString(key, value);
      } else if (value is int) {
        await prefs.setInt(key, value);
      } else if (value is double) {
        await prefs.setDouble(key, value);
      } else if (value is bool) {
        await prefs.setBool(key, value);
      } else if (value is List<String>) {
        await prefs.setStringList(key, value);
      } else {
        await prefs.setString(key, value.toString());
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to save setting to preferences', error: e, stackTrace: stackTrace);
    }
  }

  /// Apply setting changes
  Future<void> _applySettingChange(String key, dynamic newValue, dynamic oldValue) async {
    try {
      switch (key) {
        // Performance settings
        case 'enable_performance_optimization':
        case 'memory_optimization_level':
        case 'cpu_optimization_level':
        case 'enable_lazy_loading':
        case 'enable_code_splitting':
        case 'max_memory_cache_size_mb':
        case 'max_disk_cache_size_mb':
        case 'cache_expiry_hours':
          await _updatePerformanceSettings();
          break;
          
        // Download settings
        case 'max_storage_gb':
        case 'auto_cleanup_enabled':
        case 'auto_cleanup_days':
        case 'download_quality':
        case 'wifi_only_downloads':
          await _updateDownloadSettings();
          break;
          
        // Theme settings
        case 'app_theme':
          _applyThemeSettings(newValue);
          break;
          
        // Logging settings
        case 'enable_debug_mode':
        case 'enable_verbose_logging':
          _applyLoggingSettings(newValue);
          break;
          
        // Network settings
        case 'enable_network_caching':
        case 'network_timeout_seconds':
          _applyNetworkSettings(newValue);
          break;
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to apply setting change', error: e, stackTrace: stackTrace);
    }
  }

  /// Update performance settings
  Future<void> _updatePerformanceSettings() async {
    try {
      final settings = PerformanceSettings(
        enableOptimization: getSetting('enable_performance_optimization'),
        memoryOptimizationLevel: getSetting('memory_optimization_level'),
        cpuOptimizationLevel: getSetting('cpu_optimization_level'),
        enableLazyLoading: getSetting('enable_lazy_loading'),
        enableCodeSplitting: getSetting('enable_code_splitting'),
        maxMemoryCacheSize: getSetting('max_memory_cache_size_mb') * 1024 * 1024,
        maxDiskCacheSize: getSetting('max_disk_cache_size_mb') * 1024 * 1024,
        cacheExpiryDuration: Duration(hours: getSetting('cache_expiry_hours')),
      );
      
      await _performanceManager.updateOptimizationSettings(settings);
      
      // Update cache manager
      await _cacheManager.updateSettings(
        maxMemoryCacheSize: getSetting('max_memory_cache_size_mb') * 1024 * 1024,
        maxDiskCacheSize: getSetting('max_disk_cache_size_mb') * 1024 * 1024,
        defaultCacheDuration: Duration(hours: getSetting('cache_expiry_hours')),
      );
    } catch (e, stackTrace) {
      _logger.error('Failed to update performance settings', error: e, stackTrace: stackTrace);
    }
  }

  /// Update download settings
  Future<void> _updateDownloadSettings() async {
    try {
      // Settings will be applied when download manager is used
      _logger.info('Download settings updated');
    } catch (e, stackTrace) {
      _logger.error('Failed to update download settings', error: e, stackTrace: stackTrace);
    }
  }

  /// Apply theme settings
  void _applyThemeSettings(String theme) {
    try {
      // Theme will be applied by the app's theme system
      _logger.info('Theme setting applied: $theme');
    } catch (e, stackTrace) {
      _logger.error('Failed to apply theme settings', error: e, stackTrace: stackTrace);
    }
  }

  /// Apply logging settings
  void _applyLoggingSettings(bool enabled) {
    try {
      _logger.updateLoggingSettings(
        debugMode: getSetting('enable_debug_mode'),
        verboseLogging: getSetting('enable_verbose_logging'),
      );
    } catch (e, stackTrace) {
      _logger.error('Failed to apply logging settings', error: e, stackTrace: stackTrace);
    }
  }

  /// Apply network settings
  void _applyNetworkSettings(dynamic value) {
    try {
      // Network settings will be applied by network components
      _logger.info('Network settings applied');
    } catch (e, stackTrace) {
      _logger.error('Failed to apply network settings', error: e, stackTrace: stackTrace);
    }
  }

  /// Reset setting to default
  Future<bool> resetSetting(String key) async {
    try {
      if (!_defaultSettings.containsKey(key)) {
        _logger.warning('Unknown setting key: $key');
        return false;
      }
      
      final oldValue = _settings[key];
      final defaultValue = _defaultSettings[key];
      _settings[key] = defaultValue;
      
      // Save to SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await _saveSettingToPrefs(prefs, key, defaultValue);
      
      // Apply setting changes
      await _applySettingChange(key, defaultValue, oldValue);
      
      _emitEvent(SettingsEvent.settingReset(key, defaultValue));
      _logger.info('Setting reset to default: $key = $defaultValue');
      
      return true;
    } catch (e, stackTrace) {
      _logger.error('Failed to reset setting', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// Reset all settings to defaults
  Future<bool> resetAllSettings() async {
    try {
      final oldSettings = Map<String, dynamic>.from(_settings);
      _settings.clear();
      _settings.addAll(Map.from(_defaultSettings));
      
      // Save all to SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
      
      for (final entry in _settings.entries) {
        await _saveSettingToPrefs(prefs, entry.key, entry.value);
      }
      
      _emitEvent(SettingsEvent.allSettingsReset());
      _logger.info('All settings reset to defaults');
      
      return true;
    } catch (e, stackTrace) {
      _logger.error('Failed to reset all settings', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// Get settings by category
  Map<String, dynamic> getSettingsByCategory(String category) {
    final categorySettings = <String, dynamic>{};
    
    for (final entry in _settings.entries) {
      if (_isSettingInCategory(entry.key, category)) {
        categorySettings[entry.key] = entry.value;
      }
    }
    
    return categorySettings;
  }

  /// Check if setting is in category
  bool _isSettingInCategory(String settingKey, String category) {
    switch (category.toLowerCase()) {
      case 'general':
        return settingKey.contains('theme') || 
               settingKey.contains('language') || 
               settingKey.contains('auto_play') ||
               settingKey.contains('playback_speed') ||
               settingKey.contains('volume') ||
               settingKey.contains('brightness');
               
      case 'video':
        return settingKey.contains('video') || 
               settingKey.contains('resolution') || 
               settingKey.contains('buffer') ||
               settingKey.contains('chapter') ||
               settingKey.contains('thumbnail');
               
      case 'audio':
        return settingKey.contains('audio') || 
               settingKey.contains('codec') || 
               settingKey.contains('normalization') ||
               settingKey.contains('delay');
               
      case 'network':
        return settingKey.contains('network') || 
               settingKey.contains('download') || 
               settingKey.contains('wifi') ||
               settingKey.contains('data_saver');
               
      case 'performance':
        return settingKey.contains('performance') || 
               settingKey.contains('optimization') || 
               settingKey.contains('cache') ||
               settingKey.contains('lazy_loading');
               
      case 'parental':
        return settingKey.contains('parental') || 
               settingKey.contains('content_rating') || 
               settingKey.contains('screen_time') ||
               settingKey.contains('bedtime');
               
      case 'accessibility':
        return settingKey.contains('accessibility') || 
               settingKey.contains('contrast') || 
               settingKey.contains('large_text') ||
               settingKey.contains('screen_reader');
               
      case 'privacy':
        return settingKey.contains('privacy') || 
               settingKey.contains('analytics') || 
               settingKey.contains('tracking') ||
               settingKey.contains('ads');
               
      case 'notifications':
        return settingKey.contains('notification') || 
               settingKey.contains('push') || 
               settingKey.contains('email');
               
      case 'search':
        return settingKey.contains('search') || 
               settingKey.contains('history') || 
               settingKey.contains('suggestions');
               
      case 'playlist':
        return settingKey.contains('playlist') || 
               settingKey.contains('auto_play_next') || 
               settingKey.contains('shuffle') ||
               settingKey.contains('repeat');
               
      case 'advanced':
        return settingKey.contains('debug') || 
               settingKey.contains('experimental') || 
               settingKey.contains('beta') ||
               settingKey.contains('background_sync');
               
      default:
        return false;
    }
  }

  /// Export settings
  Future<String> exportSettings() async {
    try {
      final exportData = {
        'version': '1.0',
        'exported_at': DateTime.now().toIso8601String(),
        'settings': _settings,
      };
      
      return jsonEncode(exportData);
    } catch (e, stackTrace) {
      _logger.error('Failed to export settings', error: e, stackTrace: stackTrace);
      return '{}';
    }
  }

  /// Import settings
  Future<bool> importSettings(String settingsJson) async {
    try {
      final importData = jsonDecode(settingsJson);
      
      if (importData['version'] != '1.0') {
        _logger.warning('Incompatible settings version');
        return false;
      }
      
      final importedSettings = importData['settings'] as Map<String, dynamic>;
      
      // Validate and import settings
      for (final entry in importedSettings.entries) {
        if (_defaultSettings.containsKey(entry.key)) {
          await setSetting(entry.key, entry.value);
        }
      }
      
      _logger.info('Settings imported successfully');
      return true;
    } catch (e, stackTrace) {
      _logger.error('Failed to import settings', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// Dispose the settings manager
  Future<void> dispose() async {
    if (!_eventController.isClosed) {
      await _eventController.close();
    }
  }
}

/// Settings event
class SettingsEvent {
  final SettingsEventType type;
  final dynamic data;

  SettingsEvent._(this.type, this.data);

  factory SettingsEvent.initialized() => SettingsEvent._(SettingsEventType.initialized, null);
  factory SettingsEvent.settingChanged(String key, dynamic newValue, dynamic oldValue) => SettingsEvent._(SettingsEventType.settingChanged, {'key': key, 'newValue': newValue, 'oldValue': oldValue});
  factory SettingsEvent.settingReset(String key, dynamic defaultValue) => SettingsEvent._(SettingsEventType.settingReset, {'key': key, 'defaultValue': defaultValue});
  factory SettingsEvent.allSettingsReset() => SettingsEvent._(SettingsEventType.allSettingsReset, null);
}

/// Settings event type
enum SettingsEventType {
  initialized,
  settingChanged,
  settingReset,
  allSettingsReset,
}

/// Performance settings
class PerformanceSettings {
  final bool enableOptimization;
  final String memoryOptimizationLevel;
  final String cpuOptimizationLevel;
  final bool enableLazyLoading;
  final bool enableCodeSplitting;
  final int maxMemoryCacheSize;
  final int maxDiskCacheSize;
  final Duration cacheExpiryDuration;

  PerformanceSettings({
    required this.enableOptimization,
    required this.memoryOptimizationLevel,
    required this.cpuOptimizationLevel,
    required this.enableLazyLoading,
    required this.enableCodeSplitting,
    required this.maxMemoryCacheSize,
    required this.maxDiskCacheSize,
    required this.cacheExpiryDuration,
  });
}