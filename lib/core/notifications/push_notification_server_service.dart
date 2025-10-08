import 'dart:convert';
import 'package:dio/dio.dart';
import '../logging/logger.dart';
import '../settings/settings_manager.dart';
import '../analytics/analytics_manager.dart';
import 'notification_service.dart';

/// Server integration service for push notifications
class PushNotificationServerService {
  static const String _baseEndpoint = '/api/notifications';
  static const Duration _requestTimeout = Duration(seconds: 30);
  static const int _maxRetries = 3;
  static const Duration _retryDelay = Duration(seconds: 2);

  final SettingsManager _settingsManager;
  final AnalyticsManager _analyticsManager;
  final NotificationService _notificationService;
  final Logger _logger;
  late final Dio _dio;

  PushNotificationServerService({
    required SettingsManager settingsManager,
    required AnalyticsManager analyticsManager,
    required NotificationService notificationService,
    required Logger logger,
  }) : _settingsManager = settingsManager,
       _analyticsManager = analyticsManager,
       _notificationService = notificationService,
       _logger = logger {
    _dio = Dio(BaseOptions(
      connectTimeout: _requestTimeout,
      receiveTimeout: _requestTimeout,
      sendTimeout: _requestTimeout,
    ));
  }

  /// Get server base URL
  String? get _serverUrl => _settingsManager.getValue<String>('server_url');

  /// Get authentication token
  String? get _authToken => _settingsManager.getValue<String>('auth_token');

  /// Get default headers
  Map<String, String> get _defaultHeaders {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (_authToken != null) 'Authorization': 'Bearer $_authToken',
      'User-Agent': 'RosePlayer/${_getAppVersion()}',
    };
  }

  /// Register device for push notifications
  Future<bool> registerDevice({
    required String deviceToken,
    required String deviceId,
    required String platform,
    Map<String, dynamic>? additionalData,
  }) async {
    try {
      _logger.info('Registering device for push notifications');

      final userId = _settingsManager.getValue<String>('user_id');
      if (userId == null) {
        _logger.warning('User ID not found, cannot register device');
        return false;
      }

      final data = {
        'user_id': userId,
        'device_id': deviceId,
        'device_token': deviceToken,
        'platform': platform,
        'app_version': await _getAppVersion(),
        'os_version': await _getOSVersion(),
        'device_model': await _getDeviceModel(),
        'timezone': DateTime.now().timeZoneName,
        'locale': await _getDeviceLocale(),
        'notification_preferences': await _getNotificationPreferences(),
        if (additionalData != null) ...additionalData,
      };

      final response = await _makeRequest(
        method: 'POST',
        endpoint: '$_baseEndpoint/register',
        data: data,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        _logger.info('Device registered successfully');
        
        // Store registration info
        await _settingsManager.setValue('device_registered', true);
        await _settingsManager.setValue('device_token', deviceToken);
        await _settingsManager.setValue('device_platform', platform);
        
        // Track successful registration
        _analyticsManager.trackEvent('push_notification_device_registered', {
          'platform': platform,
          'success': true,
        });
        
        return true;
      } else {
        _logger.warning('Device registration failed: ${response.statusCode}');
        
        _analyticsManager.trackEvent('push_notification_device_registered', {
          'platform': platform,
          'success': false,
          'error_code': response.statusCode,
        });
        
        return false;
      }
    } catch (e, stackTrace) {
      _logger.error('Error registering device', e, stackTrace);
      
      _analyticsManager.trackEvent('push_notification_device_registered', {
        'platform': platform,
        'success': false,
        'error': e.toString(),
      });
      
      return false;
    }
  }

  /// Unregister device from push notifications
  Future<bool> unregisterDevice({
    required String deviceToken,
    String? reason,
  }) async {
    try {
      _logger.info('Unregistering device from push notifications');

      final data = {
        'device_token': deviceToken,
        'reason': reason ?? 'user_initiated',
        'timestamp': DateTime.now().toIso8601String(),
      };

      final response = await _makeRequest(
        method: 'POST',
        endpoint: '$_baseEndpoint/unregister',
        data: data,
      );

      if (response.statusCode == 200) {
        _logger.info('Device unregistered successfully');
        
        // Clear registration info
        await _settingsManager.setValue('device_registered', false);
        await _settingsManager.remove('device_token');
        await _settingsManager.remove('device_platform');
        
        // Track successful unregistration
        _analyticsManager.trackEvent('push_notification_device_unregistered', {
          'reason': reason ?? 'user_initiated',
          'success': true,
        });
        
        return true;
      } else {
        _logger.warning('Device unregistration failed: ${response.statusCode}');
        
        _analyticsManager.trackEvent('push_notification_device_unregistered', {
          'reason': reason ?? 'user_initiated',
          'success': false,
          'error_code': response.statusCode,
        });
        
        return false;
      }
    } catch (e, stackTrace) {
      _logger.error('Error unregistering device', e, stackTrace);
      
      _analyticsManager.trackEvent('push_notification_device_unregistered', {
        'reason': reason ?? 'user_initiated',
        'success': false,
        'error': e.toString(),
      });
      
      return false;
    }
  }

  /// Update device notification preferences
  Future<bool> updateNotificationPreferences({
    required Map<String, dynamic> preferences,
  }) async {
    try {
      _logger.info('Updating notification preferences');

      final deviceToken = _settingsManager.getValue<String>('device_token');
      if (deviceToken == null) {
        _logger.warning('Device token not found, cannot update preferences');
        return false;
      }

      final data = {
        'device_token': deviceToken,
        'preferences': preferences,
        'timestamp': DateTime.now().toIso8601String(),
      };

      final response = await _makeRequest(
        method: 'PUT',
        endpoint: '$_baseEndpoint/preferences',
        data: data,
      );

      if (response.statusCode == 200) {
        _logger.info('Notification preferences updated successfully');
        
        // Store updated preferences locally
        await _settingsManager.setValue('notification_preferences', preferences);
        
        // Track preference update
        _analyticsManager.trackEvent('notification_preferences_updated', {
          'preferences_count': preferences.length,
          'success': true,
        });
        
        return true;
      } else {
        _logger.warning('Notification preferences update failed: ${response.statusCode}');
        
        _analyticsManager.trackEvent('notification_preferences_updated', {
          'preferences_count': preferences.length,
          'success': false,
          'error_code': response.statusCode,
        });
        
        return false;
      }
    } catch (e, stackTrace) {
      _logger.error('Error updating notification preferences', e, stackTrace);
      
      _analyticsManager.trackEvent('notification_preferences_updated', {
        'preferences_count': preferences.length,
        'success': false,
        'error': e.toString(),
      });
      
      return false;
    }
  }

  /// Get notification history from server
  Future<List<Map<String, dynamic>> getNotificationHistory({
    DateTime? startDate,
    DateTime? endDate,
    int? limit,
    String? type,
  }) async {
    try {
      _logger.info('Fetching notification history from server');

      final params = <String, dynamic>{};
      if (startDate != null) params['start_date'] = startDate.toIso8601String();
      if (endDate != null) params['end_date'] = endDate.toIso8601String();
      if (limit != null) params['limit'] = limit;
      if (type != null) params['type'] = type;

      final response = await _makeRequest(
        method: 'GET',
        endpoint: '$_baseEndpoint/history',
        queryParams: params,
      );

      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        final notifications = data['notifications'] as List<dynamic>;
        
        _logger.info('Retrieved ${notifications.length} notifications from server');
        
        return notifications.cast<Map<String, dynamic>>();
      } else {
        _logger.warning('Failed to get notification history: ${response.statusCode}');
        return [];
      }
    } catch (e, stackTrace) {
      _logger.error('Error getting notification history', e, stackTrace);
      return [];
    }
  }

  /// Mark notification as read on server
  Future<bool> markNotificationAsRead({
    required String notificationId,
  }) async {
    try {
      _logger.info('Marking notification as read: $notificationId');

      final data = {
        'notification_id': notificationId,
        'read_at': DateTime.now().toIso8601String(),
      };

      final response = await _makeRequest(
        method: 'PUT',
        endpoint: '$_baseEndpoint/read',
        data: data,
      );

      if (response.statusCode == 200) {
        _logger.info('Notification marked as read successfully');
        return true;
      } else {
        _logger.warning('Failed to mark notification as read: ${response.statusCode}');
        return false;
      }
    } catch (e, stackTrace) {
      _logger.error('Error marking notification as read', e, stackTrace);
      return false;
    }
  }

  /// Send test notification
  Future<bool> sendTestNotification({
    required String deviceToken,
    String? title,
    String? body,
    Map<String, dynamic>? data,
  }) async {
    try {
      _logger.info('Sending test notification');

      final testData = {
        'device_token': deviceToken,
        'title': title ?? 'Test Notification',
        'body': body ?? 'This is a test notification from Rose Player',
        'data': data ?? {'type': 'test', 'timestamp': DateTime.now().toIso8601String()},
      };

      final response = await _makeRequest(
        method: 'POST',
        endpoint: '$_baseEndpoint/test',
        data: testData,
      );

      if (response.statusCode == 200) {
        _logger.info('Test notification sent successfully');
        
        _analyticsManager.trackEvent('test_notification_sent', {
          'success': true,
        });
        
        return true;
      } else {
        _logger.warning('Failed to send test notification: ${response.statusCode}');
        
        _analyticsManager.trackEvent('test_notification_sent', {
          'success': false,
          'error_code': response.statusCode,
        });
        
        return false;
      }
    } catch (e, stackTrace) {
      _logger.error('Error sending test notification', e, stackTrace);
      
      _analyticsManager.trackEvent('test_notification_sent', {
        'success': false,
        'error': e.toString(),
      });
      
      return false;
    }
  }

  /// Make HTTP request with retry logic
  Future<Response> _makeRequest({
    required String method,
    required String endpoint,
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParams,
  }) async {
    if (_serverUrl == null) {
      throw Exception('Server URL not configured');
    }

    int attempt = 0;
    Exception? lastException;

    while (attempt < _maxRetries) {
      try {
        final url = '$_serverUrl$endpoint';
        
        late Response response;
        
        switch (method.toUpperCase()) {
          case 'GET':
            response = await _dio.get(
              url,
              queryParameters: queryParams,
              options: Options(headers: _defaultHeaders),
            );
            break;
          case 'POST':
            response = await _dio.post(
              url,
              data: data,
              queryParameters: queryParams,
              options: Options(headers: _defaultHeaders),
            );
            break;
          case 'PUT':
            response = await _dio.put(
              url,
              data: data,
              queryParameters: queryParams,
              options: Options(headers: _defaultHeaders),
            );
            break;
          case 'DELETE':
            response = await _dio.delete(
              url,
              data: data,
              queryParameters: queryParams,
              options: Options(headers: _defaultHeaders),
            );
            break;
          default:
            throw Exception('Unsupported HTTP method: $method');
        }

        return response;
      } on DioException catch (e) {
        lastException = e;
        attempt++;
        
        if (attempt < _maxRetries) {
          _logger.warning('Request failed (attempt $attempt), retrying: ${e.message}');
          await Future.delayed(_retryDelay * attempt);
        }
      } catch (e) {
        lastException = Exception(e.toString());
        attempt++;
        
        if (attempt < _maxRetries) {
          _logger.warning('Request failed (attempt $attempt), retrying: $e');
          await Future.delayed(_retryDelay * attempt);
        }
      }
    }

    throw lastException ?? Exception('Request failed after $_maxRetries attempts');
  }

  /// Get notification preferences
  Future<Map<String, dynamic>> _getNotificationPreferences() async {
    return _settingsManager.getValue<Map<String, dynamic>>('notification_preferences') ?? {
      'push_notifications': true,
      'download_notifications': true,
      'sync_notifications': true,
      'recommendation_notifications': true,
      'watch_party_notifications': true,
      'system_notifications': true,
      'quiet_hours_enabled': false,
      'sound_enabled': true,
      'vibration_enabled': true,
    };
  }

  /// Get app version
  Future<String> _getAppVersion() async {
    // This should be implemented to get the actual app version
    return _settingsManager.getValue<String>('app_version') ?? '1.0.0';
  }

  /// Get OS version
  Future<String> _getOSVersion() async {
    // This should be implemented to get the actual OS version
    return _settingsManager.getValue<String>('os_version') ?? 'unknown';
  }

  /// Get device model
  Future<String> _getDeviceModel() async {
    // This should be implemented to get the actual device model
    return _settingsManager.getValue<String>('device_model') ?? 'unknown';
  }

  /// Get device locale
  Future<String> _getDeviceLocale() async {
    // This should be implemented to get the actual device locale
    return _settingsManager.getValue<String>('device_locale') ?? 'en_US';
  }

  /// Dispose resources
  void dispose() {
    _dio.close();
  }
}