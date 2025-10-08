import 'dart:async';
import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:dio/dio.dart';
import '../logging/logger.dart';
import '../settings/settings_manager.dart';
import '../analytics/analytics_manager.dart';
import 'notification_service.dart';

/// Configuration class for push notifications
class PushNotificationConfig {
  static const String _serverEndpoint = '/api/notifications/register';
  static const String _unsubscribeEndpoint = '/api/notifications/unsubscribe';
  static const String _notificationChannelId = 'rose_player_notifications';
  static const String _notificationChannelName = 'Rose Player Notifications';
  static const String _notificationChannelDescription = 'Main notification channel for Rose Player';
  static const String _highPriorityChannelId = 'rose_player_high_priority';
  static const String _highPriorityChannelName = 'High Priority Notifications';
  static const String _highPriorityChannelDescription = 'High priority notifications for Rose Player';

  final FirebaseMessaging _firebaseMessaging;
  final FlutterLocalNotificationsPlugin _localNotifications;
  final SettingsManager _settingsManager;
  final AnalyticsManager _analyticsManager;
  final NotificationService _notificationService;
  final Logger _logger;
  
  bool _isInitialized = false;
  String? _deviceToken;
  Timer? _tokenRefreshTimer;

  PushNotificationConfig({
    required FirebaseMessaging firebaseMessaging,
    required FlutterLocalNotificationsPlugin localNotifications,
    required SettingsManager settingsManager,
    required AnalyticsManager analyticsManager,
    required NotificationService notificationService,
    required Logger logger,
  }) : _firebaseMessaging = firebaseMessaging,
       _localNotifications = localNotifications,
       _settingsManager = settingsManager,
       _analyticsManager = analyticsManager,
       _notificationService = notificationService,
       _logger = logger;

  /// Initialize push notifications
  Future<bool> initialize() async {
    try {
      _logger.info('Initializing push notifications');

      // Initialize Firebase
      await Firebase.initializeApp();
      
      // Initialize local notifications
      await _initializeLocalNotifications();
      
      // Configure Firebase Messaging
      await _configureFirebaseMessaging();
      
      // Request permissions
      await _requestPermissions();
      
      // Get device token
      await _getDeviceToken();
      
      // Setup token refresh handler
      _setupTokenRefresh();
      
      _isInitialized = true;
      _logger.info('Push notifications initialized successfully');
      
      return true;
    } catch (e, stackTrace) {
      _logger.error('Failed to initialize push notifications', e, stackTrace);
      return false;
    }
  }

  /// Initialize local notifications
  Future<void> _initializeLocalNotifications() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
      defaultPresentAlert: true,
      defaultPresentBadge: true,
      defaultPresentSound: true,
    );

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    await _localNotifications.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Create notification channels
    await _createNotificationChannels();
  }

  /// Create notification channels for Android
  Future<void> _createNotificationChannels() async {
    const AndroidNotificationChannel mainChannel = AndroidNotificationChannel(
      _notificationChannelId,
      _notificationChannelName,
      description: _notificationChannelDescription,
      importance: Importance.high,
      enableLights: true,
      enableVibration: true,
      playSound: true,
    );

    const AndroidNotificationChannel highPriorityChannel = AndroidNotificationChannel(
      _highPriorityChannelId,
      _highPriorityChannelName,
      description: _highPriorityChannelDescription,
      importance: Importance.max,
      enableLights: true,
      enableVibration: true,
      playSound: true,
      showBadge: true,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(mainChannel);

    await _localNotifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(highPriorityChannel);
  }

  /// Configure Firebase Messaging
  Future<void> _configureFirebaseMessaging() async {
    // Set foreground notification presentation options
    await _firebaseMessaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // Configure notification settings
    await _firebaseMessaging.setNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // Handle background messages
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Handle message opened from terminated state
    FirebaseMessaging.instance.getInitialMessage().then(_handleInitialMessage);

    // Handle message opened from background state
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);
  }

  /// Request notification permissions
  Future<void> _requestPermissions() async {
    final settings = await _firebaseMessaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    _logger.info('Notification permission status: ${settings.authorizationStatus}');
    
    // Track permission request
    _analyticsManager.trackEvent('notification_permission_requested', {
      'status': settings.authorizationStatus.toString(),
      'alert': settings.alert,
      'badge': settings.badge,
      'sound': settings.sound,
    });
  }

  /// Get device token for push notifications
  Future<void> _getDeviceToken() async {
    try {
      final token = await _firebaseMessaging.getToken(
        vapidKey: await _getVapidKey(),
      );

      if (token != null) {
        _deviceToken = token;
        _logger.info('Device token obtained successfully');
        
        // Register token with server
        await _registerTokenWithServer(token);
      } else {
        _logger.warning('Failed to get device token');
      }
    } catch (e, stackTrace) {
      _logger.error('Error getting device token', e, stackTrace);
    }
  }

  /// Setup token refresh handler
  void _setupTokenRefresh() {
    _firebaseMessaging.onTokenRefresh.listen((newToken) async {
      _logger.info('Device token refreshed');
      _deviceToken = newToken;
      
      // Register new token with server
      await _registerTokenWithServer(newToken);
      
      // Track token refresh
      _analyticsManager.trackEvent('notification_token_refreshed');
    });
  }

  /// Register device token with server
  Future<void> _registerTokenWithServer(String token) async {
    try {
      final userId = _settingsManager.getValue<String>('user_id');
      final deviceId = _settingsManager.getValue<String>('device_id');
      final serverUrl = _settingsManager.getValue<String>('server_url');

      if (serverUrl == null || userId == null || deviceId == null) {
        _logger.warning('Missing required parameters for token registration');
        return;
      }

      final dio = Dio();
      final response = await dio.post(
        '$serverUrl$_serverEndpoint',
        data: {
          'user_id': userId,
          'device_id': deviceId,
          'token': token,
          'platform': _getPlatform(),
          'app_version': await _getAppVersion(),
          'timestamp': DateTime.now().toIso8601String(),
        },
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer ${await _getAuthToken()}',
          },
        ),
      );

      if (response.statusCode == 200) {
        _logger.info('Device token registered successfully with server');
        
        // Track successful registration
        _analyticsManager.trackEvent('notification_token_registered', {
          'platform': _getPlatform(),
        });
      } else {
        _logger.warning('Failed to register device token: ${response.statusCode}');
      }
    } catch (e, stackTrace) {
      _logger.error('Error registering device token with server', e, stackTrace);
    }
  }

  /// Unsubscribe from push notifications
  Future<void> unsubscribeFromPushNotifications() async {
    try {
      if (_deviceToken == null) return;

      final serverUrl = _settingsManager.getValue<String>('server_url');
      if (serverUrl == null) return;

      final dio = Dio();
      final response = await dio.post(
        '$serverUrl$_unsubscribeEndpoint',
        data: {
          'token': _deviceToken,
          'timestamp': DateTime.now().toIso8601String(),
        },
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer ${await _getAuthToken()}',
          },
        ),
      );

      if (response.statusCode == 200) {
        _logger.info('Successfully unsubscribed from push notifications');
        
        // Delete token
        await _firebaseMessaging.deleteToken();
        _deviceToken = null;
        
        // Track unsubscription
        _analyticsManager.trackEvent('notification_unsubscribed');
      }
    } catch (e, stackTrace) {
      _logger.error('Error unsubscribing from push notifications', e, stackTrace);
    }
  }

  /// Handle foreground messages
  void _handleForegroundMessage(RemoteMessage message) async {
    _logger.info('Received foreground message: ${message.messageId}');
    
    // Track message reception
    _analyticsManager.trackEvent('notification_received_foreground', {
      'message_id': message.messageId,
      'notification_type': message.data['type'] ?? 'unknown',
    });

    // Show local notification if needed
    if (message.notification != null) {
      await _showLocalNotification(message);
    }

    // Handle data payload
    if (message.data.isNotEmpty) {
      await _handleNotificationData(message.data);
    }
  }

  /// Show local notification for foreground message
  Future<void> _showLocalNotification(RemoteMessage message) async {
    final notification = message.notification!;
    final data = message.data;
    
    // Determine channel based on priority
    final String channelId = data['priority'] == 'high' 
        ? _highPriorityChannelId 
        : _notificationChannelId;

    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelId == _highPriorityChannelId ? _highPriorityChannelName : _notificationChannelName,
      channelDescription: channelId == _highPriorityChannelId 
          ? _highPriorityChannelDescription 
          : _notificationChannelDescription,
      importance: channelId == _highPriorityChannelId 
          ? Importance.max 
          : Importance.high,
      priority: channelId == _highPriorityChannelId 
          ? Priority.high 
          : Priority.defaultPriority,
      enableLights: true,
      enableVibration: true,
      playSound: true,
      ticker: 'Rose Player Notification',
    );

    final iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      sound: 'default',
    );

    final notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _localNotifications.show(
      notification.hashCode,
      notification.title,
      notification.body,
      notificationDetails,
      payload: jsonEncode(data),
    );
  }

  /// Handle notification data payload
  Future<void> _handleNotificationData(Map<String, dynamic> data) async {
    try {
      final notificationType = data['type'] ?? 'general';
      final notificationId = data['id'] ?? DateTime.now().millisecondsSinceEpoch.toString();

      // Add to notification history
      await _notificationService.addToHistory(
        id: notificationId,
        title: data['title'] ?? 'Notification',
        body: data['body'] ?? '',
        type: _parseNotificationType(notificationType),
        priority: _parsePriority(data['priority']),
        data: data,
      );

      // Handle specific notification types
      switch (notificationType) {
        case 'content_update':
          await _handleContentUpdateNotification(data);
          break;
        case 'recommendation':
          await _handleRecommendationNotification(data);
          break;
        case 'system_maintenance':
          await _handleSystemMaintenanceNotification(data);
          break;
        case 'watch_party_invite':
          await _handleWatchPartyInviteNotification(data);
          break;
      }
    } catch (e, stackTrace) {
      _logger.error('Error handling notification data', e, stackTrace);
    }
  }

  /// Handle initial message when app is launched from terminated state
  void _handleInitialMessage(RemoteMessage? message) async {
    if (message != null) {
      _logger.info('App launched from notification: ${message.messageId}');
      
      // Track notification tap
      _analyticsManager.trackEvent('notification_tapped_terminated', {
        'message_id': message.messageId,
        'notification_type': message.data['type'] ?? 'unknown',
      });

      // Handle notification data
      if (message.data.isNotEmpty) {
        await _handleNotificationTap(message.data);
      }
    }
  }

  /// Handle message opened from background state
  void _handleMessageOpenedApp(RemoteMessage message) async {
    _logger.info('Notification tapped from background: ${message.messageId}');
    
    // Track notification tap
    _analyticsManager.trackEvent('notification_tapped_background', {
      'message_id': message.messageId,
      'notification_type': message.data['type'] ?? 'unknown',
    });

    // Handle notification data
    if (message.data.isNotEmpty) {
      await _handleNotificationTap(message.data);
    }
  }

  /// Handle local notification tap
  void _onNotificationTapped(NotificationResponse response) async {
    if (response.payload != null) {
      try {
        final data = jsonDecode(response.payload!);
        await _handleNotificationTap(data);
      } catch (e) {
        _logger.error('Error handling notification tap', e);
      }
    }
  }

  /// Handle notification tap based on type
  Future<void> _handleNotificationTap(Map<String, dynamic> data) async {
    final notificationType = data['type'] ?? 'general';
    
    switch (notificationType) {
      case 'content_update':
        // Navigate to content details
        break;
      case 'recommendation':
        // Navigate to recommended content
        break;
      case 'watch_party_invite':
        // Handle watch party invite
        break;
      case 'system_maintenance':
        // Show maintenance info
        break;
      default:
        // Navigate to main screen
        break;
    }
  }

  /// Handle content update notification
  Future<void> _handleContentUpdateNotification(Map<String, dynamic> data) async {
    // Trigger content sync
    _analyticsManager.trackEvent('content_update_notification_received', {
      'content_id': data['content_id'],
      'update_type': data['update_type'],
    });
  }

  /// Handle recommendation notification
  Future<void> _handleRecommendationNotification(Map<String, dynamic> data) async {
    _analyticsManager.trackEvent('recommendation_notification_received', {
      'recommendation_id': data['recommendation_id'],
      'content_type': data['content_type'],
    });
  }

  /// Handle system maintenance notification
  Future<void> _handleSystemMaintenanceNotification(Map<String, dynamic> data) async {
    _analyticsManager.trackEvent('system_maintenance_notification_received', {
      'maintenance_type': data['maintenance_type'],
      'scheduled_time': data['scheduled_time'],
    });
  }

  /// Handle watch party invite notification
  Future<void> _handleWatchPartyInviteNotification(Map<String, dynamic> data) async {
    _analyticsManager.trackEvent('watch_party_invite_notification_received', {
      'party_id': data['party_id'],
      'inviter_id': data['inviter_id'],
    });
  }

  // Helper methods
  NotificationType _parseNotificationType(String? type) {
    switch (type) {
      case 'download':
        return NotificationType.download;
      case 'sync':
        return NotificationType.sync;
      case 'recommendation':
        return NotificationType.recommendation;
      case 'watch_party':
        return NotificationType.watchParty;
      case 'system':
        return NotificationType.system;
      default:
        return NotificationType.general;
    }
  }

  NotificationPriority _parsePriority(String? priority) {
    switch (priority) {
      case 'low':
        return NotificationPriority.low;
      case 'high':
        return NotificationPriority.high;
      case 'critical':
        return NotificationPriority.critical;
      default:
        return NotificationPriority.normal;
    }
  }

  String _getPlatform() {
    // This should be implemented based on your platform detection logic
    return 'flutter';
  }

  Future<String> _getAppVersion() async {
    // This should be implemented to get the actual app version
    return '1.0.0';
  }

  Future<String?> _getAuthToken() async {
    // This should be implemented to get the authentication token
    return _settingsManager.getValue<String>('auth_token');
  }

  Future<String?> _getVapidKey() async {
    // This should be implemented to get the VAPID key for web push
    return _settingsManager.getValue<String>('vapid_key');
  }

  /// Get current device token
  String? get deviceToken => _deviceToken;

  /// Check if push notifications are initialized
  bool get isInitialized => _isInitialized;

  /// Dispose resources
  void dispose() {
    _tokenRefreshTimer?.cancel();
  }
}

/// Background message handler (must be a top-level function)
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  
  // Handle background message
  // This is a simplified version - in a real app, you'd want to properly
  // initialize your services here
  print('Handling background message: ${message.messageId}');
}