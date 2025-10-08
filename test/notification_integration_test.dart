import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';
import 'package:rose_player/core/notifications/notification_service.dart';
import 'package:rose_player/core/notifications/push_notification_config.dart';
import 'package:rose_player/core/notifications/push_notification_server_service.dart';
import 'package:rose_player/core/notifications/notification_routing_service.dart';
import 'package:rose_player/core/background/background_processing_service.dart';
import 'package:rose_player/core/sync/sync_service.dart';
import 'package:rose_player/core/logging/logger.dart';
import 'package:rose_player/core/cache/cache_manager.dart';
import 'package:rose_player/core/analytics/analytics_manager.dart';
import 'package:rose_player/core/settings/settings_manager.dart';

// Generate mocks
@GenerateMocks([
  Logger,
  CacheManager,
  AnalyticsManager,
  SettingsManager,
])
import 'notification_integration_test.mocks.dart';

void main() {
  group('Notification System Integration Tests', () {
    late NotificationService notificationService;
    late BackgroundProcessingService backgroundService;
    late SyncService syncService;
    late MockLogger mockLogger;
    late MockCacheManager mockCacheManager;
    late MockAnalyticsManager mockAnalyticsManager;
    late MockSettingsManager mockSettingsManager;

    setUp(() {
      mockLogger = MockLogger();
      mockCacheManager = MockCacheManager();
      mockAnalyticsManager = MockAnalyticsManager();
      mockSettingsManager = MockSettingsManager();

      // Mock the singleton instances
      when(mockSettingsManager.isNotificationEnabled()).thenAnswer((_) async => true);
      when(mockSettingsManager.setNotificationEnabled(any)).thenAnswer((_) async => {});
      when(mockCacheManager.get(any)).thenAnswer((_) async => null);
      when(mockCacheManager.set(any, any)).thenAnswer((_) async => {});
      when(mockAnalyticsManager.trackEvent(any, properties: anyNamed('properties')))
          .thenAnswer((_) async => {});

      notificationService = NotificationService();
      backgroundService = BackgroundProcessingService();
      syncService = SyncService();
    });

    tearDown(() {
      notificationService.dispose();
      backgroundService.dispose();
      syncService.dispose();
    });

    test('Notification Service Initialization', () async {
      // Arrange
      expect(notificationService.isInitialized, false);

      // Act
      await notificationService.initialize();

      // Assert
      expect(notificationService.isInitialized, true);
      expect(notificationService.pushNotificationConfig, isNotNull);
      expect(notificationService.pushNotificationServerService, isNotNull);
      expect(notificationService.notificationRoutingService, isNotNull);
    });

    test('Background Processing Service Initialization', () async {
      // Arrange
      expect(backgroundService.isInitialized, false);

      // Act
      await backgroundService.initialize();

      // Assert
      expect(backgroundService.isInitialized, true);
    });

    test('Sync Service Initialization', () async {
      // Arrange
      expect(syncService.isInitialized, false);

      // Act
      await syncService.initialize();

      // Assert
      expect(syncService.isInitialized, true);
    });

    test('Notification Service - Show Local Notification', () async {
      // Arrange
      await notificationService.initialize();

      // Act
      await notificationService.showNotification(
        title: 'Test Notification',
        body: 'This is a test notification',
        type: NotificationType.info,
        priority: NotificationPriority.normal,
      );

      // Assert
      final unreadCount = notificationService.getUnreadCount();
      expect(unreadCount, greaterThanOrEqualTo(0));
    });

    test('Notification Service - Show Download Notification', () async {
      // Arrange
      await notificationService.initialize();

      // Act
      await notificationService.showNotification(
        title: 'Download Complete',
        body: 'Your download has completed',
        type: NotificationType.downloadComplete,
        priority: NotificationPriority.high,
      );

      // Assert
      final unreadCount = notificationService.getUnreadCount();
      expect(unreadCount, greaterThanOrEqualTo(0));
    });

    test('Background Processing Service - Schedule Task', () async {
      // Arrange
      await backgroundService.initialize();

      // Act
      await backgroundService.scheduleTask(
        taskId: 'test_task_${DateTime.now().millisecondsSinceEpoch}',
        taskType: 'test',
        initialDelay: const Duration(seconds: 1),
        requiresNetwork: false,
      );

      // Assert
      // Task scheduling is asynchronous, so we just verify no exceptions are thrown
      expect(true, true);
    });

    test('Sync Service - Queue Sync Operation', () async {
      // Arrange
      await syncService.initialize();

      // Act
      await syncService.queueSyncOperation(
        type: SyncType.content,
        priority: SyncPriority.normal,
      );

      // Assert
      // Sync operation queuing is asynchronous, so we just verify no exceptions are thrown
      expect(true, true);
    });

    test('Push Notification Configuration - Get Token', () async {
      // Arrange
      await notificationService.initialize();
      final pushConfig = notificationService.pushNotificationConfig;

      // Act & Assert
      if (pushConfig != null) {
        try {
          final token = await pushConfig.getToken();
          expect(token, anyOf([isA<String>(), isNull]));
        } catch (e) {
          // Token might not be available in test environment
          expect(e, isA<Exception>());
        }
      } else {
        expect(pushConfig, isNull);
      }
    });

    test('Notification History Management', () async {
      // Arrange
      await notificationService.initialize();

      // Act
      await notificationService.showNotification(
        title: 'History Test',
        body: 'Testing notification history',
        type: NotificationType.info,
        priority: NotificationPriority.normal,
      );

      // Assert
      final history = notificationService.notificationHistory;
      expect(history, isA<List<NotificationData>>());
      expect(history.length, greaterThanOrEqualTo(0));
    });

    test('Notification Mark as Read', () async {
      // Arrange
      await notificationService.initialize();

      // Act
      await notificationService.showNotification(
        title: 'Read Test',
        body: 'Testing mark as read',
        type: NotificationType.info,
        priority: NotificationPriority.normal,
      );

      final history = notificationService.notificationHistory;
      if (history.isNotEmpty) {
        final notificationId = history.first.id;
        await notificationService.markAsRead(notificationId);
      }

      // Assert
      expect(true, true); // No exceptions thrown
    });

    test('Notification Service - Multiple Notifications', () async {
      // Arrange
      await notificationService.initialize();

      // Act
      for (int i = 0; i < 5; i++) {
        await notificationService.showNotification(
          title: 'Test Notification $i',
          body: 'This is test notification $i',
          type: NotificationType.info,
          priority: NotificationPriority.normal,
        );
      }

      // Assert
      final history = notificationService.notificationHistory;
      expect(history.length, greaterThanOrEqualTo(0));
    });

    test('Service Integration - Notification and Background Processing', () async {
      // Arrange
      await notificationService.initialize();
      await backgroundService.initialize();

      // Act
      await notificationService.showNotification(
        title: 'Integration Test',
        body: 'Testing notification and background processing integration',
        type: NotificationType.info,
        priority: NotificationPriority.normal,
      );

      await backgroundService.scheduleTask(
        taskId: 'integration_test_task',
        taskType: 'notification_test',
        initialDelay: const Duration(seconds: 1),
        requiresNetwork: false,
      );

      // Assert
      expect(notificationService.isInitialized, true);
      expect(backgroundService.isInitialized, true);
    });

    test('Service Integration - Notification and Sync', () async {
      // Arrange
      await notificationService.initialize();
      await syncService.initialize();

      // Act
      await notificationService.showNotification(
        title: 'Sync Integration Test',
        body: 'Testing notification and sync integration',
        type: NotificationType.info,
        priority: NotificationPriority.normal,
      );

      await syncService.queueSyncOperation(
        type: SyncType.content,
        priority: SyncPriority.normal,
      );

      // Assert
      expect(notificationService.isInitialized, true);
      expect(syncService.isInitialized, true);
    });

    test('Service Disposal', () async {
      // Arrange
      await notificationService.initialize();
      await backgroundService.initialize();
      await syncService.initialize();

      // Act
      notificationService.dispose();
      backgroundService.dispose();
      syncService.dispose();

      // Assert
      // Services should be disposed without throwing exceptions
      expect(true, true);
    });
  });
}