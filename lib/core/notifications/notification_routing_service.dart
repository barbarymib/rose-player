import 'dart:convert';
import 'package:go_router/go_router.dart';
import '../logging/logger.dart';
import '../analytics/analytics_manager.dart';
import 'notification_service.dart';

/// Notification routing service for handling notification taps and deep linking
class NotificationRoutingService {
  final GoRouter _router;
  final AnalyticsManager _analyticsManager;
  final NotificationService _notificationService;
  final Logger _logger;

  NotificationRoutingService({
    required GoRouter router,
    required AnalyticsManager analyticsManager,
    required NotificationService notificationService,
    required Logger logger,
  }) : _router = router,
       _analyticsManager = analyticsManager,
       _notificationService = notificationService,
       _logger = logger;

  /// Handle notification tap
  Future<void> handleNotificationTap(Map<String, dynamic> notificationData) async {
    try {
      _logger.info('Handling notification tap with data: $notificationData');

      // Extract notification type and ID
      final notificationType = notificationData['type'] ?? 'general';
      final notificationId = notificationData['id'];
      
      // Track notification tap
      _analyticsManager.trackEvent('notification_tapped', {
        'notification_type': notificationType,
        'notification_id': notificationId,
        'timestamp': DateTime.now().toIso8601String(),
      });

      // Mark notification as read if it has an ID
      if (notificationId != null) {
        await _notificationService.markAsRead(notificationId);
      }

      // Handle routing based on notification type
      await _handleRoutingByType(notificationType, notificationData);
      
    } catch (e, stackTrace) {
      _logger.error('Error handling notification tap', e, stackTrace);
      
      // Fallback to home screen
      _router.go('/');
    }
  }

  /// Handle routing based on notification type
  Future<void> _handleRoutingByType(String type, Map<String, dynamic> data) async {
    switch (type) {
      case 'content_update':
        await _handleContentUpdateRouting(data);
        break;
      case 'recommendation':
        await _handleRecommendationRouting(data);
        break;
      case 'watch_party_invite':
        await _handleWatchPartyInviteRouting(data);
        break;
      case 'download_complete':
        await _handleDownloadCompleteRouting(data);
        break;
      case 'sync_complete':
        await _handleSyncCompleteRouting(data);
        break;
      case 'system_maintenance':
        await _handleSystemMaintenanceRouting(data);
        break;
      case 'subscription_reminder':
        await _handleSubscriptionReminderRouting(data);
        break;
      case 'live_event':
        await _handleLiveEventRouting(data);
        break;
      default:
        await _handleGeneralRouting(data);
        break;
    }
  }

  /// Handle content update notification routing
  Future<void> _handleContentUpdateRouting(Map<String, dynamic> data) async {
    final contentId = data['content_id'];
    final contentType = data['content_type'] ?? 'video';
    final updateType = data['update_type'] ?? 'general';

    if (contentId != null) {
      // Navigate to content details
      switch (contentType) {
        case 'video':
        case 'movie':
        case 'series':
          _router.push('/content/$contentId');
          break;
        case 'channel':
          _router.push('/channel/$contentId');
          break;
        case 'playlist':
          _router.push('/playlist/$contentId');
          break;
        default:
          _router.push('/content/$contentId');
      }

      // Track content update navigation
      _analyticsManager.trackEvent('content_update_notification_navigated', {
        'content_id': contentId,
        'content_type': contentType,
        'update_type': updateType,
      });
    } else {
      // Fallback to content library
      _router.push('/content');
    }
  }

  /// Handle recommendation notification routing
  Future<void> _handleRecommendationRouting(Map<String, dynamic> data) async {
    final recommendationId = data['recommendation_id'];
    final contentId = data['content_id'];
    final recommendationType = data['recommendation_type'] ?? 'content';

    if (contentId != null) {
      // Navigate to recommended content
      _router.push('/content/$contentId');
      
      _analyticsManager.trackEvent('recommendation_notification_navigated', {
        'recommendation_id': recommendationId,
        'content_id': contentId,
        'recommendation_type': recommendationType,
      });
    } else if (recommendationId != null) {
      // Navigate to recommendations screen
      _router.push('/recommendations');
      
      _analyticsManager.trackEvent('recommendation_notification_navigated', {
        'recommendation_id': recommendationId,
        'recommendation_type': recommendationType,
      });
    } else {
      // Fallback to home screen
      _router.go('/');
    }
  }

  /// Handle watch party invite notification routing
  Future<void> _handleWatchPartyInviteRouting(Map<String, dynamic> data) async {
    final partyId = data['party_id'];
    final inviterId = data['inviter_id'];
    final contentId = data['content_id'];

    if (partyId != null) {
      // Navigate to watch party join screen
      _router.push('/watch-party/join/$partyId');
      
      _analyticsManager.trackEvent('watch_party_invite_notification_navigated', {
        'party_id': partyId,
        'inviter_id': inviterId,
        'content_id': contentId,
      });
    } else {
      // Fallback to watch parties screen
      _router.push('/watch-parties');
    }
  }

  /// Handle download complete notification routing
  Future<void> _handleDownloadCompleteRouting(Map<String, dynamic> data) async {
    final downloadId = data['download_id'];
    final contentId = data['content_id'];
    final contentType = data['content_type'] ?? 'video';

    if (contentId != null) {
      // Navigate to downloaded content
      _router.push('/downloads/$contentId');
      
      _analyticsManager.trackEvent('download_complete_notification_navigated', {
        'download_id': downloadId,
        'content_id': contentId,
        'content_type': contentType,
      });
    } else {
      // Fallback to downloads screen
      _router.push('/downloads');
    }
  }

  /// Handle sync complete notification routing
  Future<void> _handleSyncCompleteRouting(Map<String, dynamic> data) async {
    final syncType = data['sync_type'] ?? 'general';
    final syncId = data['sync_id'];

    switch (syncType) {
      case 'content':
        _router.push('/content');
        break;
      case 'playlist':
        _router.push('/playlists');
        break;
      case 'epg':
        _router.push('/epg');
        break;
      case 'recommendations':
        _router.push('/recommendations');
        break;
      default:
        _router.push('/settings/sync');
    }

    _analyticsManager.trackEvent('sync_complete_notification_navigated', {
      'sync_type': syncType,
      'sync_id': syncId,
    });
  }

  /// Handle system maintenance notification routing
  Future<void> _handleSystemMaintenanceRouting(Map<String, dynamic> data) async {
    final maintenanceType = data['maintenance_type'] ?? 'scheduled';
    final maintenanceId = data['maintenance_id'];
    final scheduledTime = data['scheduled_time'];

    // Navigate to system status or settings
    _router.push('/settings/system');
    
    _analyticsManager.trackEvent('system_maintenance_notification_navigated', {
      'maintenance_type': maintenanceType,
      'maintenance_id': maintenanceId,
      'scheduled_time': scheduledTime,
    });
  }

  /// Handle subscription reminder notification routing
  Future<void> _handleSubscriptionReminderRouting(Map<String, dynamic> data) async {
    final subscriptionType = data['subscription_type'] ?? 'premium';
    final expiryDate = data['expiry_date'];
    final daysRemaining = data['days_remaining'];

    // Navigate to subscription management
    _router.push('/settings/subscription');
    
    _analyticsManager.trackEvent('subscription_reminder_notification_navigated', {
      'subscription_type': subscriptionType,
      'expiry_date': expiryDate,
      'days_remaining': daysRemaining,
    });
  }

  /// Handle live event notification routing
  Future<void> _handleLiveEventRouting(Map<String, dynamic> data) async {
    final eventId = data['event_id'];
    final channelId = data['channel_id'];
    final eventType = data['event_type'] ?? 'general';

    if (channelId != null) {
      // Navigate to live channel
      _router.push('/live/$channelId');
      
      _analyticsManager.trackEvent('live_event_notification_navigated', {
        'event_id': eventId,
        'channel_id': channelId,
        'event_type': eventType,
      });
    } else if (eventId != null) {
      // Navigate to live events
      _router.push('/live/events');
      
      _analyticsManager.trackEvent('live_event_notification_navigated', {
        'event_id': eventId,
        'event_type': eventType,
      });
    } else {
      // Fallback to live TV
      _router.push('/live');
    }
  }

  /// Handle general notification routing
  Future<void> _handleGeneralRouting(Map<String, dynamic> data) async {
    final targetScreen = data['target_screen'];
    final targetId = data['target_id'];

    if (targetScreen != null) {
      // Navigate to specific screen
      if (targetId != null) {
        _router.push('/$targetScreen/$targetId');
      } else {
        _router.push('/$targetScreen');
      }
      
      _analyticsManager.trackEvent('general_notification_navigated', {
        'target_screen': targetScreen,
        'target_id': targetId,
      });
    } else {
      // Fallback to home screen
      _router.go('/');
      
      _analyticsManager.trackEvent('general_notification_navigated', {
        'target_screen': 'home',
      });
    }
  }

  /// Handle deep link from URL
  Future<void> handleDeepLink(String deepLink) async {
    try {
      _logger.info('Handling deep link: $deepLink');

      // Parse deep link
      final uri = Uri.parse(deepLink);
      final path = uri.path;
      final queryParams = uri.queryParameters;

      // Track deep link navigation
      _analyticsManager.trackEvent('deep_link_received', {
        'path': path,
        'query_params': queryParams.toString(),
      });

      // Handle specific deep link patterns
      if (path.startsWith('/content/')) {
        final contentId = path.split('/').last;
        _router.push('/content/$contentId');
      } else if (path.startsWith('/channel/')) {
        final channelId = path.split('/').last;
        _router.push('/live/$channelId');
      } else if (path.startsWith('/playlist/')) {
        final playlistId = path.split('/').last;
        _router.push('/playlists/$playlistId');
      } else if (path.startsWith('/watch-party/')) {
        final partyId = path.split('/').last;
        _router.push('/watch-party/join/$partyId');
      } else if (path == '/downloads') {
        _router.push('/downloads');
      } else if (path == '/settings') {
        _router.push('/settings');
      } else if (path == '/notifications') {
        _router.push('/notifications');
      } else {
        // Handle query parameters for notification-style deep links
        if (queryParams.containsKey('notification_type')) {
          await handleNotificationTap(queryParams);
        } else {
          // Fallback to home screen
          _router.go('/');
        }
      }
    } catch (e, stackTrace) {
      _logger.error('Error handling deep link', e, stackTrace);
      
      // Fallback to home screen
      _router.go('/');
    }
  }

  /// Parse notification data from JSON string
  Map<String, dynamic>? parseNotificationData(String? jsonString) {
    if (jsonString == null || jsonString.isEmpty) return null;
    
    try {
      return jsonDecode(jsonString);
    } catch (e) {
      _logger.error('Error parsing notification data JSON', e);
      return null;
    }
  }

  /// Create notification deep link
  String createNotificationDeepLink(Map<String, dynamic> notificationData) {
    final notificationType = notificationData['type'] ?? 'general';
    final notificationId = notificationData['id'];
    
    final baseUrl = 'roseplayer://notification';
    final queryParams = <String, String>{};
    
    // Add notification type and ID
    queryParams['notification_type'] = notificationType;
    if (notificationId != null) {
      queryParams['notification_id'] = notificationId.toString();
    }
    
    // Add additional data as query parameters
    notificationData.forEach((key, value) {
      if (key != 'type' && key != 'id') {
        queryParams[key] = value.toString();
      }
    });
    
    final uri = Uri(
      scheme: 'roseplayer',
      host: 'notification',
      queryParameters: queryParams,
    );
    
    return uri.toString();
  }

  /// Get current route
  String? get currentRoute => _router.routerDelegate.currentConfiguration.uri.toString();

  /// Check if a specific route is active
  bool isRouteActive(String route) {
    final currentPath = _router.routerDelegate.currentConfiguration.uri.path;
    return currentPath.startsWith(route);
  }

  /// Navigate to notification settings
  void navigateToNotificationSettings() {
    _router.push('/settings/notifications');
    
    _analyticsManager.trackEvent('notification_settings_navigated', {
      'source': 'notification_routing',
    });
  }

  /// Navigate to notification history
  void navigateToNotificationHistory() {
    _router.push('/notifications/history');
    
    _analyticsManager.trackEvent('notification_history_navigated', {
      'source': 'notification_routing',
    });
  }
}