import 'dart:async';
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

/// Analytics manager for Rose Player
class AnalyticsManager {
  static final AnalyticsManager _instance = AnalyticsManager._internal();
  factory AnalyticsManager() => _instance;
  AnalyticsManager._internal();

  final Logger _logger = Logger();
  final PerformanceManager _performanceManager = PerformanceManager();
  final SettingsManager _settingsManager = SettingsManager();
  final CacheManager _cacheManager = CacheManager();
  final AppManager _appManager = AppManager();
  
  final StreamController<AnalyticsEvent> _eventController = StreamController<AnalyticsEvent>.broadcast();
  final List<AnalyticsEvent> _eventQueue = [];
  
  bool _isInitialized = false;
  bool _isEnabled = true;
  String _analyticsApiBaseUrl = 'https://analytics.roseplayer.com';
  String _analyticsApiKey = '';
  int _maxQueueSize = 1000;
  Duration _batchSendInterval = const Duration(minutes: 5);
  int _minBatchSize = 10;
  
  Timer? _batchTimer;
  DateTime? _lastBatchSend;
  
  Stream<AnalyticsEvent> get eventStream => _eventController.stream;
  List<AnalyticsEvent> get pendingEvents => List.unmodifiable(_eventQueue);
  bool get isEnabled => _isEnabled;

  /// Initialize the analytics manager
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      await _loadAnalyticsSettings();
      await _setupAnalyticsProviders();
      await _loadPendingEvents();
      
      if (_isEnabled) {
        _startBatchTimer();
      }
      
      _isInitialized = true;
      
      _logger.info('AnalyticsManager initialized successfully');
      _trackEvent(AnalyticsEventType.appInitialized, {
        'timestamp': DateTime.now().toIso8601String(),
        'app_version': _appManager.appVersion,
        'platform': 'flutter',
      });
    } catch (e, stackTrace) {
      _logger.error('Failed to initialize AnalyticsManager', error: e, stackTrace: stackTrace);
    }
  }

  /// Load analytics settings
  Future<void> _loadAnalyticsSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      _isEnabled = prefs.getBool('analytics_enabled') ?? true;
      _analyticsApiBaseUrl = prefs.getString('analytics_api_base_url') ?? _analyticsApiBaseUrl;
      _analyticsApiKey = prefs.getString('analytics_api_key') ?? _analyticsApiKey;
      _maxQueueSize = prefs.getInt('analytics_max_queue_size') ?? 1000;
      _minBatchSize = prefs.getInt('analytics_min_batch_size') ?? 10;
      
      final batchIntervalMinutes = prefs.getInt('analytics_batch_interval_minutes') ?? 5;
      _batchSendInterval = Duration(minutes: batchIntervalMinutes);
      
      _logger.info('Analytics settings loaded successfully');
    } catch (e, stackTrace) {
      _logger.error('Failed to load analytics settings', error: e, stackTrace: stackTrace);
    }
  }

  /// Setup analytics providers
  Future<void> _setupAnalyticsProviders() async {
    try {
      // Initialize analytics providers based on settings
      _logger.info('Analytics providers setup completed');
    } catch (e, stackTrace) {
      _logger.error('Failed to setup analytics providers', error: e, stackTrace: stackTrace);
    }
  }

  /// Load pending events from storage
  Future<void> _loadPendingEvents() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final eventsJson = prefs.getString('pending_analytics_events');
      
      if (eventsJson != null) {
        final List<dynamic> eventsList = jsonDecode(eventsJson);
        _eventQueue.clear();
        
        for (final eventData in eventsList) {
          final event = AnalyticsEvent.fromJson(eventData);
          _eventQueue.add(event);
        }
        
        _logger.info('Loaded ${_eventQueue.length} pending analytics events');
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to load pending events', error: e, stackTrace: stackTrace);
    }
  }

  /// Save pending events to storage
  Future<void> _savePendingEvents() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      if (_eventQueue.isNotEmpty) {
        final eventsJson = jsonEncode(_eventQueue.map((event) => event.toJson()).toList());
        await prefs.setString('pending_analytics_events', eventsJson);
      } else {
        await prefs.remove('pending_analytics_events');
      }
      
      _logger.info('Saved ${_eventQueue.length} pending analytics events');
    } catch (e, stackTrace) {
      _logger.error('Failed to save pending events', error: e, stackTrace: stackTrace);
    }
  }

  /// Start batch timer
  void _startBatchTimer() {
    _batchTimer?.cancel();
    
    _batchTimer = Timer.periodic(_batchSendInterval, (_) {
      _sendBatchEvents();
    });
  }

  /// Stop batch timer
  void _stopBatchTimer() {
    _batchTimer?.cancel();
    _batchTimer = null;
  }

  /// Track event
  void trackEvent(AnalyticsEventType type, Map<String, dynamic> properties) {
    if (!_isEnabled) return;
    
    try {
      _trackEvent(type, properties);
    } catch (e, stackTrace) {
      _logger.error('Failed to track event', error: e, stackTrace: stackTrace);
    }
  }

  /// Internal track event
  void _trackEvent(AnalyticsEventType type, Map<String, dynamic> properties) {
    try {
      final event = AnalyticsEvent(
        type: type,
        properties: properties,
        timestamp: DateTime.now(),
        sessionId: _appManager.sessionId,
        userId: _appManager.currentUser?.id,
        deviceId: _appManager.deviceId,
      );
      
      _eventQueue.add(event);
      
      if (_eventQueue.length >= _minBatchSize) {
        _sendBatchEvents();
      }
      
      _emitEvent(event);
      
      if (_eventQueue.length > _maxQueueSize) {
        // Remove oldest events
        _eventQueue.removeRange(0, _eventQueue.length - _maxQueueSize);
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to create analytics event', error: e, stackTrace: stackTrace);
    }
  }

  /// Send batch events
  Future<void> _sendBatchEvents() async {
    if (_eventQueue.isEmpty) return;
    
    try {
      final eventsToSend = List<AnalyticsEvent>.from(_eventQueue);
      _eventQueue.clear();
      
      final batchData = {
        'events': eventsToSend.map((event) => event.toJson()).toList(),
        'batch_id': _generateBatchId(),
        'sent_at': DateTime.now().toIso8601String(),
        'app_version': _appManager.appVersion,
        'platform': 'flutter',
      };
      
      final response = await http.post(
        Uri.parse('$_analyticsApiBaseUrl/events/batch'),
        headers: {
          'Authorization': 'Bearer $_analyticsApiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(batchData),
      ).timeout(const Duration(seconds: 30));
      
      if (response.statusCode == 200) {
        _lastBatchSend = DateTime.now();
        _logger.info('Sent ${eventsToSend.length} analytics events successfully');
      } else {
        // Put events back in queue
        _eventQueue.insertAll(0, eventsToSend);
        _logger.warning('Failed to send analytics events: ${response.statusCode}');
      }
    } catch (e, stackTrace) {
      // Put events back in queue
      _eventQueue.insertAll(0, eventsToSend);
      _logger.error('Failed to send batch events', error: e, stackTrace: stackTrace);
    }
  }

  /// Generate batch ID
  String _generateBatchId() {
    return 'batch_${DateTime.now().millisecondsSinceEpoch}_${DateTime.now().microsecond}';
  }

  /// Track app launch
  void trackAppLaunch() {
    trackEvent(AnalyticsEventType.appLaunch, {
      'timestamp': DateTime.now().toIso8601String(),
      'app_version': _appManager.appVersion,
      'platform': 'flutter',
      'device_type': _appManager.deviceType,
      'os_version': _appManager.osVersion,
    });
  }

  /// Track app background
  void trackAppBackground() {
    trackEvent(AnalyticsEventType.appBackground, {
      'timestamp': DateTime.now().toIso8601String(),
      'session_duration': _appManager.sessionDuration.inSeconds,
      'app_version': _appManager.appVersion,
    });
  }

  /// Track app foreground
  void trackAppForeground() {
    trackEvent(AnalyticsEventType.appForeground, {
      'timestamp': DateTime.now().toIso8601String(),
      'app_version': _appManager.appVersion,
    });
  }

  /// Track app termination
  void trackAppTermination() {
    trackEvent(AnalyticsEventType.appTermination, {
      'timestamp': DateTime.now().toIso8601String(),
      'session_duration': _appManager.sessionDuration.inSeconds,
      'app_version': _appManager.appVersion,
    });
  }

  /// Track content playback
  void trackContentPlayback({
    required String contentId,
    required String contentTitle,
    required String contentType,
    required Duration duration,
    required double progress,
    required bool isOffline,
    String? quality,
    double? playbackSpeed,
    Map<String, dynamic>? additionalData,
  }) {
    trackEvent(AnalyticsEventType.contentPlayback, {
      'content_id': contentId,
      'content_title': contentTitle,
      'content_type': contentType,
      'duration_seconds': duration.inSeconds,
      'progress': progress,
      'is_offline': isOffline,
      'quality': quality,
      'playback_speed': playbackSpeed,
      'timestamp': DateTime.now().toIso8601String(),
      ...?additionalData,
    });
  }

  /// Track content download
  void trackContentDownload({
    required String contentId,
    required String contentTitle,
    required String contentType,
    required int fileSize,
    required String quality,
    required bool success,
    String? error,
    Map<String, dynamic>? additionalData,
  }) {
    trackEvent(AnalyticsEventType.contentDownload, {
      'content_id': contentId,
      'content_title': contentTitle,
      'content_type': contentType,
      'file_size_bytes': fileSize,
      'quality': quality,
      'success': success,
      'error': error,
      'timestamp': DateTime.now().toIso8601String(),
      ...?additionalData,
    });
  }

  /// Track search
  void trackSearch({
    required String query,
    required String searchType,
    required int resultsCount,
    required Duration searchDuration,
    required bool success,
    Map<String, dynamic>? additionalData,
  }) {
    trackEvent(AnalyticsEventType.search, {
      'query': query,
      'search_type': searchType,
      'results_count': resultsCount,
      'search_duration_ms': searchDuration.inMilliseconds,
      'success': success,
      'timestamp': DateTime.now().toIso8601String(),
      ...?additionalData,
    });
  }

  /// Track user interaction
  void trackUserInteraction({
    required String interactionType,
    required String interactionTarget,
    Map<String, dynamic>? additionalData,
  }) {
    trackEvent(AnalyticsEventType.userInteraction, {
      'interaction_type': interactionType,
      'interaction_target': interactionTarget,
      'timestamp': DateTime.now().toIso8601String(),
      ...?additionalData,
    });
  }

  /// Track error
  void trackError({
    required String errorType,
    required String errorMessage,
    String? errorStackTrace,
    String? errorContext,
    Map<String, dynamic>? additionalData,
  }) {
    trackEvent(AnalyticsEventType.error, {
      'error_type': errorType,
      'error_message': errorMessage,
      'error_stack_trace': errorStackTrace,
      'error_context': errorContext,
      'timestamp': DateTime.now().toIso8601String(),
      'app_version': _appManager.appVersion,
      'platform': 'flutter',
      ...?additionalData,
    });
  }

  /// Track performance
  void trackPerformance({
    required String metricType,
    required double value,
    required String unit,
    Map<String, dynamic>? additionalData,
  }) {
    trackEvent(AnalyticsEventType.performance, {
      'metric_type': metricType,
      'value': value,
      'unit': unit,
      'timestamp': DateTime.now().toIso8601String(),
      'app_version': _appManager.appVersion,
      ...?additionalData,
    });
  }

  /// Track user engagement
  void trackUserEngagement({
    required String engagementType,
    required Duration duration,
    Map<String, dynamic>? additionalData,
  }) {
    trackEvent(AnalyticsEventType.userEngagement, {
      'engagement_type': engagementType,
      'duration_seconds': duration.inSeconds,
      'timestamp': DateTime.now().toIso8601String(),
      ...?additionalData,
    });
  }

  /// Track feature usage
  void trackFeatureUsage({
    required String featureName,
    required String usageType,
    Map<String, dynamic>? additionalData,
  }) {
    trackEvent(AnalyticsEventType.featureUsage, {
      'feature_name': featureName,
      'usage_type': usageType,
      'timestamp': DateTime.now().toIso8601String(),
      ...?additionalData,
    });
  }

  /// Track system event
  void trackSystemEvent({
    required String eventType,
    Map<String, dynamic>? additionalData,
  }) {
    trackEvent(AnalyticsEventType.system, {
      'system_event_type': eventType,
      'timestamp': DateTime.now().toIso8601String(),
      'app_version': _appManager.appVersion,
      'platform': 'flutter',
      ...?additionalData,
    });
  }

  /// Enable analytics
  Future<void> enableAnalytics() async {
    try {
      _isEnabled = true;
      _startBatchTimer();
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('analytics_enabled', true);
      
      _logger.info('Analytics enabled');
      _trackEvent(AnalyticsEventType.analyticsEnabled, {
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (e, stackTrace) {
      _logger.error('Failed to enable analytics', error: e, stackTrace: stackTrace);
    }
  }

  /// Disable analytics
  Future<void> disableAnalytics() async {
    try {
      _isEnabled = false;
      _stopBatchTimer();
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('analytics_enabled', false);
      
      _logger.info('Analytics disabled');
      
      // Clear pending events
      _eventQueue.clear();
      await _savePendingEvents();
    } catch (e, stackTrace) {
      _logger.error('Failed to disable analytics', error: e, stackTrace: stackTrace);
    }
  }

  /// Get analytics summary
  Future<Map<String, dynamic>> getAnalyticsSummary() async {
    try {
      final summary = {
        'total_events_tracked': _eventQueue.length,
        'pending_events': _eventQueue.length,
        'last_batch_send': _lastBatchSend?.toIso8601String(),
        'is_enabled': _isEnabled,
        'batch_interval_minutes': _batchSendInterval.inMinutes,
        'min_batch_size': _minBatchSize,
        'max_queue_size': _maxQueueSize,
      };
      
      return summary;
    } catch (e, stackTrace) {
      _logger.error('Failed to get analytics summary', error: e, stackTrace: stackTrace);
      return {};
    }
  }

  /// Clear analytics data
  Future<void> clearAnalyticsData() async {
    try {
      _eventQueue.clear();
      await _savePendingEvents();
      
      _logger.info('Analytics data cleared');
    } catch (e, stackTrace) {
      _logger.error('Failed to clear analytics data', error: e, stackTrace: stackTrace);
    }
  }

  /// Emit analytics event
  void _emitEvent(AnalyticsEvent event) {
    if (!_eventController.isClosed) {
      _eventController.add(event);
    }
  }

  /// Update app activity
  void updateActivity() {
    _appManager.updateActivity();
  }

  /// Dispose the analytics manager
  Future<void> dispose() async {
    try {
      _stopBatchTimer();
      
      // Send any remaining events
      if (_eventQueue.isNotEmpty) {
        await _sendBatchEvents();
      }
      
      await _savePendingEvents();
      
      if (!_eventController.isClosed) {
        await _eventController.close();
      }
      
      _logger.info('AnalyticsManager disposed successfully');
    } catch (e, stackTrace) {
      _logger.error('Failed to dispose AnalyticsManager', error: e, stackTrace: stackTrace);
    }
  }
}

/// Analytics event
class AnalyticsEvent {
  final AnalyticsEventType type;
  final Map<String, dynamic> properties;
  final DateTime timestamp;
  final String sessionId;
  final String? userId;
  final String deviceId;
  final String eventId;

  AnalyticsEvent({
    required this.type,
    required this.properties,
    required this.timestamp,
    required this.sessionId,
    this.userId,
    required this.deviceId,
  }) : eventId = _generateEventId();

  factory AnalyticsEvent.fromJson(Map<String, dynamic> json) {
    return AnalyticsEvent(
      type: AnalyticsEventType.values.firstWhere(
        (t) => t.name == json['type'],
        orElse: () => AnalyticsEventType.system,
      ),
      properties: Map<String, dynamic>.from(json['properties'] ?? {}),
      timestamp: DateTime.parse(json['timestamp']),
      sessionId: json['session_id'] ?? '',
      userId: json['user_id'],
      deviceId: json['device_id'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'event_id': eventId,
      'type': type.name,
      'properties': properties,
      'timestamp': timestamp.toIso8601String(),
      'session_id': sessionId,
      'user_id': userId,
      'device_id': deviceId,
    };
  }

  static String _generateEventId() {
    return 'event_${DateTime.now().millisecondsSinceEpoch}_${DateTime.now().microsecond}';
  }
}

/// Analytics event type
enum AnalyticsEventType {
  appInitialized,
  appLaunch,
  appBackground,
  appForeground,
  appTermination,
  contentPlayback,
  contentDownload,
  search,
  userInteraction,
  error,
  performance,
  userEngagement,
  featureUsage,
  system,
  analyticsEnabled,
  analyticsDisabled,
}