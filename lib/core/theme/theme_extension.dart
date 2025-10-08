import 'package:flutter/material.dart';
import 'theme_manager.dart';

extension ThemeExtension on BuildContext {
  // Theme shortcuts
  ThemeData get theme => Theme.of(this);
  ColorScheme get colorScheme => theme.colorScheme;
  TextTheme get textTheme => theme.textTheme;
  IconThemeData get iconTheme => theme.iconTheme;

  // Color shortcuts
  Color get primaryColor => colorScheme.primary;
  Color get primaryContainerColor => colorScheme.primaryContainer;
  Color get secondaryColor => colorScheme.secondary;
  Color get secondaryContainerColor => colorScheme.secondaryContainer;
  Color get backgroundColor => colorScheme.background;
  Color get surfaceColor => colorScheme.surface;
  Color get errorColor => colorScheme.error;
  Color get onPrimaryColor => colorScheme.onPrimary;
  Color get onSecondaryColor => colorScheme.onSecondary;
  Color get onBackgroundColor => colorScheme.onBackground;
  Color get onSurfaceColor => colorScheme.onSurface;
  Color get onErrorColor => colorScheme.onError;

  // Text style shortcuts
  TextStyle? get displayLarge => textTheme.displayLarge;
  TextStyle? get displayMedium => textTheme.displayMedium;
  TextStyle? get displaySmall => textTheme.displaySmall;
  TextStyle? get headlineLarge => textTheme.headlineLarge;
  TextStyle? get headlineMedium => textTheme.headlineMedium;
  TextStyle? get headlineSmall => textTheme.headlineSmall;
  TextStyle? get titleLarge => textTheme.titleLarge;
  TextStyle? get titleMedium => textTheme.titleMedium;
  TextStyle? get titleSmall => textTheme.titleSmall;
  TextStyle? get bodyLarge => textTheme.bodyLarge;
  TextStyle? get bodyMedium => textTheme.bodyMedium;
  TextStyle? get bodySmall => textTheme.bodySmall;
  TextStyle? get labelLarge => textTheme.labelLarge;
  TextStyle? get labelMedium => textTheme.labelMedium;
  TextStyle? get labelSmall => textTheme.labelSmall;

  // Theme manager shortcuts
  ThemeManager get themeManager => ThemeManager.instance;
  bool get isDarkTheme => themeManager.isDarkTheme;
  ThemeData get currentTheme => themeManager.currentThemeData;
  ThemeData get playerTheme => themeManager.getPlayerTheme(isDarkTheme);

  // Adaptive colors
  Color get adaptivePrimaryColor => themeManager.adaptivePrimaryColor;
  Color get adaptiveBackgroundColor => themeManager.adaptiveBackgroundColor;
  Color get adaptiveSurfaceColor => themeManager.adaptiveSurfaceColor;
  Color get adaptiveTextColor => themeManager.adaptiveTextColor;
  Color get adaptiveHintColor => themeManager.adaptiveHintColor;
  Color get adaptiveDividerColor => themeManager.adaptiveDividerColor;

  // Custom colors
  Color getCustomColor(String colorKey) {
    return themeManager.getCustomColor(this, colorKey);
  }

  // Player-specific colors
  Color get playerBackgroundColor => getCustomColor('playerBackground');
  Color get playerControlsColor => getCustomColor('playerControls');
  Color get playerControlsTextColor => getCustomColor('playerControlsText');
  Color get playlistItemHoverColor => getCustomColor('playlistItemHover');
  Color get playlistItemSelectedColor => getCustomColor('playlistItemSelected');

  // Utility colors
  Color get successColor => getCustomColor('success');
  Color get warningColor => getCustomColor('warning');
  Color get infoColor => getCustomColor('info');
  Color get primaryLightColor => getCustomColor('primaryLight');
  Color get secondaryLightColor => getCustomColor('secondaryLight');
  Color get errorLightColor => getCustomColor('errorLight');

  // Theme-aware widgets
  Widget adaptiveIcon({
    required IconData lightIcon,
    required IconData darkIcon,
    double? size,
    Color? color,
  }) {
    return Icon(
      isDarkTheme ? darkIcon : lightIcon,
      size: size,
      color: color ?? iconTheme.color,
    );
  }

  Widget adaptiveText({
    required String lightText,
    required String darkText,
    TextStyle? style,
    TextAlign? textAlign,
    int? maxLines,
    TextOverflow? overflow,
  }) {
    return Text(
      isDarkTheme ? darkText : lightText,
      style: style,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }

  // Theme operations
  Future<void> toggleTheme() => themeManager.toggleTheme();
  Future<void> setThemeMode(ThemeModeType mode) => themeManager.setThemeMode(mode);
  Future<void> setDarkModeSchedule(DarkModeSchedule schedule) => 
      themeManager.setDarkModeSchedule(schedule);
  Future<void> setCustomDarkTimes(TimeOfDay start, TimeOfDay end) => 
      themeManager.setCustomDarkTimes(start, end);
  Future<void> resetThemeToDefaults() => themeManager.resetToDefaults();

  // System UI
  SystemUiOverlayStyle get systemOverlayStyle => themeManager.systemOverlayStyle;
  
  void setSystemUIOverlayStyle() {
    SystemChrome.setSystemUIOverlayStyle(systemOverlayStyle);
  }

  // Theme validation
  bool get isValidTheme {
    return theme != null && 
           colorScheme != null && 
           textTheme != null && 
           iconTheme != null;
  }

  // Theme debugging
  void debugThemeInfo() {
    debugPrint('=== Theme Debug Info ===');
    debugPrint('Is Dark Theme: $isDarkTheme');
    debugPrint('Theme Mode: ${themeManager.themeMode}');
    debugPrint('Dark Mode Schedule: ${themeManager.darkModeSchedule}');
    debugPrint('Primary Color: $primaryColor');
    debugPrint('Background Color: $backgroundColor');
    debugPrint('Text Color: $adaptiveTextColor');
    debugPrint('========================');
  }

  // Widget helpers
  Widget themedContainer({
    required Widget child,
    Color? color,
    EdgeInsetsGeometry? padding,
    EdgeInsetsGeometry? margin,
    double? width,
    double? height,
    BoxDecoration? decoration,
    AlignmentGeometry? alignment,
  }) {
    return Container(
      color: color ?? backgroundColor,
      padding: padding,
      margin: margin,
      width: width,
      height: height,
      decoration: decoration,
      alignment: alignment,
      child: child,
    );
  }

  Widget themedCard({
    required Widget child,
    Color? color,
    double? elevation,
    ShapeBorder? shape,
    EdgeInsetsGeometry? margin,
    EdgeInsetsGeometry? padding,
  }) {
    return Card(
      color: color ?? surfaceColor,
      elevation: elevation ?? theme.cardTheme.elevation,
      shape: shape ?? theme.cardTheme.shape,
      margin: margin ?? theme.cardTheme.margin,
      child: padding != null ? Padding(padding: padding, child: child) : child,
    );
  }

  // Text helpers
  TextStyle? get titleStyle => titleLarge?.copyWith(fontWeight: FontWeight.bold);
  TextStyle? get subtitleStyle => titleMedium?.copyWith(fontWeight: FontWeight.w600);
  TextStyle? get bodyStyle => bodyLarge;
  TextStyle? get captionStyle => bodySmall?.copyWith(color: adaptiveHintColor);
  TextStyle? get buttonStyle => labelLarge?.copyWith(fontWeight: FontWeight.w600);

  // Spacing helpers
  double get defaultPadding => 16.0;
  double get smallPadding => 8.0;
  double get largePadding => 24.0;
  double get defaultRadius => 12.0;
  double get smallRadius => 8.0;
  double get largeRadius => 16.0;

  // Animation helpers
  Duration get defaultAnimationDuration => const Duration(milliseconds: 300);
  Duration get fastAnimationDuration => const Duration(milliseconds: 150);
  Duration get slowAnimationDuration => const Duration(milliseconds: 500);
  Curve get defaultAnimationCurve => Curves.easeInOut;
  Curve get fastAnimationCurve => Curves.easeOut;
  Curve get slowAnimationCurve => Curves.easeInOutCubic;
}