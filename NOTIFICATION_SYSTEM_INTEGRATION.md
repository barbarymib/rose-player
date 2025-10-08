# Notification System Integration Guide

This guide provides comprehensive instructions for integrating the notification system into the Rose Player Flutter application.

## Overview

The notification system includes:
- **Push Notifications** via Firebase Cloud Messaging
- **Local Notifications** using flutter_local_notifications
- **Background Processing** with WorkManager
- **Notification History** and Analytics
- **User Preferences** and Settings
- **Cross-platform Support** (Android/iOS/Web)

## Integration Steps

### 1. Update pubspec.yaml

Ensure all required dependencies are included:

```yaml
dependencies:
  # Core notification dependencies
  firebase_core: ^4.1.1
  firebase_messaging: ^16.0.2
  flutter_local_notifications: ^18.0.1
  workmanager: ^0.5.2
  
  # Additional dependencies
  flutter_bloc: ^8.1.3
  get_it: ^7.6.4
  intl: ^0.19.0
  fl_chart: ^0.68.0
  badges: ^3.1.2
```

### 2. Update Main App Configuration

#### Update main.dart

```dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:rose_player/core/notifications/push_notification_config.dart';
import 'package:rose_player/core/notifications/notification_service.dart';
import 'package:rose_player/core/notifications/background_processing_service.dart';
import 'package:rose_player/core/notifications/sync_service.dart';
import 'package:rose_player/injection_container.dart' as di;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase
  await Firebase.initializeApp();
  
  // Initialize dependency injection
  await di.init();
  
  // Initialize notification system
  await _initializeNotificationSystem();
  
  runApp(const MyApp());
}

Future<void> _initializeNotificationSystem() async {
  // Initialize push notifications
  final pushConfig = PushNotificationConfig();
  await pushConfig.initialize();
  
  // Initialize local notifications
  final notificationService = di.sl<NotificationService>();
  await notificationService.initialize();
  
  // Initialize background processing
  final backgroundService = di.sl<BackgroundProcessingService>();
  await backgroundService.initialize();
  
  // Initialize sync service
  final syncService = di.sl<SyncService>();
  await syncService.initialize();
}
```

### 3. Update App Router

#### Create or update app_router.dart

```dart
import 'package:flutter/material.dart';
import 'package:rose_player/presentation/screens/notification_demo_screen.dart';
import 'package:rose_player/presentation/screens/notification_settings_screen.dart';
import 'package:rose_player/presentation/screens/notification_history_screen.dart';
import 'package:rose_player/presentation/screens/notification_analytics_screen.dart';

class AppRouter {
  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case '/notification_demo':
        return MaterialPageRoute(
          builder: (_) => const NotificationDemoScreen(),
        );
        
      case '/notification_settings':
        return MaterialPageRoute(
          builder: (_) => const NotificationSettingsScreen(),
        );
        
      case '/notification_history':
        return MaterialPageRoute(
          builder: (_) => const NotificationHistoryScreen(),
        );
        
      case '/notification_analytics':
        return MaterialPageRoute(
          builder: (_) => const NotificationAnalyticsScreen(),
        );
        
      default:
        return MaterialPageRoute(
          builder: (_) => const HomeScreen(),
        );
    }
  }
}
```

### 4. Update Dependency Injection

#### Update injection_container.dart

```dart
import 'package:get_it/get_it.dart';
import 'package:rose_player/core/notifications/notification_service.dart';
import 'package:rose_player/core/notifications/background_processing_service.dart';
import 'package:rose_player/core/notifications/sync_service.dart';
import 'package:rose_player/core/notifications/push_notification_server_service.dart';
import 'package:rose_player/core/notifications/notification_routing_service.dart';
import 'package:rose_player/core/analytics/analytics_manager.dart';
import 'package:rose_player/core/logging/logger.dart';

final sl = GetIt.instance;

Future<void> init() async {
  // Core services
  sl.registerLazySingleton(() => NotificationService());
  sl.registerLazySingleton(() => BackgroundProcessingService());
  sl.registerLazySingleton(() => SyncService());
  sl.registerLazySingleton(() => PushNotificationServerService());
  sl.registerLazySingleton(() => NotificationRoutingService());
  sl.registerLazySingleton(() => AnalyticsManager());
  sl.registerLazySingleton(() => Logger());
  
  // Additional initialization...
}
```

### 5. Update Main App Widget

#### Update app.dart or main app widget

```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rose_player/presentation/widgets/notification_navigation_widget.dart';
import 'package:rose_player/core/notifications/notification_service.dart';
import 'package:rose_player/injection_container.dart' as di;

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        // Add your bloc providers here
      ],
      child: MaterialApp(
        title: 'Rose Player',
        theme: ThemeData(
          primarySwatch: Colors.blue,
          useMaterial3: true,
        ),
        home: const MainScreen(),
        onGenerateRoute: AppRouter.generateRoute,
      ),
    );
  }
}

class MainScreen extends StatelessWidget {
  const MainScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rose Player'),
        actions: [
          NotificationNavigationWidget(
            showUnreadBadge: true,
            showQuickActions: true,
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: const HomeContent(),
      bottomNavigationBar: const AppBottomNavigation(),
    );
  }
}
```

### 6. Update App Drawer

#### Create or update app_drawer.dart

```dart
import 'package:flutter/material.dart';
import 'package:rose_player/presentation/widgets/notification_navigation_widget.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const DrawerHeader(
            decoration: BoxDecoration(
              color: Colors.blue,
            ),
            child: Text(
              'Rose Player',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.home),
            title: const Text('Home'),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/');
            },
          ),
          const NotificationNavigationDrawerItem(),
          ListTile(
            leading: const Icon(Icons.settings),
            title: const Text('Settings'),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/settings');
            },
          ),
        ],
      ),
    );
  }
}
```

### 7. Update Bottom Navigation

#### Create or update bottom_navigation.dart

```dart
import 'package:flutter/material.dart';
import 'package:rose_player/presentation/widgets/notification_navigation_widget.dart';

class AppBottomNavigation extends StatefulWidget {
  const AppBottomNavigation({super.key});

  @override
  State<AppBottomNavigation> createState() => _AppBottomNavigationState();
}

class _AppBottomNavigationState extends State<AppBottomNavigation> {
  int _selectedIndex = 0;

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });

    switch (index) {
      case 0:
        Navigator.pushNamed(context, '/');
        break;
      case 1:
        Navigator.pushNamed(context, '/search');
        break;
      case 2:
        Navigator.pushNamed(context, '/notifications');
        break;
      case 3:
        Navigator.pushNamed(context, '/profile');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.home),
          label: 'Home',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.search),
          label: 'Search',
        ),
        BottomNavigationBarItem(
          icon: NotificationNavigationBottomItem(),
          label: 'Notifications',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person),
          label: 'Profile',
        ),
      ],
      currentIndex: _selectedIndex,
      selectedItemColor: Theme.of(context).colorScheme.primary,
      onTap: _onItemTapped,
    );
  }
}
```

### 8. Update Settings Screen

#### Add notification settings to your settings screen

```dart
import 'package:flutter/material.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.notifications),
            title: const Text('Notification Settings'),
            subtitle: const Text('Manage notification preferences'),
            trailing: const Icon(Icons.arrow_forward_ios),
            onTap: () {
              Navigator.pushNamed(context, '/notification_settings');
            },
          ),
          ListTile(
            leading: const Icon(Icons.history),
            title: const Text('Notification History'),
            subtitle: const Text('View past notifications'),
            trailing: const Icon(Icons.arrow_forward_ios),
            onTap: () {
              Navigator.pushNamed(context, '/notification_history');
            },
          ),
          ListTile(
            leading: const Icon(Icons.analytics),
            title: const Text('Notification Analytics'),
            subtitle: const Text('View notification statistics'),
            trailing: const Icon(Icons.arrow_forward_ios),
            onTap: () {
              Navigator.pushNamed(context, '/notification_analytics');
            },
          ),
          ListTile(
            leading: const Icon(Icons.bug_report),
            title: const Text('Test Notifications'),
            subtitle: const Text('Test notification functionality'),
            trailing: const Icon(Icons.arrow_forward_ios),
            onTap: () {
              Navigator.pushNamed(context, '/notification_demo');
            },
          ),
        ],
      ),
    );
  }
}
```

### 9. Firebase Configuration

#### Android Configuration (android/app/build.gradle)

```gradle
android {
    defaultConfig {
        // Add this for Firebase
        multiDexEnabled true
    }
}

dependencies {
    implementation 'com.android.support:multidex:1.0.3'
    implementation platform('com.google.firebase:firebase-bom:32.0.0')
    implementation 'com.google.firebase:firebase-messaging'
    implementation 'com.google.firebase:firebase-analytics'
}
```

#### iOS Configuration (ios/Runner/Info.plist)

```xml
<!-- Add for notifications -->
<key>UIBackgroundModes</key>
<array>
    <string>fetch</string>
    <string>remote-notification</string>
</array>

<!-- Add for Firebase -->
<key>FirebaseAppDelegateProxyEnabled</key>
<false/>
<key>FirebaseScreenReportingEnabled</key>
<true/>
```

### 10. Testing Integration

#### Create integration test

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:rose_player/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('notification system integration test', (WidgetTester tester) async {
    app.main();
    await tester.pumpAndSettle();

    // Test notification navigation
    await tester.tap(find.byIcon(Icons.notifications));
    await tester.pumpAndSettle();

    // Verify notification history screen
    expect(find.text('Notification History'), findsOneWidget);

    // Test notification settings
    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();

    // Verify notification settings screen
    expect(find.text('Notification Settings'), findsOneWidget);
  });
}
```

## Common Integration Issues and Solutions

### Issue 1: Firebase Initialization Fails
**Solution**: Ensure Firebase configuration files are properly placed:
- `android/app/google-services.json` for Android
- `ios/Runner/GoogleService-Info.plist` for iOS

### Issue 2: Local Notifications Not Working
**Solution**: Check notification permissions and channels:
```dart
// Request permissions
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

const AndroidInitializationSettings initializationSettingsAndroid =
    AndroidInitializationSettings('@mipmap/ic_launcher');

const InitializationSettings initializationSettings = InitializationSettings(
  android: initializationSettingsAndroid,
);

await flutterLocalNotificationsPlugin.initialize(initializationSettings);
```

### Issue 3: Background Tasks Not Executing
**Solution**: Ensure proper WorkManager configuration:
```dart
await Workmanager().initialize(
  callbackDispatcher,
  isInDebugMode: true, // Set to false in production
);
```

### Issue 4: Navigation Routes Not Found
**Solution**: Verify all routes are properly registered in AppRouter:
```dart
case '/notification_demo':
  return MaterialPageRoute(
    builder: (_) => const NotificationDemoScreen(),
  );
```

## Performance Optimization

### 1. Lazy Loading
Use lazy loading for notification services:
```dart
GetIt.instance.registerLazySingleton(() => NotificationService());
```

### 2. Pagination
Implement pagination for notification history:
```dart
final notifications = await notificationService.getNotificationHistory(
  limit: 20,
  offset: currentPage * 20,
);
```

### 3. Caching
Cache notification data to reduce API calls:
```dart
// Cache notification settings
final cachedSettings = await notificationService.getCachedSettings();
```

## Security Considerations

### 1. API Key Management
Store API keys securely:
```dart
// Use environment variables or secure storage
const String firebaseApiKey = String.fromEnvironment('FIREBASE_API_KEY');
```

### 2. Data Encryption
Encrypt sensitive notification data:
```dart
final encryptedData = await encryptionService.encrypt(notificationData);
```

### 3. Permission Handling
Handle permissions properly:
```dart
final status = await Permission.notification.status;
if (!status.isGranted) {
  await Permission.notification.request();
}
```

## Monitoring and Analytics

### 1. Track Notification Events
```dart
analyticsManager.trackEvent('notification_received', parameters: {
  'type': notification.type.name,
  'priority': notification.priority.name,
});
```

### 2. Monitor Performance
```dart
// Track notification delivery time
final startTime = DateTime.now();
await notificationService.showNotification(notification);
final deliveryTime = DateTime.now().difference(startTime);
analyticsManager.trackEvent('notification_delivery_time', parameters: {
  'duration_ms': deliveryTime.inMilliseconds,
});
```

## Deployment Checklist

- [ ] Firebase configuration files added
- [ ] Notification permissions configured
- [ ] Background processing configured
- [ ] All routes registered
- [ ] Dependency injection configured
- [ ] Analytics tracking implemented
- [ ] Error handling implemented
- [ ] Testing completed
- [ ] Performance optimized
- [ ] Security review completed

## Support and Troubleshooting

For issues and support:
1. Check the troubleshooting guide in FIREBASE_SETUP_GUIDE.md
2. Review the notification system documentation
3. Run the verification script: `flutter run notification_verification.dart`
4. Check logs for detailed error messages
5. Test with the demo screen first

The notification system is now fully integrated and ready for production use!