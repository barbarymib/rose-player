import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_theme.dart';

enum ThemeModeType {
  light,
  dark,
  system,
}

enum DarkModeSchedule {
  always,
  sunsetToSunrise,
  custom,
}

class ThemeManager extends ChangeNotifier {
  static const String _themeModeKey = 'theme_mode';
  static const String _darkModeScheduleKey = 'dark_mode_schedule';
  static const String _customDarkStartKey = 'custom_dark_start';
  static const String _customDarkEndKey = 'custom_dark_end';

  static ThemeManager? _instance;
  static ThemeManager get instance => _instance ??= ThemeManager._internal();

  ThemeManager._internal() {
    _loadThemeSettings();
  }

  ThemeModeType _themeMode = ThemeModeType.system;
  DarkModeSchedule _darkModeSchedule = DarkModeSchedule.always;
  TimeOfDay _customDarkStart = const TimeOfDay(hour: 20, minute: 0);
  TimeOfDay _customDarkEnd = const TimeOfDay(hour: 6, minute: 0);

  ThemeModeType get themeMode => _themeMode;
  DarkModeSchedule get darkModeSchedule => _darkModeSchedule;
  TimeOfDay get customDarkStart => _customDarkStart;
  TimeOfDay get customDarkEnd => _customDarkEnd;

  ThemeData get currentThemeData {
    if (_themeMode == ThemeModeType.light) {
      return AppTheme.lightTheme;
    } else if (_themeMode == ThemeModeType.dark) {
      return AppTheme.darkTheme;
    } else {
      // System theme - check schedule
      return _shouldUseDarkTheme() ? AppTheme.darkTheme : AppTheme.lightTheme;
    }
  }

  bool get isDarkTheme {
    if (_themeMode == ThemeModeType.light) {
      return false;
    } else if (_themeMode == ThemeModeType.dark) {
      return true;
    } else {
      // System theme - check schedule
      return _shouldUseDarkTheme();
    }
  }

  ThemeData getPlayerTheme(bool isDark) {
    return isDark ? AppTheme.playerDarkTheme : AppTheme.playerLightTheme;
  }

  Future<void> setThemeMode(ThemeModeType mode) async {
    _themeMode = mode;
    await _saveThemeSettings();
    notifyListeners();
  }

  Future<void> setDarkModeSchedule(DarkModeSchedule schedule) async {
    _darkModeSchedule = schedule;
    await _saveThemeSettings();
    notifyListeners();
  }

  Future<void> setCustomDarkTimes(TimeOfDay start, TimeOfDay end) async {
    _customDarkStart = start;
    _customDarkEnd = end;
    await _saveThemeSettings();
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    if (_themeMode == ThemeModeType.light) {
      _themeMode = ThemeModeType.dark;
    } else if (_themeMode == ThemeModeType.dark) {
      _themeMode = ThemeModeType.system;
    } else {
      _themeMode = ThemeModeType.light;
    }
    await _saveThemeSettings();
    notifyListeners();
  }

  Future<void> _loadThemeSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      final themeModeIndex = prefs.getInt(_themeModeKey) ?? 2; // Default to system
      _themeMode = ThemeModeType.values[themeModeIndex];
      
      final scheduleIndex = prefs.getInt(_darkModeScheduleKey) ?? 0; // Default to always
      _darkModeSchedule = DarkModeSchedule.values[scheduleIndex];
      
      final startHour = prefs.getInt('${_customDarkStartKey}_hour') ?? 20;
      final startMinute = prefs.getInt('${_customDarkStartKey}_minute') ?? 0;
      _customDarkStart = TimeOfDay(hour: startHour, minute: startMinute);
      
      final endHour = prefs.getInt('${_customDarkEndKey}_hour') ?? 6;
      final endMinute = prefs.getInt('${_customDarkEndKey}_minute') ?? 0;
      _customDarkEnd = TimeOfDay(hour: endHour, minute: endMinute);
      
      notifyListeners();
    } catch (e) {
      // Use defaults if loading fails
      debugPrint('Error loading theme settings: $e');
    }
  }

  Future<void> _saveThemeSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      await prefs.setInt(_themeModeKey, _themeMode.index);
      await prefs.setInt(_darkModeScheduleKey, _darkModeSchedule.index);
      await prefs.setInt('${_customDarkStartKey}_hour', _customDarkStart.hour);
      await prefs.setInt('${_customDarkStartKey}_minute', _customDarkStart.minute);
      await prefs.setInt('${_customDarkEndKey}_hour', _customDarkEnd.hour);
      await prefs.setInt('${_customDarkEndKey}_minute', _customDarkEnd.minute);
    } catch (e) {
      debugPrint('Error saving theme settings: $e');
    }
  }

  bool _shouldUseDarkTheme() {
    if (_darkModeSchedule == DarkModeSchedule.always) {
      return true;
    } else if (_darkModeSchedule == DarkModeSchedule.sunsetToSunrise) {
      return _isCurrentTimeInRange(_getSunsetTime(), _getSunriseTime());
    } else if (_darkModeSchedule == DarkModeSchedule.custom) {
      return _isCurrentTimeInRange(_customDarkStart, _customDarkEnd);
    }
    return false;
  }

  bool _isCurrentTimeInRange(TimeOfDay start, TimeOfDay end) {
    final now = TimeOfDay.now();
    final currentMinutes = now.hour * 60 + now.minute;
    final startMinutes = start.hour * 60 + start.minute;
    final endMinutes = end.hour * 60 + end.minute;
    
    if (startMinutes <= endMinutes) {
      // Normal range (e.g., 8 AM to 6 PM)
      return currentMinutes >= startMinutes && currentMinutes <= endMinutes;
    } else {
      // Overnight range (e.g., 8 PM to 6 AM)
      return currentMinutes >= startMinutes || currentMinutes <= endMinutes;
    }
  }

  TimeOfDay _getSunsetTime() {
    // Simplified sunset calculation - in a real app, you'd use a proper astronomy library
    // This is a rough approximation based on season and location
    final now = DateTime.now();
    final month = now.month;
    
    if (month >= 3 && month <= 9) {
      // Spring/Summer - later sunset
      return const TimeOfDay(hour: 20, minute: 0);
    } else {
      // Fall/Winter - earlier sunset
      return const TimeOfDay(hour: 17, minute: 0);
    }
  }

  TimeOfDay _getSunriseTime() {
    // Simplified sunrise calculation
    final now = DateTime.now();
    final month = now.month;
    
    if (month >= 3 && month <= 9) {
      // Spring/Summer - earlier sunrise
      return const TimeOfDay(hour: 6, minute: 0);
    } else {
      // Fall/Winter - later sunrise
      return const TimeOfDay(hour: 7, minute: 30);
    }
  }

  // System UI overlay styles
  SystemUiOverlayStyle get systemOverlayStyle {
    if (isDarkTheme) {
      return SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.black.withOpacity(0.8),
        systemNavigationBarIconBrightness: Brightness.light,
      );
    } else {
      return SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.white.withOpacity(0.8),
        systemNavigationBarIconBrightness: Brightness.dark,
      );
    }
  }

  // Theme-aware colors
  Color get adaptivePrimaryColor => isDarkTheme ? _darkPrimaryColor : _lightPrimaryColor;
  Color get adaptiveBackgroundColor => isDarkTheme ? _darkBackgroundColor : _lightBackgroundColor;
  Color get adaptiveSurfaceColor => isDarkTheme ? _darkSurfaceColor : _lightSurfaceColor;
  Color get adaptiveTextColor => isDarkTheme ? _darkOnBackgroundColor : _lightOnBackgroundColor;
  Color get adaptiveHintColor => isDarkTheme ? Colors.grey.shade400 : Colors.grey.shade600;
  Color get adaptiveDividerColor => isDarkTheme ? Colors.grey.shade700 : Colors.grey.shade300;

  // Reset to defaults
  Future<void> resetToDefaults() async {
    _themeMode = ThemeModeType.system;
    _darkModeSchedule = DarkModeSchedule.always;
    _customDarkStart = const TimeOfDay(hour: 20, minute: 0);
    _customDarkEnd = const TimeOfDay(hour: 6, minute: 0);
    await _saveThemeSettings();
    notifyListeners();
  }
}