import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rose_player/core/notifications/notification_service.dart';
import 'package:rose_player/core/background/background_processing_service.dart';
import 'package:rose_player/core/sync/sync_service.dart';
import 'package:rose_player/core/analytics/analytics_manager.dart';
import 'package:rose_player/core/logging/logger.dart';
import 'package:rose_player/injection_container.dart';

class NotificationDemoScreen extends StatefulWidget {
  const NotificationDemoScreen({Key? key}) : super(key: key);

  @override
  State<NotificationDemoScreen> createState() => _NotificationDemoScreenState();
}

class _NotificationDemoScreenState extends State<NotificationDemoScreen> {
  late final NotificationService _notificationService;
  late final BackgroundProcessingService _backgroundService;
  late final SyncService _syncService;
  late final AnalyticsManager _analyticsManager;
  late final Logger _logger;

  String _status = 'Initializing...';
  bool _isLoading = false;
  String _token = 'Not available';
  List<String> _notificationHistory = [];

  @override
  void initState() {
    super.initState();
    _initializeServices();
  }

  Future<void> _initializeServices() async {
    try {
      _notificationService = sl<NotificationService>();
      _backgroundService = sl<BackgroundProcessingService>();
      _syncService = sl<SyncService>();
      _analyticsManager = sl<AnalyticsManager>();
      _logger = sl<Logger>();

      await _notificationService.initialize();
      await _backgroundService.initialize();
      await _syncService.initialize();

      final token = await _notificationService.getPushNotificationToken();
      final history = await _notificationService.getNotificationHistory();

      setState(() {
        _token = token ?? 'No token available';
        _notificationHistory = history.map((n) => '${n.title}: ${n.body}').toList();
        _status = 'Services initialized successfully';
      });

      _analyticsManager.trackEvent('notification_demo_initialized');
    } catch (e) {
      setState(() {
        _status = 'Initialization failed: $e';
      });
      _logger.e('Failed to initialize notification demo', error: e);
    }
  }

  Future<void> _sendTestNotification(String type) async {
    setState(() {
      _isLoading = true;
      _status = 'Sending $type notification...';
    });

    try {
      switch (type) {
        case 'download_start':
          await _notificationService.showLocalNotification(
            title: 'Download Started',
            body: 'Started downloading "Movie Title" (1.2GB)',
            type: NotificationType.download,
            payload: {'downloadId': '12345', 'contentId': 'movie_123'},
          );
          break;

        case 'download_progress':
          await _notificationService.showLocalNotification(
            title: 'Download Progress',
            body: 'Downloading "Movie Title" - 45% complete (30 mins remaining)',
            type: NotificationType.download,
            payload: {'downloadId': '12345', 'progress': 45},
          );
          break;

        case 'download_complete':
          await _notificationService.showLocalNotification(
            title: 'Download Complete',
            body: '"Movie Title" downloaded successfully! Tap to watch.',
            type: NotificationType.downloadComplete,
            payload: {'downloadId': '12345', 'contentId': 'movie_123'},
          );
          break;

        case 'content_update':
          await _notificationService.showLocalNotification(
            title: 'New Content Available',
            body: '5 new movies and 3 new episodes added to your library',
            type: NotificationType.contentUpdate,
            payload: {'newContentCount': 8},
          );
          break;

        case 'recommendation':
          await _notificationService.showLocalNotification(
            title: 'Recommended for You',
            body: 'Based on your viewing history, you might like "Similar Movie"',
            type: NotificationType.recommendation,
            payload: {'contentId': 'movie_456', 'recommendationId': 'rec_789'},
          );
          break;

        case 'watch_party':
          await _notificationService.showLocalNotification(
            title: 'Watch Party Invitation',
            body: 'John invited you to watch "Movie Title" together',
            type: NotificationType.watchParty,
            payload: {'partyId': 'party_123', 'inviterId': 'user_john'},
          );
          break;

        case 'system_update':
          await _notificationService.showLocalNotification(
            title: 'App Update Available',
            body: 'Version 2.1.0 is available with new features and bug fixes',
            type: NotificationType.systemUpdate,
            payload: {'version': '2.1.0', 'updateUrl': 'https://example.com/update'},
          );
          break;

        case 'reminder':
          await _notificationService.showLocalNotification(
            title: 'Watch Reminder',
            body: 'Don\'t forget to continue watching "Your Show" - Episode 5',
            type: NotificationType.reminder,
            payload: {'contentId': 'show_789', 'episodeId': 'ep_5'},
          );
          break;
      }

      setState(() {
        _status = '$type notification sent successfully';
      });
      _analyticsManager.trackEvent('notification_demo_sent', parameters: {'type': type});
    } catch (e) {
      setState(() {
        _status = 'Failed to send $type notification: $e';
      });
      _logger.e('Failed to send test notification', error: e);
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _scheduleBackgroundTask() async {
    setState(() {
      _isLoading = true;
      _status = 'Scheduling background task...';
    });

    try {
      await _backgroundService.scheduleTask(
        taskName: 'demo_sync_task',
        frequency: const Duration(minutes: 15),
        constraints: const BackgroundTaskConstraints(
          requiresNetworkConnectivity: true,
          requiresBatteryNotLow: true,
          requiresCharging: false,
        ),
      );

      setState(() {
        _status = 'Background task scheduled successfully';
      });
      _analyticsManager.trackEvent('background_task_scheduled');
    } catch (e) {
      setState(() {
        _status = 'Failed to schedule background task: $e';
      });
      _logger.e('Failed to schedule background task', error: e);
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _triggerSync() async {
    setState(() {
      _isLoading = true;
      _status = 'Triggering sync operation...';
    });

    try {
      await _syncService.syncAll();

      setState(() {
        _status = 'Sync operation completed successfully';
      });
      _analyticsManager.trackEvent('sync_triggered');
    } catch (e) {
      setState(() {
        _status = 'Sync operation failed: $e';
      });
      _logger.e('Sync operation failed', error: e);
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _refreshHistory() async {
    try {
      final history = await _notificationService.getNotificationHistory();
      setState(() {
        _notificationHistory = history.map((n) => '${n.title}: ${n.body}').toList();
      });
    } catch (e) {
      _logger.e('Failed to refresh notification history', error: e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification System Demo'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Status Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'System Status',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text('Status: $_status'),
                    const SizedBox(height: 4),
                    Text('Token: ${_token.substring(0, _token.length > 20 ? 20 : _token.length)}...'),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Test Notifications Section
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Test Notifications',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    
                    // Download Notifications
                    Text(
                      'Download Notifications',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        _buildNotificationButton('Start', 'download_start'),
                        _buildNotificationButton('Progress', 'download_progress'),
                        _buildNotificationButton('Complete', 'download_complete'),
                      ],
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Content Notifications
                    Text(
                      'Content Notifications',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        _buildNotificationButton('New Content', 'content_update'),
                        _buildNotificationButton('Recommendation', 'recommendation'),
                        _buildNotificationButton('Watch Party', 'watch_party'),
                        _buildNotificationButton('System Update', 'system_update'),
                        _buildNotificationButton('Reminder', 'reminder'),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Background Tasks Section
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Background Processing',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _isLoading ? null : _scheduleBackgroundTask,
                            icon: const Icon(Icons.schedule),
                            label: const Text('Schedule Task'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _isLoading ? null : _triggerSync,
                            icon: const Icon(Icons.sync),
                            label: const Text('Trigger Sync'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Notification History Section
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Notification History',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        IconButton(
                          onPressed: _refreshHistory,
                          icon: const Icon(Icons.refresh),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_notificationHistory.isEmpty)
                      const Text('No notifications in history')
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: _notificationHistory
                            .take(5)
                            .map((notification) => Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                  child: Text('• $notification'),
                                ))
                            .toList(),
                      ),
                    if (_notificationHistory.length > 5)
                      TextButton(
                        onPressed: _refreshHistory,
                        child: Text('View all ${_notificationHistory.length} notifications'),
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Loading Indicator
            if (_isLoading)
              const Center(
                child: CircularProgressIndicator(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationButton(String label, String type) {
    return ElevatedButton(
      onPressed: _isLoading ? null : () => _sendTestNotification(type),
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        textStyle: const TextStyle(fontSize: 12),
      ),
      child: Text(label),
    );
  }

  @override
  void dispose() {
    super.dispose();
  }
}