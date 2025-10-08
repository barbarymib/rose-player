import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTheme {
  static ThemeData get lightTheme => ThemeData(
    brightness: Brightness.light,
    primaryColor: AppColors.primary,
    scaffoldBackgroundColor: AppColors.backgroundLight,
    
    // App Bar Theme
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.surfaceLight,
      elevation: 0,
      centerTitle: true,
      iconTheme: IconThemeData(color: AppColors.primary),
      titleTextStyle: TextStyle(
        color: AppColors.primary,
        fontSize: 20,
        fontWeight: FontWeight.bold,
        fontFamily: 'Inter',
      ),
    ),
    
    // Card Theme
    cardTheme: CardTheme(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      color: AppColors.surfaceLight,
      shadowColor: AppColors.primary.withOpacity(0.1),
    ),
    
    // Button Theme
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          fontFamily: 'Inter',
        ),
      ),
    ),
    
    // Text Theme
    textTheme: const TextTheme(
      displayLarge: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.bold,
        color: AppColors.primary,
        fontFamily: 'Inter',
      ),
      displayMedium: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.bold,
        color: AppColors.primary,
        fontFamily: 'Inter',
      ),
      headlineMedium: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: Colors.black87,
        fontFamily: 'Inter',
      ),
      bodyLarge: TextStyle(
        fontSize: 16,
        color: Colors.black87,
        fontFamily: 'Inter',
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        color: Colors.black54,
        fontFamily: 'Inter',
      ),
    ),
    
    // Input Decoration
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surfaceLight,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColors.primary.withOpacity(0.3)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
      labelStyle: const TextStyle(
        color: AppColors.primary,
        fontFamily: 'Inter',
      ),
    ),
    
    // Icon Theme
    iconTheme: const IconThemeData(
      color: AppColors.primary,
      size: 24,
    ),
  );

  static ThemeData get darkTheme => ThemeData(
    brightness: Brightness.dark,
    primaryColor: AppColors.primary,
    scaffoldBackgroundColor: AppColors.backgroundDark,
    
    // App Bar Theme
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.surfaceDark,
      elevation: 0,
      centerTitle: true,
      iconTheme: IconThemeData(color: AppColors.primary),
      titleTextStyle: TextStyle(
        color: AppColors.textPrimary,
        fontSize: 20,
        fontWeight: FontWeight.bold,
        fontFamily: 'Inter',
      ),
    ),
    
    // Card Theme
    cardTheme: CardTheme(
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      color: AppColors.surfaceDark,
      shadowColor: AppColors.primary.withOpacity(0.3),
    ),
    
    // Button Theme
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 12,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          fontFamily: 'Inter',
        ),
      ),
    ),
    
    // Text Theme
    textTheme: const TextTheme(
      displayLarge: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
        fontFamily: 'Inter',
      ),
      displayMedium: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
        fontFamily: 'Inter',
      ),
      headlineMedium: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
        fontFamily: 'Inter',
      ),
      bodyLarge: TextStyle(
        fontSize: 16,
        color: AppColors.textPrimary,
        fontFamily: 'Inter',
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        color: AppColors.textSecondary,
        fontFamily: 'Inter',
      ),
    ),
    
    // Input Decoration
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surfaceDark,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColors.primary.withOpacity(0.3)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
      labelStyle: const TextStyle(
        color: AppColors.primary,
        fontFamily: 'Inter',
      ),
    ),
    
    // Icon Theme
    iconTheme: const IconThemeData(
      color: AppColors.primary,
      size: 24,
    ),
  );
}

  // Player-specific themes
  static ThemeData get playerLightTheme {
    return lightTheme.copyWith(
      scaffoldBackgroundColor: _playerBackgroundColor,
      appBarTheme: const AppBarTheme(
        backgroundColor: _playerBackgroundColor,
        foregroundColor: _playerControlsTextColor,
        elevation: 0,
      ),
      cardTheme: CardTheme(
        color: _playerControlsColor.withOpacity(0.9),
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      iconTheme: const IconThemeData(
        color: _playerControlsTextColor,
      ),
      textTheme: lightTheme.textTheme.copyWith(
        bodyLarge: const TextStyle(color: _playerControlsTextColor),
        bodyMedium: const TextStyle(color: _playerControlsTextColor),
        titleMedium: const TextStyle(color: _playerControlsTextColor),
      ),
    );
  }

  static ThemeData get playerDarkTheme {
    return darkTheme.copyWith(
      scaffoldBackgroundColor: _playerBackgroundColor,
      appBarTheme: const AppBarTheme(
        backgroundColor: _playerBackgroundColor,
        foregroundColor: _playerControlsTextColor,
        elevation: 0,
      ),
      cardTheme: CardTheme(
        color: _playerControlsColor.withOpacity(0.9),
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      iconTheme: const IconThemeData(
        color: _playerControlsTextColor,
      ),
      textTheme: darkTheme.textTheme.copyWith(
        bodyLarge: const TextStyle(color: _playerControlsTextColor),
        bodyMedium: const TextStyle(color: _playerControlsTextColor),
        titleMedium: const TextStyle(color: _playerControlsTextColor),
      ),
    );
  }

  // Custom colors for specific components
  static Map<String, Color> get lightCustomColors {
    return {
      'playerBackground': _playerBackgroundColor,
      'playerControls': _playerControlsColor,
      'playerControlsText': _playerControlsTextColor,
      'playlistItemHover': _playlistItemHoverColor,
      'playlistItemSelected': _playlistItemSelectedColor,
      'primaryLight': _lightPrimaryColor.withOpacity(0.1),
      'secondaryLight': _lightSecondaryColor.withOpacity(0.1),
      'errorLight': _lightErrorColor.withOpacity(0.1),
      'success': Colors.green,
      'warning': Colors.orange,
      'info': Colors.blue,
    };
  }

  static Map<String, Color> get darkCustomColors {
    return {
      'playerBackground': _playerBackgroundColor,
      'playerControls': _playerControlsColor,
      'playerControlsText': _playerControlsTextColor,
      'playlistItemHover': _darkPlaylistItemHoverColor,
      'playlistItemSelected': _darkPlaylistItemSelectedColor,
      'primaryLight': _darkPrimaryColor.withOpacity(0.1),
      'secondaryLight': _darkSecondaryColor.withOpacity(0.1),
      'errorLight': _darkErrorColor.withOpacity(0.1),
      'success': Colors.green.shade300,
      'warning': Colors.orange.shade300,
      'info': Colors.blue.shade300,
    };
  }

  // Utility methods
  static Color getColorFromHex(String hexColor) {
    return Color(int.parse(hexColor.replaceAll('#', '0xff')));
  }

  static String getHexFromColor(Color color) {
    return '#${color.value.toRadixString(16).substring(2)}';
  }

  static bool isDarkTheme(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark;
  }

  static Color getAdaptiveColor(BuildContext context, Color lightColor, Color darkColor) {
    return isDarkTheme(context) ? darkColor : lightColor;
  }

  static Color getPrimaryColor(BuildContext context) {
    return Theme.of(context).colorScheme.primary;
  }

  static Color getSecondaryColor(BuildContext context) {
    return Theme.of(context).colorScheme.secondary;
  }

  static Color getBackgroundColor(BuildContext context) {
    return Theme.of(context).colorScheme.background;
  }

  static Color getSurfaceColor(BuildContext context) {
    return Theme.of(context).colorScheme.surface;
  }

  static Color getErrorColor(BuildContext context) {
    return Theme.of(context).colorScheme.error;
  }

  static Color getTextColor(BuildContext context) {
    return Theme.of(context).textTheme.bodyLarge?.color ?? Colors.black;
  }

  static Color getHintColor(BuildContext context) {
    return Theme.of(context).hintColor;
  }

  static Color getDividerColor(BuildContext context) {
    return Theme.of(context).dividerColor;
  }

  static Color getIconColor(BuildContext context) {
    return Theme.of(context).iconTheme.color ?? Colors.black54;
  }

  static Color getCustomColor(BuildContext context, String colorKey) {
    final isDark = isDarkTheme(context);
    final customColors = isDark ? darkCustomColors : lightCustomColors;
    return customColors[colorKey] ?? Colors.transparent;
  }