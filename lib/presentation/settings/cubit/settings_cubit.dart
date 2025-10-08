import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'settings_state.dart';

class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit() : super(const SettingsState());

  Future<void> loadSettings() async {
    try {
      emit(state.copyWith(isLoading: true, error: null));
      
      final prefs = await SharedPreferences.getInstance();
      
      emit(SettingsState(
        isLoading: false,
        error: null,
        themeMode: _parseThemeMode(prefs.getString('theme_mode') ?? 'system'),
        autoDarkMode: prefs.getBool('auto_dark_mode') ?? false,
        darkModeStartTime: TimeOfDay(
          hour: prefs.getInt('dark_mode_start_hour') ?? 20,
          minute: prefs.getInt('dark_mode_start_minute') ?? 0,
        ),
        darkModeEndTime: TimeOfDay(
          hour: prefs.getInt('dark_mode_end_hour') ?? 6,
          minute: prefs.getInt('dark_mode_end_minute') ?? 0,
        ),
        languageCode: prefs.getString('language_code') ?? 'en',
        videoQuality: prefs.getString('video_quality') ?? 'Auto',
        autoPlay: prefs.getBool('auto_play') ?? true,
        loopVideos: prefs.getBool('loop_videos') ?? false,
        defaultVolume: prefs.getInt('default_volume') ?? 50,
        subtitlesEnabled: prefs.getBool('subtitles_enabled') ?? true,
        subtitleSize: prefs.getInt('subtitle_size') ?? 16,
        subtitleColor: prefs.getString('subtitle_color') ?? 'white',
        allowMobileData: prefs.getBool('allow_mobile_data') ?? true,
        bufferSize: prefs.getInt('buffer_size') ?? 5,
        networkTimeout: prefs.getInt('network_timeout') ?? 30,
        useProxy: prefs.getBool('use_proxy') ?? false,
        proxyUrl: prefs.getString('proxy_url') ?? '',
        parentalControlsEnabled: prefs.getBool('parental_controls_enabled') ?? false,
        autoClearCache: prefs.getBool('auto_clear_cache') ?? true,
        downloadLocation: prefs.getString('download_location') ?? '/storage/downloads',
        maxCacheSize: prefs.getInt('max_cache_size') ?? 500,
        debugMode: prefs.getBool('debug_mode') ?? false,
        sendAnalytics: prefs.getBool('send_analytics') ?? true,
        crashReporting: prefs.getBool('crash_reporting') ?? true,
        appVersion: '1.0.0', // This should be retrieved from package_info
      ));
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  Future<void> setThemeMode(ThemeMode themeMode) async {
    try {
      emit(state.copyWith(themeMode: themeMode));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('theme_mode', themeMode.toString().split('.').last);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> toggleAutoDarkMode(bool value) async {
    try {
      emit(state.copyWith(autoDarkMode: value));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('auto_dark_mode', value);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> setDarkModeSchedule({
    required TimeOfDay startTime,
    required TimeOfDay endTime,
  }) async {
    try {
      emit(state.copyWith(
        darkModeStartTime: startTime,
        darkModeEndTime: endTime,
      ));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('dark_mode_start_hour', startTime.hour);
      await prefs.setInt('dark_mode_start_minute', startTime.minute);
      await prefs.setInt('dark_mode_end_hour', endTime.hour);
      await prefs.setInt('dark_mode_end_minute', endTime.minute);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> setLanguage(String languageCode) async {
    try {
      emit(state.copyWith(languageCode: languageCode));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('language_code', languageCode);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> setVideoQuality(String quality) async {
    try {
      emit(state.copyWith(videoQuality: quality));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('video_quality', quality);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> toggleAutoPlay(bool value) async {
    try {
      emit(state.copyWith(autoPlay: value));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('auto_play', value);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> toggleLoopVideos(bool value) async {
    try {
      emit(state.copyWith(loopVideos: value));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('loop_videos', value);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> setDefaultVolume(int volume) async {
    try {
      emit(state.copyWith(defaultVolume: volume));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('default_volume', volume);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> toggleSubtitles(bool value) async {
    try {
      emit(state.copyWith(subtitlesEnabled: value));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('subtitles_enabled', value);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> setSubtitleSize(int size) async {
    try {
      emit(state.copyWith(subtitleSize: size));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('subtitle_size', size);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> setSubtitleColor(String color) async {
    try {
      emit(state.copyWith(subtitleColor: color));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('subtitle_color', color);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> toggleAllowMobileData(bool value) async {
    try {
      emit(state.copyWith(allowMobileData: value));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('allow_mobile_data', value);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> setBufferSize(int size) async {
    try {
      emit(state.copyWith(bufferSize: size));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('buffer_size', size);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> setNetworkTimeout(int timeout) async {
    try {
      emit(state.copyWith(networkTimeout: timeout));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('network_timeout', timeout);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> toggleUseProxy(bool value) async {
    try {
      emit(state.copyWith(useProxy: value));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('use_proxy', value);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> setProxyUrl(String url) async {
    try {
      emit(state.copyWith(proxyUrl: url));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('proxy_url', url);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> toggleParentalControls(bool value) async {
    try {
      emit(state.copyWith(parentalControlsEnabled: value));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('parental_controls_enabled', value);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> toggleAutoClearCache(bool value) async {
    try {
      emit(state.copyWith(autoClearCache: value));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('auto_clear_cache', value);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> setDownloadLocation(String location) async {
    try {
      emit(state.copyWith(downloadLocation: location));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('download_location', location);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> setMaxCacheSize(int size) async {
    try {
      emit(state.copyWith(maxCacheSize: size));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('max_cache_size', size);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> toggleDebugMode(bool value) async {
    try {
      emit(state.copyWith(debugMode: value));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('debug_mode', value);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> toggleSendAnalytics(bool value) async {
    try {
      emit(state.copyWith(sendAnalytics: value));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('send_analytics', value);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> toggleCrashReporting(bool value) async {
    try {
      emit(state.copyWith(crashReporting: value));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('crash_reporting', value);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> clearCache() async {
    try {
      // Implement cache clearing logic
      // This would typically clear app cache, temporary files, etc.
      emit(state.copyWith());
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> resetAllSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
      await loadSettings(); // Reload default settings
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> clearAllData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
      
      // Clear cache, databases, etc.
      // This would include clearing all user data, playlists, favorites, etc.
      
      await loadSettings(); // Reload default settings
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  ThemeMode _parseThemeMode(String mode) {
    switch (mode) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
      default:
        return ThemeMode.system;
    }
  }
}