import 'package:rose_player/core/services/storage_service.dart';

/// Service for managing application settings
class SettingsService {
  final StorageService _storageService;

  SettingsService(this._storageService);

  /// Get all settings
  Future<Map<String, dynamic>> getSettings() async {
    return await _storageService.getSettings();
  }

  /// Set theme
  Future<void> setTheme(String theme) async {
    final settings = await _storageService.getSettings();
    settings['theme'] = theme;
    await _storageService.saveSettings(settings);
  }

  /// Set language
  Future<void> setLanguage(String language) async {
    final settings = await _storageService.getSettings();
    settings['language'] = language;
    await _storageService.saveSettings(settings);
  }

  /// Set notifications enabled
  Future<void> setNotificationsEnabled(bool enabled) async {
    final settings = await _storageService.getSettings();
    settings['notifications'] = enabled;
    await _storageService.saveSettings(settings);
  }

  /// Set video quality
  Future<void> setVideoQuality(String quality) async {
    final settings = await _storageService.getSettings();
    settings['videoQuality'] = quality;
    await _storageService.saveSettings(settings);
  }

  /// Set playback speed
  Future<void> setPlaybackSpeed(double speed) async {
    final settings = await _storageService.getSettings();
    settings['playbackSpeed'] = speed;
    await _storageService.saveSettings(settings);
  }

  /// Set autoplay enabled
  Future<void> setAutoPlayEnabled(bool enabled) async {
    final settings = await _storageService.getSettings();
    settings['autoPlay'] = enabled;
    await _storageService.saveSettings(settings);
  }

  /// Set subtitle settings
  Future<void> setSubtitleSettings(Map<String, dynamic> subtitleSettings) async {
    final settings = await _storageService.getSettings();
    settings['subtitles'] = subtitleSettings;
    await _storageService.saveSettings(settings);
  }

  /// Set send analytics enabled
  Future<void> setSendAnalytics(bool enabled) async {
    final settings = await _storageService.getSettings();
    settings['sendAnalytics'] = enabled;
    await _storageService.saveSettings(settings);
  }

  /// Clear cache
  Future<void> clearCache() async {
    await _storageService.clearCache();
  }

  /// Export settings
  Future<Map<String, dynamic>> exportSettings() async {
    return await _storageService.exportSettings();
  }

  /// Import settings
  Future<void> importSettings(Map<String, dynamic> settings) async {
    await _storageService.saveSettings(settings);
  }

  /// Reset to defaults
  Future<void> resetToDefaults() async {
    await _storageService.resetToDefaults();
  }
}