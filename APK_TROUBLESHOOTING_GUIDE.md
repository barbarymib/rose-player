# 🔧 APK Build Troubleshooting Guide - Rose Player

## 🚨 Common Build Issues & Solutions

### Issue 1: Flutter Doctor Shows Errors

#### Problem: ❌ Flutter doctor shows missing components
```bash
flutter doctor
# Output shows: ❌ Android toolchain, ❌ Android Studio, etc.
```

#### Solution:
```bash
# Fix Android toolchain
flutter doctor --android-licenses

# Reinstall Android Studio components
# Open Android Studio → SDK Manager → Install missing SDKs

# Update PATH environment variable
# Add to PATH: C:\Users\YourUser\AppData\Local\Android\Sdk\platform-tools
```

---

### Issue 2: Build Fails with "Could not find" Errors

#### Problem: ❌ Missing dependencies or packages
```bash
flutter build apk --release
# Error: Could not find package:flutter_local_notifications
```

#### Solution:
```bash
# Clean and reinstall dependencies
flutter clean
rm -rf pubspec.lock
flutter pub get

# If specific package fails
flutter pub upgrade package_name
flutter pub get
```

---

### Issue 3: Firebase Configuration Errors

#### Problem: ❌ Firebase/Google Services errors
```bash
# Error: Missing google-services.json
# Error: Firebase app initialization failed
```

#### Solution:
```bash
# 1. Download google-services.json from Firebase Console
# 2. Place in android/app/

# 3. Verify Firebase setup
cd android
./gradlew clean
./gradlew build

# 4. Check Google Services plugin
# Ensure android/build.gradle has:
# classpath 'com.google.gms:google-services:4.4.0'
```

---

### Issue 4: Signing/Keystore Issues

#### Problem: ❌ APK signing fails
```bash
# Error: Keystore file not found
# Error: Invalid keystore format
# Error: Wrong key password
```

#### Solution:
```bash
# Create new keystore if needed
keytool -genkey -v -keystore release-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias release-key

# Verify keystore
keytool -list -v -keystore release-keystore.jks

# Check key.properties file
echo "storePassword=yourpassword
keyPassword=yourpassword
keyAlias=release-key
storeFile=release-keystore.jks" > android/key.properties
```

---

### Issue 5: Out of Memory During Build

#### Problem: ❌ Build fails with memory errors
```bash
# Error: GC overhead limit exceeded
# Error: Java heap space
```

#### Solution:
```bash
# Increase Gradle memory
# Create or edit android/gradle.properties:
echo "org.gradle.jvmargs=-Xmx4g -XX:MaxPermSize=512m -XX:+HeapDumpOnOutOfMemoryError -Dfile.encoding=UTF-8
org.gradle.parallel=true
org.gradle.configureondemand=true
org.gradle.daemon=true" >> android/gradle.properties

# Restart Gradle daemon
cd android
./gradlew --stop
```

---

### Issue 6: Notification System Not Working

#### Problem: ❌ Notifications not showing
```bash
# Notification verification fails
# Notifications don't appear on device
```

#### Solution:
```bash
# Check Android manifest permissions
cat android/app/src/main/AndroidManifest.xml
# Ensure these permissions exist:
# <uses-permission android:name="android.permission.VIBRATE" />
# <uses-permission android:name="android.permission.WAKE_LOCK" />

# Test notification system
dart run notification_verification.dart

# Check notification channels
# Ensure notification channels are created in code
```

---

### Issue 7: APK Size Too Large

#### Problem: ❌ APK > 25MB
```bash
# APK size: 35MB (too large)
```

#### Solution:
```bash
# Enable code shrinking
# In android/app/build.gradle:
android {
    buildTypes {
        release {
            minifyEnabled true
            shrinkResources true
            proguardFiles getDefaultProguardFile('proguard-android.txt'), 'proguard-rules.pro'
        }
    }
}

# Build with obfuscation
flutter build apk --release --obfuscate --split-debug-info=debug-info

# Check what's taking space
unzip -l build/app/outputs/flutter-apk/app-release.apk | sort -k3 -n | tail -20
```

---

### Issue 8: Build Takes Too Long

#### Problem: ❌ Build time > 10 minutes
```bash
# Build stuck or very slow
```

#### Solution:
```bash
# Enable parallel builds
# In android/gradle.properties:
echo "org.gradle.parallel=true
org.gradle.configureondemand=true" >> android/gradle.properties

# Use faster build variants
flutter build apk --release --target-platform android-arm64

# Clear Gradle cache if needed
cd android
./gradlew cleanBuildCache
```

---

### Issue 9: Device Compatibility Issues

#### Problem: ❌ APK won't install on device
```bash
# Error: App not installed
# Error: Parse error
```

#### Solution:
```bash
# Check minimum SDK version
# In android/app/build.gradle:
android {
    defaultConfig {
        minSdkVersion 21  # Android 5.0+
        targetSdkVersion 34
    }
}

# Build for specific architecture
flutter build apk --release --target-platform android-arm64

# Check device architecture
adb shell getprop ro.product.cpu.abi
```

---

### Issue 10: Notification Permissions Denied

#### Problem: ❌ Notifications blocked by system
```bash
# Notifications not appearing
# Permission denied errors
```

#### Solution:
```bash
# Request permissions properly
# In AndroidManifest.xml:
# <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />

# For Android 13+
# Request runtime permission
# Add to notification service initialization

# Check notification settings
# Settings → Apps → Rose Player → Notifications → Allow
```

---

## 🛠️ Emergency Recovery Commands

### Nuclear Option - Complete Reset
```bash
# Complete clean reset
flutter clean
rm -rf android/.gradle
rm -rf android/app/build
rm -rf pubspec.lock
flutter pub get
flutter pub upgrade
flutter build apk --release
```

### Gradle Issues
```bash
# Reset Gradle
cd android
./gradlew clean
./gradlew build --refresh-dependencies
./gradlew assembleRelease
```

### Flutter Issues
```bash
# Reset Flutter
cd ..
flutter clean
flutter pub cache repair
flutter doctor
flutter build apk --release
```

## 🔍 Diagnostic Commands

### System Health Check
```bash
# Complete system check
echo "=== Flutter Doctor ==="
flutter doctor -v

echo "=== Java Version ==="
java -version

echo "=== Android SDK ==="
echo $ANDROID_HOME

echo "=== Available Devices ==="
flutter devices

echo "=== Build Environment ==="
flutter build apk --dry-run
```

### APK Analysis
```bash
# APK health check
APK_FILE="build/app/outputs/flutter-apk/app-release.apk"

echo "=== APK Size ==="
ls -lh $APK_FILE

echo "=== APK Contents ==="
unzip -l $APK_FILE | head -10

echo "=== APK Signature ==="
jarsigner -verify -verbose -certs $APK_FILE | head -5

echo "=== APK Alignment ==="
zipalign -c -v 4 $APK_FILE && echo "✅ Aligned" || echo "❌ Not aligned"
```

### Notification System Test
```bash
# Notification system diagnostic
echo "=== Testing Notification System ==="
dart run notification_verification.dart

echo "=== Checking Services ==="
grep -r "NotificationService" lib/
grep -r "firebase" lib/
grep -r "workmanager" lib/
```

## 📞 Support Resources

### Flutter Documentation
- [Flutter Build Documentation](https://flutter.dev/docs/deployment/android)
- [Android APK Build Guide](https://developer.android.com/studio/build/building-cmdline)

### Firebase Documentation
- [Firebase Setup Guide](https://firebase.google.com/docs/android/setup)
- [FCM Implementation](https://firebase.google.com/docs/cloud-messaging/android/client)

### Community Support
- [Flutter Community](https://flutter.dev/community)
- [Stack Overflow](https://stackoverflow.com/questions/tagged/flutter)
- [GitHub Issues](https://github.com/flutter/flutter/issues)

---

## 🚨 **EMERGENCY CONTACT**

If all else fails:

1. **Run the nuclear option command**
2. **Check Flutter GitHub issues** for similar problems
3. **Post on Stack Overflow** with error details
4. **Contact Flutter support** for critical issues

**Remember: Most build issues are resolved by:**
```bash
flutter clean && flutter pub get && flutter build apk --release
```

**🎯 Keep calm and build on!**