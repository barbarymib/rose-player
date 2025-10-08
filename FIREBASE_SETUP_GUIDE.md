# Firebase Setup Guide for Rose Player

This guide will help you set up Firebase for the Rose Player notification system.

## Prerequisites

- Flutter SDK installed (3.10.0 or higher)
- Firebase account
- Access to Firebase Console
- Android Studio (for Android setup)
- Xcode (for iOS setup)

## Step 1: Create Firebase Project

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Click "Create Project"
3. Enter project name: "Rose Player"
4. Enable Google Analytics (optional)
5. Click "Create Project"

## Step 2: Add Android App

1. In Firebase Console, click "Add app"
2. Select Android icon
3. Register app with package name: `com.rose.rose_player`
4. Download `google-services.json`
5. Place `google-services.json` in `android/app/` directory

### Android Configuration

Update `android/build.gradle`:

```gradle
buildscript {
    dependencies {
        classpath 'com.google.gms:google-services:4.4.0'
    }
}
```

Update `android/app/build.gradle`:

```gradle
apply plugin: 'com.google.gms.google-services'

android {
    defaultConfig {
        minSdkVersion 21
        targetSdkVersion 34
    }
}

dependencies {
    implementation platform('com.google.firebase:firebase-bom:32.7.0')
    implementation 'com.google.firebase:firebase-messaging'
    implementation 'com.google.firebase:firebase-analytics'
}
```

## Step 3: Add iOS App

1. In Firebase Console, click "Add app"
2. Select iOS icon
3. Register app with bundle ID: `com.rose.rosePlayer`
4. Download `GoogleService-Info.plist`
5. Place `GoogleService-Info.plist` in `ios/Runner/` directory

### iOS Configuration

Update `ios/Runner/Info.plist`:

```xml
<key>FirebaseAppDelegateProxyEnabled</key>
<false/>
<key>FirebaseScreenReportingEnabled</key>
<true/>
```

Enable capabilities in Xcode:
1. Open `ios/Runner.xcworkspace`
2. Select Runner target
3. Go to "Signing & Capabilities"
4. Add "Push Notifications" capability
5. Add "Background Modes" capability
6. Enable "Remote notifications" and "Background fetch"

## Step 4: Upload APNs Authentication Key

1. Go to [Apple Developer Account](https://developer.apple.com/)
2. Create APNs authentication key (if not exists)
3. In Firebase Console, go to Project Settings > Cloud Messaging
4. Upload APNs authentication key
5. Enter Key ID and Team ID

## Step 5: Configure Notification Channels

The app automatically creates notification channels. You can customize them in `PushNotificationConfig` class:

```dart
// Main notification channel
const String _notificationChannelId = 'rose_player_notifications';
const String _notificationChannelName = 'Rose Player Notifications';
const String _notificationChannelDescription = 'Main notification channel for Rose Player';

// High priority channel
const String _highPriorityChannelId = 'rose_player_high_priority';
const String _highPriorityChannelName = 'High Priority Notifications';
const String _highPriorityChannelDescription = 'High priority notifications for Rose Player';
```

## Step 6: Server Configuration

Update server endpoints in `PushNotificationServerService`:

```dart
static const String _baseUrl = 'https://your-api-server.com/api';
static const String _registerEndpoint = '/notifications/register';
static const String _unregisterEndpoint = '/notifications/unregister';
```

## Step 7: Test Notifications

Use the built-in test screen:

1. Navigate to Settings > Notification Test
2. Test different notification types
3. Verify push notification registration
4. Check notification history

## Step 8: Run the App

```bash
# Clean and get dependencies
flutter clean
flutter pub get

# Run on Android
flutter run

# Run on iOS (requires macOS and Xcode)
cd ios && pod install && cd ..
flutter run -d ios
```

## Troubleshooting

### Android Issues

**Google Services not available:**
- Ensure Google Play Services is installed on device
- Check `google-services.json` is in correct location

**Notification not showing:**
- Check notification permissions in app settings
- Verify notification channels are created

### iOS Issues

**APNs not working:**
- Verify APNs authentication key is uploaded
- Check bundle ID matches Firebase configuration
- Ensure capabilities are enabled in Xcode

**Simulator limitations:**
- Push notifications don't work on iOS simulators
- Use a real device for testing

### Common Issues

**Firebase initialization failed:**
- Check internet connection
- Verify Firebase configuration files
- Check Firebase console for errors

**Token registration failed:**
- Verify server endpoints are accessible
- Check authentication tokens
- Review server logs

## Security Considerations

1. **API Keys**: Never commit API keys to version control
2. **Server Communication**: Use HTTPS for all server communications
3. **User Privacy**: Respect user notification preferences
4. **Data Protection**: Encrypt sensitive notification data

## Monitoring

Use Firebase Console to monitor:
- Message delivery rates
- User engagement
- Error reports
- Analytics data

## Next Steps

1. Configure server-side notification sending
2. Set up notification analytics
3. Implement advanced features (rich media, actions)
4. Test on multiple devices and OS versions

For more information, see the [Notification System Documentation](NOTIFICATION_SYSTEM.md).