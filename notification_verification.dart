import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'lib/core/logging/logger.dart';
import 'lib/core/notifications/notification_service.dart';
import 'lib/core/background/background_processing_service.dart';
import 'lib/core/sync/sync_service.dart';

/// Quick verification script for notification system setup
class NotificationSystemVerification {
  static final Logger _logger = Logger();
  static final NotificationService _notificationService = NotificationService();
  static final BackgroundProcessingService _backgroundService = BackgroundProcessingService();
  static final SyncService _syncService = SyncService();

  /// Run complete verification
  static Future<Map<String, dynamic>> runVerification() async {
    _logger.info('Starting notification system verification');
    
    final results = <String, dynamic>{};
    
    try {
      // 1. Verify Firebase initialization
      results['firebase_initialization'] = await _verifyFirebaseInitialization();
      
      // 2. Verify notification service
      results['notification_service'] = await _verifyNotificationService();
      
      // 3. Verify background service
      results['background_service'] = await _verifyBackgroundService();
      
      // 4. Verify sync service
      results['sync_service'] = await _verifySyncService();
      
      // 5. Verify push notification configuration
      results['push_configuration'] = await _verifyPushConfiguration();
      
      // 6. Test local notification
      results['local_notification_test'] = await _testLocalNotification();
      
      // 7. Test background task
      results['background_task_test'] = await _testBackgroundTask();
      
      // 8. Test sync operation
      results['sync_operation_test'] = await _testSyncOperation();
      
      // Summary
      results['overall_status'] = _calculateOverallStatus(results);
      results['timestamp'] = DateTime.now().toIso8601String();
      
      _logger.info('Verification completed. Overall status: ${results['overall_status']}');
      return results;
      
    } catch (e, stackTrace) {
      _logger.error('Verification failed', e, stackTrace);
      results['error'] = e.toString();
      results['overall_status'] = 'failed';
      return results;
    }
  }

  /// Verify Firebase initialization
  static Future<Map<String, dynamic>> _verifyFirebaseInitialization() async {
    try {
      final firebaseApp = Firebase.app();
      final messaging = FirebaseMessaging.instance;
      
      // Check if Firebase is initialized
      final isInitialized = firebaseApp != null;
      
      // Get FCM token
      String? token;
      try {
        token = await messaging.getToken();
      } catch (e) {
        _logger.warning('Failed to get FCM token: $e');
      }
      
      // Check notification settings
      final settings = await messaging.getNotificationSettings();
      
      return {
        'status': 'success',
        'firebase_initialized': isInitialized,
        'fcm_token': token ?? 'not_available',
        'notification_settings': {
          'authorization_status': settings.authorizationStatus.toString(),
          'alert': settings.alert,
          'badge': settings.badge,
          'sound': settings.sound,
        },
        'message': 'Firebase initialization verified successfully',
      };
    } catch (e) {
      return {
        'status': 'failed',
        'error': e.toString(),
        'message': 'Firebase initialization verification failed',
      };
    }
  }

  /// Verify notification service
  static Future<Map<String, dynamic>> _verifyNotificationService() async {
    try {
      if (!_notificationService.isInitialized) {
        await _notificationService.initialize();
      }
      
      final history = _notificationService.notificationHistory;
      final isEnabled = _notificationService.notificationsEnabled;
      
      return {
        'status': 'success',
        'service_initialized': _notificationService.isInitialized,
        'notifications_enabled': isEnabled,
        'history_count': history.length,
        'push_config_available': _notificationService.pushNotificationConfig != null,
        'server_service_available': _notificationService.pushNotificationServerService != null,
        'routing_service_available': _notificationService.notificationRoutingService != null,
        'message': 'Notification service verified successfully',
      };
    } catch (e) {
      return {
        'status': 'failed',
        'error': e.toString(),
        'message': 'Notification service verification failed',
      };
    }
  }

  /// Verify background service
  static Future<Map<String, dynamic>> _verifyBackgroundService() async {
    try {
      await _backgroundService.initialize();
      
      return {
        'status': 'success',
        'service_initialized': true,
        'message': 'Background service verified successfully',
      };
    } catch (e) {
      return {
        'status': 'failed',
        'error': e.toString(),
        'message': 'Background service verification failed',
      };
    }
  }

  /// Verify sync service
  static Future<Map<String, dynamic>> _verifySyncService() async {
    try {
      await _syncService.initialize();
      
      return {
        'status': 'success',
        'service_initialized': true,
        'message': 'Sync service verified successfully',
      };
    } catch (e) {
      return {
        'status': 'failed',
        'error': e.toString(),
        'message': 'Sync service verification failed',
      };
    }
  }

  /// Verify push notification configuration
  static Future<Map<String, dynamic>> _verifyPushConfiguration() async {
    try {
      final pushConfig = _notificationService.pushNotificationConfig;
      
      if (pushConfig == null) {
        return {
          'status': 'failed',
          'message': 'Push notification configuration not available',
        };
      }
      
      // Check if we can get device token
      String? deviceToken;
      try {
        deviceToken = await pushConfig.getDeviceToken();
      } catch (e) {
        _logger.warning('Failed to get device token: $e');
      }
      
      return {
        'status': 'success',
        'configuration_available': true,
        'device_token': deviceToken ?? 'not_available',
        'message': 'Push configuration verified successfully',
      };
    } catch (e) {
      return {
        'status': 'failed',
        'error': e.toString(),
        'message': 'Push configuration verification failed',
      };
    }
  }

  /// Test local notification
  static Future<Map<String, dynamic>> _testLocalNotification() async {
    try {
      final testId = 'verification_test_${DateTime.now().millisecondsSinceEpoch}';
      
      await _notificationService.showNotification(
        id: testId,
        title: 'Verification Test',
        body: 'This is a test notification from verification script',
        type: NotificationType.info,
        priority: NotificationPriority.normal,
      );
      
      // Wait a moment for the notification to be processed
      await Future.delayed(Duration(seconds: 1));
      
      return {
        'status': 'success',
        'test_id': testId,
        'message': 'Local notification test completed',
      };
    } catch (e) {
      return {
        'status': 'failed',
        'error': e.toString(),
        'message': 'Local notification test failed',
      };
    }
  }

  /// Test background task
  static Future<Map<String, dynamic>> _testBackgroundTask() async {
    try {
      final taskId = 'verification_task_${DateTime.now().millisecondsSinceEpoch}';
      
      await _backgroundService.scheduleTask(
        taskId: taskId,
        taskType: 'verification_test',
        initialDelay: Duration(seconds: 5),
        requiresNetwork: false,
      );
      
      return {
        'status': 'success',
        'task_id': taskId,
        'message': 'Background task test scheduled',
      };
    } catch (e) {
      return {
        'status': 'failed',
        'error': e.toString(),
        'message': 'Background task test failed',
      };
    }
  }

  /// Test sync operation
  static Future<Map<String, dynamic>> _testSyncOperation() async {
    try {
      await _syncService.queueSyncOperation(
        type: SyncType.content,
        priority: SyncPriority.low,
      );
      
      return {
        'status': 'success',
        'message': 'Sync operation test queued',
      };
    } catch (e) {
      return {
        'status': 'failed',
        'error': e.toString(),
        'message': 'Sync operation test failed',
      };
    }
  }

  /// Calculate overall status
  static String _calculateOverallStatus(Map<String, dynamic> results) {
    final statuses = <String>[];
    
    // Check individual test statuses
    if (results['firebase_initialization']?['status'] == 'success') statuses.add('firebase');
    if (results['notification_service']?['status'] == 'success') statuses.add('notifications');
    if (results['background_service']?['status'] == 'success') statuses.add('background');
    if (results['sync_service']?['status'] == 'success') statuses.add('sync');
    if (results['push_configuration']?['status'] == 'success') statuses.add('push');
    if (results['local_notification_test']?['status'] == 'success') statuses.add('local_test');
    if (results['background_task_test']?['status'] == 'success') statuses.add('bg_test');
    if (results['sync_operation_test']?['status'] == 'success') statuses.add('sync_test');
    
    if (statuses.length >= 6) {
      return 'excellent';
    } else if (statuses.length >= 4) {
      return 'good';
    } else if (statuses.length >= 2) {
      return 'fair';
    } else {
      return 'poor';
    }
  }

  /// Display verification results
  static Widget buildVerificationResults(Map<String, dynamic> results) {
    return Card(
      margin: EdgeInsets.all(16),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Notification System Verification',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            _buildStatusChip(results['overall_status'] ?? 'unknown'),
            SizedBox(height: 16),
            _buildTestResult('Firebase', results['firebase_initialization']),
            _buildTestResult('Notification Service', results['notification_service']),
            _buildTestResult('Background Service', results['background_service']),
            _buildTestResult('Sync Service', results['sync_service']),
            _buildTestResult('Push Configuration', results['push_configuration']),
            _buildTestResult('Local Notification Test', results['local_notification_test']),
            _buildTestResult('Background Task Test', results['background_task_test']),
            _buildTestResult('Sync Operation Test', results['sync_operation_test']),
            if (results['error'] != null) ...[
              SizedBox(height: 8),
              Text(
                'Error: ${results['error']}',
                style: TextStyle(color: Colors.red),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static Widget _buildStatusChip(String status) {
    Color color;
    IconData icon;
    
    switch (status) {
      case 'excellent':
        color = Colors.green;
        icon = Icons.check_circle;
        break;
      case 'good':
        color = Colors.blue;
        icon = Icons.info;
        break;
      case 'fair':
        color = Colors.orange;
        icon = Icons.warning;
        break;
      case 'poor':
        color = Colors.red;
        icon = Icons.error;
        break;
      default:
        color = Colors.grey;
        icon = Icons.help;
    }
    
    return Chip(
      backgroundColor: color.withOpacity(0.1),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          SizedBox(width: 4),
          Text(status.toUpperCase(), style: TextStyle(color: color)),
        ],
      ),
    );
  }

  static Widget _buildTestResult(String name, Map<String, dynamic>? result) {
    if (result == null) return SizedBox.shrink();
    
    final status = result['status'] ?? 'unknown';
    final icon = status == 'success' ? Icons.check_circle : Icons.error;
    final color = status == 'success' ? Colors.green : Colors.red;
    
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          SizedBox(width: 8),
          Text(name),
          Spacer(),
          if (result['message'] != null)
            Tooltip(
              message: result['message'],
              child: Icon(Icons.info_outline, size: 16, color: Colors.grey),
            ),
        ],
      ),
    );
  }
}

/// Usage example in your app
class VerificationScreen extends StatefulWidget {
  @override
  _VerificationScreenState createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  Map<String, dynamic>? _verificationResults;
  bool _isVerifying = false;

  Future<void> _runVerification() async {
    setState(() {
      _isVerifying = true;
      _verificationResults = null;
    });

    try {
      final results = await NotificationSystemVerification.runVerification();
      setState(() {
        _verificationResults = results;
        _isVerifying = false;
      });
    } catch (e) {
      setState(() {
        _isVerifying = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Notification System Verification')),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            ElevatedButton(
              onPressed: _isVerifying ? null : _runVerification,
              child: Text(_isVerifying ? 'Verifying...' : 'Run Verification'),
            ),
            SizedBox(height: 16),
            if (_verificationResults != null)
              NotificationSystemVerification.buildVerificationResults(_verificationResults!),
          ],
        ),
      ),
    );
  }
}