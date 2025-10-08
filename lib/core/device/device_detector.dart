import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Device detection utility for platform-specific optimizations
class DeviceDetector {
  /// Check if running on Android TV
  static bool get isAndroidTV {
    if (!Platform.isAndroid) return false;
    
    try {
      // Check for Android TV features
      return Platform.environment['ANDROID_TV'] == 'true' ||
             _hasLeanbackSupport();
    } catch (e) {
      return false;
    }
  }

  /// Check if running on Apple TV
  static bool get isAppleTV {
    if (!Platform.isIOS) return false;
    
    try {
      // Check for Apple TV features
      return Platform.environment['APPLE_TV'] == 'true' ||
             _hasTVSupport();
    } catch (e) {
      return false;
    }
  }

  /// Check if running on any TV platform
  static bool get isTV {
    return isAndroidTV || isAppleTV || kIsWeb;
  }

  /// Check if running on mobile device
  static bool get isMobile {
    return (Platform.isAndroid || Platform.isIOS) && !isTV;
  }

  /// Check if running on tablet
  static bool isTablet(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final diagonal = _calculateDiagonal(size.width, size.height);
    return diagonal >= 7.0; // 7 inches or larger
  }

  /// Check if running on desktop
  static bool get isDesktop {
    return Platform.isWindows || Platform.isLinux || Platform.isMacOS;
  }

  /// Check if running on web
  static bool get isWeb {
    return kIsWeb;
  }

  /// Get device type as string
  static String get deviceType {
    if (isTV) return 'tv';
    if (isDesktop) return 'desktop';
    if (isWeb) return 'web';
    return 'mobile';
  }

  /// Check if device has leanback support (Android TV)
  static bool _hasLeanbackSupport() {
    // This would typically check PackageManager for leanback feature
    // For now, we'll use a heuristic based on screen characteristics
    return false;
  }

  /// Check if device has TV support (Apple TV)
  static bool _hasTVSupport() {
    // This would typically check for Apple TV capabilities
    // For now, we'll use a heuristic
    return false;
  }

  /// Calculate screen diagonal in inches
  static double _calculateDiagonal(double width, double height) {
    const double inchToPixelRatio = 160.0; // Standard DPI
    final diagonalPixels = _calculateDiagonalPixels(width, height);
    return diagonalPixels / inchToPixelRatio;
  }

  /// Calculate diagonal in pixels
  static double _calculateDiagonalPixels(double width, double height) {
    return (width * width + height * height).sqrt();
  }

  /// Get recommended grid columns based on device type
  static int getRecommendedGridColumns(BuildContext context) {
    if (isTV) return 6;
    if (isDesktop) return 8;
    if (isTablet(context)) return 4;
    return 2; // Mobile
  }

  /// Get recommended item size based on device type
  static double getRecommendedItemSize(BuildContext context) {
    if (isTV) return 200.0;
    if (isDesktop) return 180.0;
    if (isTablet(context)) return 150.0;
    return 120.0; // Mobile
  }

  /// Get recommended text size based on device type
  static double getRecommendedTextSize(BuildContext context) {
    if (isTV) return 18.0;
    if (isDesktop) return 16.0;
    if (isTablet(context)) return 14.0;
    return 12.0; // Mobile
  }

  /// Get recommended padding based on device type
  static double getRecommendedPadding(BuildContext context) {
    if (isTV) return 24.0;
    if (isDesktop) return 20.0;
    if (isTablet(context)) return 16.0;
    return 12.0; // Mobile
  }

  /// Check if device supports hardware acceleration
  static bool get supportsHardwareAcceleration {
    if (isWeb) return false;
    if (isDesktop) return true;
    return true; // Most mobile devices support hardware acceleration
  }

  /// Check if device supports picture-in-picture
  static bool get supportsPictureInPicture {
    if (isWeb) return false;
    if (isTV) return false;
    return true; // Most mobile devices support PiP
  }

  /// Get recommended video quality based on device capabilities
  static String getRecommendedVideoQuality() {
    if (isTV || isDesktop) return '1080p';
    if (isMobile) return '720p';
    return '480p'; // Web or lower-end devices
  }

  /// Check if device should use reduced animations
  static bool shouldUseReducedAnimations(BuildContext context) {
    if (isTV) return true; // TV devices prefer simpler animations
    if (isWeb) return true; // Web performance considerations
    return false;
  }

  /// Get recommended cache size based on device type
  static int getRecommendedCacheSize() {
    if (isTV) return 500; // 500MB for TV
    if (isDesktop) return 1000; // 1GB for desktop
    if (isMobile) return 200; // 200MB for mobile
    return 100; // 100MB for web
  }
}