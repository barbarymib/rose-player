import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/notifications/notification_service.dart';
import '../../core/notifications/push_notification_config.dart';
import '../../core/notifications/push_notification_server_service.dart';
import '../../core/notifications/notification_routing_service.dart';
import '../../core/background/background_processing_service.dart';
import '../../core/sync/sync_service.dart';
import '../../core/analytics/analytics_manager.dart';
import '../../core/logging/logger.dart';

/// Test screen for notification system integration
class NotificationTestScreen extends StatefulWidget {
  const NotificationTestScreen({Key? key}) : super(key: key);

  @override
  State<NotificationTestScreen> createState() => _NotificationTestScreenState();
}

class _NotificationTestScreenState extends State<NotificationTestScreen> {
  final NotificationService _notificationService = NotificationService();
  final BackgroundProcessingService _backgroundService = BackgroundProcessingService();
  final SyncService _syncService = SyncService();
  final AnalyticsManager _analyticsManager = AnalyticsManager();
  final Logger _logger = Logger();

  bool _isLoading = false;
  String _status = 'Ready';
  List<String> _testResults = [];
  StreamSubscription? _notificationSubscription;
  StreamSubscription? _backgroundTaskSubscription;

  @override
  void initState() {
    super.initState();
    _setupListeners();
    _runInitialTests();
  }

  @override
  void dispose() {
    _notificationSubscription?.cancel();
    _backgroundTaskSubscription?.cancel();
    super.dispose();
  }

  void _setupListeners() {
    // Listen to notification events
    _notificationSubscription = _notificationService.notificationStream.listen((notification) {
      setState(() {
        _testResults.add('Notification received: ${notification.title} - ${notification.body}');
      });
    });

    // Listen to background task events
    _backgroundTaskSubscription = _backgroundService.taskStream.listen((task) {
      setState(() {
        _testResults.add('Background task: ${task['type']} - ${task['status']}');
      });
    });
  }

  Future<void> _runInitialTests() async {
    setState(() {
      _isLoading = true;
      _status = 'Running initial tests...';
    });

    try {
      // Test notification service
      await _testNotificationService();
      
      // Test background processing
      await _testBackgroundProcessing();
      
      // Test sync service
      await _testSyncService();
      
      setState(() {
        _status = 'Initial tests completed successfully';
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _status = 'Initial tests failed: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _testNotificationService() async {
    try {
      final isInitialized = _notificationService.isInitialized;
      final unreadCount = _notificationService.getUnreadCount();
      
      setState(() {
        _testResults.add('Notification Service Test:');
        _testResults.add('  - Initialized: $isInitialized');
        _testResults.add('  - Unread notifications: $unreadCount');
      });

      // Test push notification services
      final pushConfig = _notificationService.pushNotificationConfig;
      final serverService = _notificationService.pushNotificationServerService;
      final routingService = _notificationService.notificationRoutingService;

      setState(() {
        _testResults.add('Push Notification Services:');
        _testResults.add('  - Push Config: ${pushConfig != null ? 'Available' : 'Not available'}');
        _testResults.add('  - Server Service: ${serverService != null ? 'Available' : 'Not available'}');
        _testResults.add('  - Routing Service: ${routingService != null ? 'Available' : 'Not available'}');
      });
    } catch (e) {
      setState(() {
        _testResults.add('Notification Service Test Failed: $e');
      });
    }
  }

  Future<void> _testBackgroundProcessing() async {
    try {
      final isInitialized = _backgroundService.isInitialized;
      
      setState(() {
        _testResults.add('Background Processing Test:');
        _testResults.add('  - Initialized: $isInitialized');
      });
    } catch (e) {
      setState(() {
        _testResults.add('Background Processing Test Failed: $e');
      });
    }
  }

  Future<void> _testSyncService() async {
    try {
      final isInitialized = _syncService.isInitialized;
      
      setState(() {
        _testResults.add('Sync Service Test:');
        _testResults.add('  - Initialized: $isInitialized');
      });
    } catch (e) {
      setState(() {
        _testResults.add('Sync Service Test Failed: $e');
      });
    }
  }

  Future<void> _sendTestNotification() async {
    setState(() {
      _isLoading = true;
      _status = 'Sending test notification...';
    });

    try {
      await _notificationService.showNotification(
        title: 'Test Notification',
        body: 'This is a test notification from Rose Player',
        type: NotificationType.info,
        priority: NotificationPriority.normal,
      );

      setState(() {
        _status = 'Test notification sent successfully';
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _status = 'Failed to send test notification: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _sendTestDownloadNotification() async {
    setState(() {
      _isLoading = true;
      _status = 'Sending test download notification...';
    });

    try {
      await _notificationService.showNotification(
        title: 'Download Complete',
        body: 'Your download "Test Video" has completed successfully',
        type: NotificationType.downloadComplete,
        priority: NotificationPriority.high,
      );

      setState(() {
        _status = 'Test download notification sent successfully';
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _status = 'Failed to send test download notification: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _scheduleTestBackgroundTask() async {
    setState(() {
      _isLoading = true;
      _status = 'Scheduling test background task...';
    });

    try {
      await _backgroundService.scheduleTask(
        taskId: 'test_task_${DateTime.now().millisecondsSinceEpoch}',
        taskType: 'test',
        initialDelay: const Duration(seconds: 5),
        requiresNetwork: false,
      );

      setState(() {
        _status = 'Test background task scheduled successfully';
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _status = 'Failed to schedule test background task: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _triggerTestSync() async {
    setState(() {
      _isLoading = true;
      _status = 'Triggering test sync...';
    });

    try {
      await _syncService.queueSyncOperation(
        type: SyncType.content,
        priority: SyncPriority.normal,
      );

      setState(() {
        _status = 'Test sync triggered successfully';
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _status = 'Failed to trigger test sync: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _testPushNotificationRegistration() async {
    setState(() {
      _isLoading = true;
      _status = 'Testing push notification registration...';
    });

    try {
      final pushConfig = _notificationService.pushNotificationConfig;
      if (pushConfig != null) {
        final token = await pushConfig.getToken();
        setState(() {
          _testResults.add('Push Notification Token: $token');
          _status = 'Push notification registration test completed';
        });
      } else {
        setState(() {
          _status = 'Push notification configuration not available';
        });
      }
    } catch (e) {
      setState(() {
        _status = 'Push notification registration test failed: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _clearTestResults() async {
    setState(() {
      _testResults.clear();
      _status = 'Test results cleared';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification System Test'),
        backgroundColor: Colors.pink,
      ),
      body: Column(
        children: [
          // Status section
          Container(
            padding: const EdgeInsets.all(16),
            color: _status.contains('Failed') ? Colors.red.withOpacity(0.1) : Colors.green.withOpacity(0.1),
            child: Row(
              children: [
                if (_isLoading)
                  const CircularProgressIndicator()
                else
                  Icon(
                    _status.contains('Failed') ? Icons.error : Icons.check_circle,
                    color: _status.contains('Failed') ? Colors.red : Colors.green,
                  ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    _status,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: _status.contains('Failed') ? Colors.red : Colors.green,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Action buttons
          Container(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  onPressed: _isLoading ? null : _sendTestNotification,
                  icon: const Icon(Icons.notifications),
                  label: const Text('Test Notification'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _isLoading ? null : _sendTestDownloadNotification,
                  icon: const Icon(Icons.download_done),
                  label: const Text('Test Download'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _isLoading ? null : _scheduleTestBackgroundTask,
                  icon: const Icon(Icons.schedule),
                  label: const Text('Test Background'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _isLoading ? null : _triggerTestSync,
                  icon: const Icon(Icons.sync),
                  label: const Text('Test Sync'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purple,
                    foregroundColor: Colors.white,
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _isLoading ? null : _testPushNotificationRegistration,
                  icon: const Icon(Icons.cloud),
                  label: const Text('Test Push'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.pink,
                    foregroundColor: Colors.white,
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _clearTestResults,
                  icon: const Icon(Icons.clear),
                  label: const Text('Clear Results'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),

          // Test results
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Test Results:',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: _testResults.isEmpty
                        ? Center(
                            child: Text(
                              'No test results yet.\nTap a button to run a test.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                color: Colors.grey,
                              ),
                            ),
                          )
                        : ListView.builder(
                            itemCount: _testResults.length,
                            itemBuilder: (context, index) {
                              final result = _testResults[index];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 4),
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Text(
                                    result,
                                    style: Theme.of(context).textTheme.bodyMedium,
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}