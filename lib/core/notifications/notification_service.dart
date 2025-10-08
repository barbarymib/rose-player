import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:rose_player/core/logging/logger.dart';
import 'package:rose_player/core/cache/cache_manager.dart';
import 'package:rose_player/core/analytics/analytics_manager.dart';
import 'package:rose_player/core/settings/settings_manager.dart';
import 'push_notification_config.dart';
import 'push_notification_server_service.dart';
import 'notification_routing_service.dart';

/// Types of notifications that can be sent
enum NotificationType {
  downloadComplete,
  downloadProgress,
  downloadFailed,
  newContent,
  recommendation,
  watchPartyInvite,
  systemUpdate,
  reminder,
  error,
  info,
}

/// Priority levels for notifications
enum NotificationPriority {
  low,
  normal,
  high,
  urgent,
}

/// Model for notification data
class NotificationData {
  final String id;
  final NotificationType type;
  final String title;
  final String body;
  final String? imageUrl;
  final Map<String, dynamic>? payload;
  final NotificationPriority priority;
  final DateTime timestamp;
  final bool read;
  final String? actionButtonText;
  final String? actionButtonPayload;

  NotificationData({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    this.imageUrl,
    this.payload,
    this.priority = NotificationPriority.normal,
    DateTime? timestamp,
    this.read = false,
    this.actionButtonText,
    this.actionButtonPayload,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'title': title,
    'body': body,
    'imageUrl': imageUrl,
    'payload': payload,
    'priority': priority.name,
    'timestamp': timestamp.toIso8601String(),
    'read': read,
    'actionButtonText': actionButtonText,
    'actionButtonPayload': actionButtonPayload,
  };

  factory NotificationData.fromJson(Map<String, dynamic> json) => NotificationData(
    id: json['id'],
    type: NotificationType.values.firstWhere((e) => e.name == json['type']),
    title: json['title'],
    body: json['body'],
    imageUrl: json['imageUrl'],
    payload: json['payload'],
    priority: NotificationPriority.values.firstWhere((e) => e.name == json['priority']),
    timestamp: DateTime.parse(json['timestamp']),
    read: json['read'] ?? false,
    actionButtonText: json['actionButtonText'],
    actionButtonPayload: json['actionButtonPayload'],
  );

  NotificationData copyWith({
    String? id,
    NotificationType? type,
    String? title,
    String? body,
    String? imageUrl,
    Map<String, dynamic>? payload,
    NotificationPriority? priority,
    DateTime? timestamp,
    bool? read,
    String? actionButtonText,
    String? actionButtonPayload,
  }) => NotificationData(
    id: id ?? this.id,
    type: type ?? this.type,
    title: title ?? this.title,
    body: body ?? this.body,
    imageUrl: imageUrl ?? this.imageUrl,
    payload: payload ?? this.payload,
    priority: priority ?? this.priority,
    timestamp: timestamp ?? this.timestamp,
    read: read ?? this.read,
    actionButtonText: actionButtonText ?? this.actionButtonText,
    actionButtonPayload: actionButtonPayload ?? this.actionButtonPayload,
  );
}

/// Service for handling notifications (both local and push)
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final Logger _logger = Logger();
  final CacheManager _cacheManager = CacheManager();
  final AnalyticsManager _analyticsManager = AnalyticsManager();
  final SettingsManager _settingsManager = SettingsManager();
  
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  
  PushNotificationConfig? _pushNotificationConfig;
  PushNotificationServerService? _pushNotificationServerService;
  NotificationRoutingService? _notificationRoutingService;
  
  final StreamController<NotificationData> _notificationController = StreamController<NotificationData>.broadcast();
  final List<NotificationData> _notificationHistory = [];
  
  bool _isInitialized = false;
  bool _notificationsEnabled = true;
  int _maxNotificationHistory = 100;
  
  Stream<NotificationData> get notificationStream => _notificationController.stream;
  List<NotificationData> get notificationHistory => List.unmodifiable(_notificationHistory);
  bool get isInitialized => _isInitialized;
  bool get notificationsEnabled => _notificationsEnabled;

  /// Initialize the notification service
  Future<void> initialize() async {
    if (_isInitialized) return;
    
    try {
      _logger.info('Initializing notification service');
      
      // Load settings
      _notificationsEnabled = await _settingsManager.getNotificationEnabled();
      
      // Initialize local notifications
      await _initializeLocalNotifications();
      
      // Initialize Firebase messaging
      await _initializeFirebaseMessaging();
      
      // Initialize push notification configuration
      await _initializePushNotificationConfig();
      
      // Initialize push notification server service
      await _initializePushNotificationServerService();
      
      // Initialize notification routing service
      await _initializeNotificationRoutingService();
      
      // Load notification history
      await _loadNotificationHistory();
      
      _isInitialized = true;
      _logger.info('Notification service initialized successfully');
      
      _analyticsManager.trackEvent(
        AnalyticsEventType.systemEvent,
        properties: {
          'event': 'notification_service_initialized',
          'enabled': _notificationsEnabled,
        },
      );
    } catch (e) {
      _logger.error('Failed to initialize notification service', error: e);
      rethrow;
    }
  }

  /// Initialize push notification configuration
  Future<void> _initializePushNotificationConfig() async {
    try {
      _pushNotificationConfig = PushNotificationConfig();
      await _pushNotificationConfig!.initialize();
      _logger.info('Push notification configuration initialized');
    } catch (e) {
      _logger.error('Failed to initialize push notification configuration', error: e);
    }
  }

  /// Initialize push notification server service
  Future<void> _initializePushNotificationServerService() async {
    try {
      _pushNotificationServerService = PushNotificationServerService();
      await _pushNotificationServerService!.initialize();
      _logger.info('Push notification server service initialized');
    } catch (e) {
      _logger.error('Failed to initialize push notification server service', error: e);
    }
  }

  /// Initialize notification routing service
  Future<void> _initializeNotificationRoutingService() async {
    try {
      _notificationRoutingService = NotificationRoutingService();
      await _notificationRoutingService!.initialize();
      _logger.info('Notification routing service initialized');
    } catch (e) {
      _logger.error('Failed to initialize notification routing service', error: e);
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
    );
    
    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );
    
    await _localNotifications.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _onNotificationResponse,
      onDidReceiveBackgroundNotificationResponse: _onBackgroundNotificationResponse,
    );

    // Create notification channels for Android
    if (defaultTargetPlatform == TargetPlatform.android) {
      await _createNotificationChannels();
    }
  }

  /// Create notification channels for Android
  Future<void> _createNotificationChannels() async {
    const AndroidNotificationChannel downloadChannel = AndroidNotificationChannel(
      'downloads',
      'Downloads',
      description: 'Notifications for download progress and completion',
      importance: Importance.high,
    );

    const AndroidNotificationChannel contentChannel = AndroidNotificationChannel(
      'content_updates',
      'Content Updates',
      description: 'Notifications for new content and recommendations',
      importance: Importance.default_,
    );

    const AndroidNotificationChannel socialChannel = AndroidNotificationChannel(
      'social',
      'Social',
      description: 'Notifications for watch parties and social features',
      importance: Importance.high,
    );

    const AndroidNotificationChannel systemChannel = AndroidNotificationChannel(
      'system',
      'System',
      description: 'System notifications and updates',
      importance: Importance.default_,
    );

    await _localNotifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(downloadChannel);
    await _localNotifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(contentChannel);
    await _localNotifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(socialChannel);
    await _localNotifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(systemChannel);
  }

  /// Initialize Firebase messaging
  Future<void> _initializeFirebaseMessaging() async {
    try {
      // Request permission
      final settings = await _firebaseMessaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        _logger.info('Firebase messaging permission granted');
        
        // Get FCM token
        final token = await _firebaseMessaging.getToken();
        _logger.info('FCM Token: $token');
        
        // Configure message handlers
        FirebaseMessaging.onMessage.listen(_onForegroundMessage);
        FirebaseMessaging.onMessageOpenedApp.listen(_onMessageOpenedApp);
        FirebaseMessaging.onBackgroundMessage(_onBackgroundMessage);
      } else {
        _logger.warning('Firebase messaging permission denied');
      }
    } catch (e) {
      _logger.error('Failed to initialize Firebase messaging', error: e);
    }
  }

  /// Handle foreground messages
  void _onForegroundMessage(RemoteMessage message) {
    _logger.info('Received foreground message: ${message.messageId}');
    _handleRemoteMessage(message);
  }

  /// Handle background messages
  static Future<void> _onBackgroundMessage(RemoteMessage message) async {
    // This method must be static and cannot access instance members
    // We'll handle the message when the app resumes
  }

  /// Handle opened messages
  void _onMessageOpenedApp(RemoteMessage message) {
    _logger.info('Message opened from background: ${message.messageId}');
    _handleRemoteMessage(message);
  }

  /// Handle remote message
  void _handleRemoteMessage(RemoteMessage message) {
    final notificationData = NotificationData(
      id: message.messageId ?? DateTime.now().millisecondsSinceEpoch.toString(),
      type: _getNotificationTypeFromData(message.data),
      title: message.notification?.title ?? 'Rose Player',
      body: message.notification?.body ?? '',
      imageUrl: message.notification?.android?.imageUrl,
      payload: message.data,
      priority: NotificationPriority.high,
    );

    _showNotification(notificationData);
  }

  /// Get notification type from message data
  NotificationType _getNotificationTypeFromData(Map<String, dynamic> data) {
    final typeString = data['type'] as String?;
    return NotificationType.values.firstWhere(
      (type) => type.name == typeString,
      orElse: () => NotificationType.info,
    );
  }

  /// Handle notification response
  static void _onNotificationResponse(NotificationResponse response) {
    // Handle notification tap
    if (response.payload != null) {
      final data = jsonDecode(response.payload!);
      // Navigate to relevant screen or perform action
    }
  }

  /// Handle background notification response
  static void _onBackgroundNotificationResponse(NotificationResponse response) {
    // Handle background notification tap
  }

  /// Show a notification
  Future<void> showNotification({
    required String title,
    required String body,
    NotificationType type = NotificationType.info,
    String? imageUrl,
    Map<String, dynamic>? payload,
    NotificationPriority priority = NotificationPriority.normal,
    String? actionButtonText,
    String? actionButtonPayload,
  }) async {
    if (!_notificationsEnabled) return;

    final notificationData = NotificationData(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: type,
      title: title,
      body: body,
      imageUrl: imageUrl,
      payload: payload,
      priority: priority,
      actionButtonText: actionButtonText,
      actionButtonPayload: actionButtonPayload,
    );

    await _showNotification(notificationData);
  }

  /// Show notification internally
  Future<void> _showNotification(NotificationData notificationData) async {
    try {
      // Add to history
      _addToHistory(notificationData);

      // Show local notification
      await _showLocalNotification(notificationData);

      // Broadcast to stream
      _notificationController.add(notificationData);

      // Track analytics
      _analyticsManager.trackEvent(
        AnalyticsEventType.systemEvent,
        properties: {
          'event': 'notification_shown',
          'type': notificationData.type.name,
          'priority': notificationData.priority.name,
        },
      );
    } catch (e) {
      _logger.error('Failed to show notification', error: e);
    }
  }

  /// Show local notification
  Future<void> _showLocalNotification(NotificationData notificationData) async {
    final androidPlatformChannelSpecifics = AndroidNotificationDetails(
      _getChannelId(notificationData.type),
      _getChannelName(notificationData.type),
      channelDescription: _getChannelDescription(notificationData.type),
      importance: _getImportance(notificationData.priority),
      priority: _getPriority(notificationData.priority),
      showWhen: true,
      when: notificationData.timestamp.millisecondsSinceEpoch,
      styleInformation: notificationData.imageUrl != null
          ? BigPictureStyleInformation(
              notificationData.imageUrl!,
              hideExpandedLargeIcon: true,
            )
          : null,
    );

    final iOSPlatformChannelSpecifics = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      badgeNumber: 1,
    );

    final platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
      iOS: iOSPlatformChannelSpecifics,
    );

    await _localNotifications.show(
      notificationData.id.hashCode,
      notificationData.title,
      notificationData.body,
      platformChannelSpecifics,
      payload: jsonEncode(notificationData.toJson()),
    );
  }

  /// Get channel ID for notification type
  String _getChannelId(NotificationType type) {
    switch (type) {
      case NotificationType.downloadComplete:
      case NotificationType.downloadProgress:
      case NotificationType.downloadFailed:
        return 'downloads';
      case NotificationType.newContent:
      case NotificationType.recommendation:
        return 'content_updates';
      case NotificationType.watchPartyInvite:
        return 'social';
      case NotificationType.systemUpdate:
      case NotificationType.reminder:
      case NotificationType.error:
      case NotificationType.info:
        return 'system';
    }
  }

  /// Get channel name for notification type
  String _getChannelName(NotificationType type) {
    switch (type) {
      case NotificationType.downloadComplete:
      case NotificationType.downloadProgress:
      case NotificationType.downloadFailed:
        return 'Downloads';
      case NotificationType.newContent:
      case NotificationType.recommendation:
        return 'Content Updates';
      case NotificationType.watchPartyInvite:
        return 'Social';
      case NotificationType.systemUpdate:
      case NotificationType.reminder:
      case NotificationType.error:
      case NotificationType.info:
        return 'System';
    }
  }

  /// Get channel description for notification type
  String _getChannelDescription(NotificationType type) {
    switch (type) {
      case NotificationType.downloadComplete:
      case NotificationType.downloadProgress:
      case NotificationType.downloadFailed:
        return 'Notifications for download progress and completion';
      case NotificationType.newContent:
      case NotificationType.recommendation:
        return 'Notifications for new content and recommendations';
      case NotificationType.watchPartyInvite:
        return 'Notifications for watch parties and social features';
      case NotificationType.systemUpdate:
      case NotificationType.reminder:
      case NotificationType.error:
      case NotificationType.info:
        return 'System notifications and updates';
    }
  }

  /// Get importance for priority
  Importance _getImportance(NotificationPriority priority) {
    switch (priority) {
      case NotificationPriority.low:
        return Importance.low;
      case NotificationPriority.normal:
        return Importance.default_;
      case NotificationPriority.high:
        return Importance.high;
      case NotificationPriority.urgent:
        return Importance.max;
    }
  }

  /// Get priority for priority
  Priority _getPriority(NotificationPriority priority) {
    switch (priority) {
      case NotificationPriority.low:
        return Priority.low;
      case NotificationPriority.normal:
        return Priority.default_;
      case NotificationPriority.high:
        return Priority.high;
      case NotificationPriority.urgent:
        return Priority.max;
    }
  }

  /// Add notification to history
  void _addToHistory(NotificationData notificationData) {
    _notificationHistory.insert(0, notificationData);
    
    // Limit history size
    if (_notificationHistory.length > _maxNotificationHistory) {
      _notificationHistory.removeRange(_maxNotificationHistory, _notificationHistory.length);
    }
    
    // Save to cache
    _saveNotificationHistory();
  }

  /// Load notification history
  Future<void> _loadNotificationHistory() async {
    try {
      final cachedData = await _cacheManager.get('notification_history');
      if (cachedData != null) {
        final List<dynamic> historyList = jsonDecode(cachedData);
        _notificationHistory.clear();
        _notificationHistory.addAll(
          historyList.map((item) => NotificationData.fromJson(item)).toList(),
        );
      }
    } catch (e) {
      _logger.error('Failed to load notification history', error: e);
    }
  }

  /// Save notification history
  Future<void> _saveNotificationHistory() async {
    try {
      final historyJson = jsonEncode(_notificationHistory.map((n) => n.toJson()).toList());
      await _cacheManager.set('notification_history', historyJson);
    } catch (e) {
      _logger.error('Failed to save notification history', error: e);
    }
  }

  /// Mark notification as read
  Future<void> markAsRead(String notificationId) async {
    final index = _notificationHistory.indexWhere((n) => n.id == notificationId);
    if (index != -1) {
      _notificationHistory[index] = _notificationHistory[index].copyWith(read: true);
      await _saveNotificationHistory();
    }
  }

  /// Mark all notifications as read
  Future<void> markAllAsRead() async {
    for (int i = 0; i < _notificationHistory.length; i++) {
      _notificationHistory[i] = _notificationHistory[i].copyWith(read: true);
    }
    await _saveNotificationHistory();
  }

  /// Clear notification history
  Future<void> clearHistory() async {
    _notificationHistory.clear();
    await _saveNotificationHistory();
  }

  /// Enable/disable notifications
  Future<void> setNotificationsEnabled(bool enabled) async {
    _notificationsEnabled = enabled;
    await _settingsManager.setNotificationEnabled(enabled);
    
    _analyticsManager.trackEvent(
      AnalyticsEventType.settingsChanged,
      properties: {
        'setting': 'notifications_enabled',
        'value': enabled,
      },
    );
  }

  /// Get unread notification count
  int getUnreadCount() {
    return _notificationHistory.where((n) => !n.read).length;
  }

  /// Get push notification configuration
  PushNotificationConfig? get pushNotificationConfig => _pushNotificationConfig;

  /// Get push notification server service
  PushNotificationServerService? get pushNotificationServerService => _pushNotificationServerService;

  /// Get notification routing service
  NotificationRoutingService? get notificationRoutingService => _notificationRoutingService;

  /// Dispose resources
  void dispose() {
    _pushNotificationConfig?.dispose();
    _pushNotificationServerService?.dispose();
    _notificationRoutingService?.dispose();
    _notificationController.close();
  }
}