part of 'settings_bloc.dart';

abstract class SettingsState extends Equatable {
  const SettingsState();

  @override
  List<Object> get props => [];
}

class SettingsInitial extends SettingsState {
  const SettingsInitial();
}

class SettingsLoading extends SettingsState {
  const SettingsLoading();
}

class SettingsLoaded extends SettingsState {
  final Map<String, dynamic> settings;

  const SettingsLoaded({
    required this.settings,
  });

  String get theme => settings['theme'] ?? 'system';
  String get language => settings['language'] ?? 'en';
  bool get notificationsEnabled => settings['notifications'] ?? true;
  String get videoQuality => settings['videoQuality'] ?? 'auto';
  double get playbackSpeed => settings['playbackSpeed'] ?? 1.0;
  bool get autoPlayEnabled => settings['autoPlay'] ?? true;
  Map<String, dynamic> get subtitleSettings => settings['subtitles'] ?? {};
  bool get sendAnalytics => settings['sendAnalytics'] ?? true;
  bool get isRtl => language == 'ar';

  @override
  List<Object> get props => [settings];
}

class SettingsError extends SettingsState {
  final String message;

  const SettingsError({
    required this.message,
  });

  @override
  List<Object> get props => [message];
}

class SettingsCacheCleared extends SettingsState {
  const SettingsCacheCleared();
}

class SettingsExported extends SettingsState {
  final Map<String, dynamic> settings;

  const SettingsExported({
    required this.settings,
  });

  @override
  List<Object> get props => [settings];
}

class SettingsImported extends SettingsState {
  const SettingsImported();
}

class SettingsReset extends SettingsState {
  const SettingsReset();
}