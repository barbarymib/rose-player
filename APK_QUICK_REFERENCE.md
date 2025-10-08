# ⚡ APK Build Quick Reference - Rose Player

## 🚀 Super Fast Build Commands

### Essential Commands (Copy & Paste)
```bash
# 1. Clean everything
flutter clean && flutter pub get

# 2. Run tests
flutter test

# 3. Build release APK
flutter build apk --release

# 4. Build app bundle (for Play Store)
flutter build appbundle --release
```

## 📋 Pre-Build Checklist (30 seconds)

### ✅ Quick Verification
```bash
# Check Flutter setup
flutter doctor

# Verify notification system
dart run notification_verification.dart

# Check for issues
flutter analyze
```

### ✅ Required Files Check
```
✅ android/app/google-services.json (Firebase)
✅ android/app/release-keystore.jks (Signing)
✅ android/key.properties (Signing config)
✅ All notification service files in lib/core/notifications/
```

## 🏃‍♂️ 5-Minute Build Process

### Step 1: Setup (1 minute)
```bash
flutter clean
flutter pub get
```

### Step 2: Test (1 minute)
```bash
flutter test
dart run notification_verification.dart
```

### Step 3: Build (3 minutes)
```bash
flutter build apk --release
```

### Step 4: Verify (30 seconds)
```bash
ls -la build/app/outputs/flutter-apk/app-release.apk
```

## 📱 Installation Commands

### Install on Connected Device
```bash
# Automatic install
flutter install

# Manual install
adb install build/app/outputs/flutter-apk/app-release.apk

# Install with options
adb install -r -d build/app/outputs/flutter-apk/app-release.apk
```

## 🔍 Quick Testing Commands

### Test Notification System
```bash
# Launch app
flutter run --release

# In app, navigate to:
# Settings → Notification Demo → Test All Types
```

### Check APK Info
```bash
# APK details
aapt dump badging build/app/outputs/flutter-apk/app-release.apk

# APK size
ls -lh build/app/outputs/flutter-apk/app-release.apk

# APK contents
unzip -l build/app/outputs/flutter-apk/app-release.apk | head -20
```

## 🚨 Emergency Commands

### If Build Fails
```bash
# Nuclear option
flutter clean
rm -rf android/.gradle
rm -rf android/app/build
flutter pub get
flutter build apk --release
```

### If Dependencies Fail
```bash
# Force dependency update
flutter pub upgrade --major-versions
flutter pub get
```

### If Signing Fails
```bash
# Check keystore
keytool -list -v -keystore android/app/release-keystore.jks

# Verify signing
jarsigner -verify -verbose -certs build/app/outputs/flutter-apk/app-release.apk
```

## 📊 Build Targets

### Size Targets
```
🎯 Debug APK: < 50MB
🎯 Release APK: < 25MB
🎯 App Bundle: < 20MB
```

### Time Targets
```
🎯 Debug build: < 2 minutes
🎯 Release build: < 5 minutes
🎯 Full process: < 10 minutes
```

## 🎯 Success Indicators

### Build Success ✅
- APK file created: `build/app/outputs/flutter-apk/app-release.apk`
- No error messages in terminal
- Build time under 5 minutes

### APK Quality ✅
- Size under 25MB
- All tests passing
- Notification system functional
- No crashes on launch

### Ready for Deployment ✅
- Signed APK generated
- All features tested
- Documentation complete
- Monitoring setup ready

## 🚀 One-Line Commands

### Complete Build Process
```bash
flutter clean && flutter pub get && flutter test && flutter build apk --release
```

### Build with Obfuscation
```bash
flutter build apk --release --obfuscate --split-debug-info=debug-info
```

### Build All Variants
```bash
flutter build apk --release && flutter build appbundle --release
```

## 📁 Output Locations

### APK Files
```
Debug APK: build/app/outputs/flutter-apk/app-debug.apk
Release APK: build/app/outputs/flutter-apk/app-release.apk
App Bundle: build/app/outputs/bundle/release/app-release.aab
```

### Debug Information
```
Debug symbols: debug-info/
Build logs: android/app/build/outputs/
```

## 🎉 Final Check

### Before Distribution
```bash
# 1. Verify APK exists
ls build/app/outputs/flutter-apk/app-release.apk

# 2. Check size
du -h build/app/outputs/flutter-apk/app-release.apk

# 3. Test installation
adb install build/app/outputs/flutter-apk/app-release.apk

# 4. Launch and test
adb shell monkey -p com.roseplayer.app -c android.intent.category.LAUNCHER 1
```

---

## ⚡ **SUPER QUICK START**

**Just run this command:**
```bash
flutter clean && flutter pub get && flutter test && flutter build apk --release
```

**Your APK will be at:**
```
build/app/outputs/flutter-apk/app-release.apk
```

**🎊 BUILD COMPLETE!**