# Rose Player Notification System

A comprehensive notification and background processing system for the Rose Player Flutter application, designed to handle local notifications, push notifications, background tasks, and content synchronization.

## Overview

The notification system provides a complete solution for managing user notifications, background processing, and content synchronization in the Rose Player app. It supports both local and push notifications with advanced features like notification history, user preferences, and deep linking.

## Architecture

### Core Components

#### 1. Notification Service (`lib/core/notifications/notification_service.dart`)
- **Purpose**: Central service for managing all notifications (local and push)
- **Features**:
  - Local notification scheduling and display
  - Push notification handling via Firebase Cloud Messaging
  - Notification history management
  - User preference management
  - Multiple notification types and priorities
  - Cross-platform support (Android/iOS)

#### 2. Push Notification Configuration (`lib/core/notifications/push_notification_config.dart`)
- **Purpose**: Firebase Cloud Messaging setup and configuration
- **Features**:
  - Firebase initialization
  - Device token management
  - Permission handling
  - Notification channels (Android)
  - Server integration for token registration

#### 3. Push Notification Server Service (`lib/core/notifications/push_notification_server_service.dart`)
- **Purpose**: Backend communication for push notifications
- **Features**:
  - Device registration/unregistration
  - Notification preferences synchronization
  - Notification history fetching
  - Test notification sending
  - Retry logic and error handling

#### 4. Notification Routing Service (`lib/core/notifications/notification_routing_service.dart`)
- **Purpose**: Handle notification taps and deep linking
- **Features**:
  - Deep link navigation
  - Notification type handling
  - Analytics tracking
  - Screen navigation based on notification content

#### 5. Background Processing Service (`lib/core/background/background_processing_service.dart`)
- **Purpose**: Manage background tasks and periodic operations
- **Features**:
  - Task scheduling and execution
  - Network-aware task management
  - Battery optimization
  - Task result reporting
  - Error handling and retry logic

#### 6. Sync Service (`lib/core/sync/sync_service.dart`)
- **Purpose**: Background content synchronization
- **Features**:
  - Content synchronization
  - Playlist updates
  - User data sync
  - Recommendation updates
  - EPG data synchronization
  - Configurable sync intervals

### UI Components

#### 1. Notification Settings Screen (`lib/presentation/screens/notification_settings_screen.dart`)
- **Purpose**: User interface for notification preferences
- **Features**:
  - Enable/disable notifications
  - Notification type configuration
  - Sound and vibration settings
  - Quiet hours configuration
  - Advanced settings

#### 2. Notification History Screen (`lib/presentation/screens/notification_history_screen.dart`)
- **Purpose**: Display and manage notification history
- **Features**:
  - Notification list with filtering
  - Mark as read/unread
  - Delete notifications
  - Search functionality
  - Sorting options

#### 3. Download Notifications Widget (`lib/presentation/widgets/download_notifications_widget.dart`)
- **Purpose**: Display active download notifications
- **Features**:
  - Real-time download progress
  - Download status updates
  - Cancel/pause downloads
  - Download completion notifications

## Features

### Notification Types
- **Download Notifications**: Progress, completion, and failure
- **Content Updates**: New content availability
- **Recommendations**: Personalized content suggestions
- **Watch Party**: Social viewing invitations
- **System Updates**: App updates and maintenance
- **Reminders**: User-set reminders
- **Error Messages**: Application errors
- **Info Messages**: General information

### Notification Priorities
- **Low**: Non-urgent information
- **Normal**: Standard notifications
- **High**: Important updates
- **Urgent**: Critical alerts

### Background Processing
- **Content Sync**: Automatic content updates
- **Playlist Sync**: Playlist synchronization
- **User Data Sync**: User preferences and data
- **Recommendation Sync**: Personalized recommendations
- **EPG Sync**: Electronic Program Guide updates

### Advanced Features
- **Notification Channels**: Android notification channels
- **Quiet Hours**: Configurable quiet periods
- **Notification History**: Complete notification log
- **Deep Linking**: Direct navigation from notifications
- **Analytics Integration**: Comprehensive tracking
- **Error Handling**: Robust error management
- **Retry Logic**: Automatic retry mechanisms

## Integration

### Main App Integration
The notification system is integrated into the main app initialization in `lib/main.dart`:

```dart
// Initialize notification services
await _pushNotificationConfig.initialize();
await _pushNotificationServerService.initialize();
await _notificationRoutingService.initialize();
await _notificationService.initialize();
await _backgroundService.initialize();
```

### Dependencies
Add these dependencies to your `pubspec.yaml`:

```yaml
dependencies:
  firebase_core: ^2.15.1
  firebase_messaging: ^14.7.1
  flutter_local_notifications: ^15.1.1
  workmanager: ^0.5.1
```

### Configuration

#### Firebase Configuration
1. Add your `google-services.json` (Android) and `GoogleService-Info.plist` (iOS)
2. Configure Firebase in your app-level `build.gradle`
3. Set up notification channels in Android

#### Server Configuration
Configure your backend server endpoints in the push notification server service:

```dart
static const String _baseUrl = 'https://your-api-server.com/api';
```

## Usage Examples

### Sending a Local Notification
```dart
final notificationService = NotificationService();
await notificationService.showNotification(
  title: 'Download Complete',
  body: 'Your video has finished downloading',
  type: NotificationType.downloadComplete,
  priority: NotificationPriority.high,
);
```

### Scheduling a Background Task
```dart
final backgroundService = BackgroundProcessingService();
await backgroundService.scheduleTask(
  taskId: 'content_sync_task',
  taskType: 'content_sync',
  initialDelay: Duration(minutes: 30),
  requiresNetwork: true,
);
```

### Queueing a Sync Operation
```dart
final syncService = SyncService();
await syncService.queueSyncOperation(
  type: SyncType.content,
  priority: SyncPriority.normal,
);
```

## Testing

### Test Screen
Use the notification test screen to verify all functionality:

```dart
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => NotificationTestScreen(),
  ),
);
```

### Integration Tests
Run the comprehensive integration tests:

```bash
flutter test test/notification_integration_test.dart
```

## Performance Considerations

### Memory Management
- Notification history is limited to 100 items by default
- Large images are handled efficiently
- Memory cleanup is performed automatically

### Battery Optimization
- Background tasks respect battery constraints
- Network-aware task scheduling
- Configurable sync intervals

### Network Efficiency
- Retry logic with exponential backoff
- Batch operations where possible
- Offline capability

## Security

### Data Protection
- No sensitive data in notifications
- Secure token handling
- Encrypted local storage

### Privacy
- User consent for notifications
- Configurable notification preferences
- Data minimization principles

## Error Handling

### Notification Errors
- Graceful fallback for failed notifications
- User-friendly error messages
- Automatic retry mechanisms

### Background Task Errors
- Task failure reporting
- Automatic retry with backoff
- User notification of critical failures

## Analytics

### Tracking Events
- Notification delivery and interaction
- Background task execution
- Sync operation success/failure
- User preference changes

### Metrics
- Notification engagement rates
- Background task performance
- Sync operation efficiency
- Error rates and types

## Future Enhancements

### Planned Features
- Rich media notifications
- In-app notification center
- Advanced scheduling options
- Machine learning for optimal timing
- Cross-device notification sync

### Improvements
- Enhanced error recovery
- Better performance optimization
- More granular user controls
- Advanced analytics

## Support

For issues and questions:
1. Check the integration tests for examples
2. Review the error logs for detailed information
3. Consult the API documentation
4. Contact the development team

## License

This notification system is part of the Rose Player project and follows the same licensing terms.