part of 'settings_bloc.dart';

abstract class SettingsEvent extends Equatable {
  const SettingsEvent();

  @override
  List<Object> get props => [];
}

class LoadSettings extends SettingsEvent {
  const LoadSettings();
}

class ChangeTheme extends SettingsEvent {
  final String theme;

  const ChangeTheme(this.theme);

  @override
  List<Object> get props => [theme];
}

class ChangeLanguage extends SettingsEvent {
  final String language;

  const ChangeLanguage(this.language);

  @override
  List<Object> get props => [language];
}

class ToggleNotifications extends SettingsEvent {
  final bool enabled;

  const ToggleNotifications(this.enabled);

  @override
  List<Object> get props => [enabled];
}

class ChangeVideoQuality extends SettingsEvent {
  final String quality;

  const ChangeVideoQuality(this.quality);

  @override
  List<Object> get props => [quality];
}

class ChangePlaybackSpeed extends SettingsEvent {
  final double speed;

  const ChangePlaybackSpeed(this.speed);

  @override
  List<Object> get props => [speed];
}

class ToggleAutoPlay extends SettingsEvent {
  final bool enabled;

  const ToggleAutoPlay(this.enabled);

  @override
  List<Object> get props => [enabled];
}

class ChangeSubtitleSettings extends SettingsEvent {
  final Map<String, dynamic> settings;

  const ChangeSubtitleSettings(this.settings);

  @override
  List<Object> get props => [settings];
}

class ClearCache extends SettingsEvent {
  const ClearCache();
}

class ExportSettings extends SettingsEvent {
  const ExportSettings();
}

class ImportSettings extends SettingsEvent {
  final Map<String, dynamic> settings;

  const ImportSettings(this.settings);

  @override
  List<Object> get props => [settings];
}

class ResetSettings extends SettingsEvent {
  const ResetSettings();
}

class ChangeSendAnalytics extends SettingsEvent {
  final bool enabled;

  const ChangeSendAnalytics(this.enabled);

  @override
  List<Object> get props => [enabled];
}