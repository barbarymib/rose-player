import 'dart:async';
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:rose_player/core/services/settings_service.dart';

part 'settings_event.dart';
part 'settings_state.dart';

class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  final SettingsService settingsService;

  SettingsBloc({
    required this.settingsService,
  }) : super(const SettingsInitial()) {
    on<LoadSettings>(_onLoadSettings);
    on<ChangeTheme>(_onChangeTheme);
    on<ChangeLanguage>(_onChangeLanguage);
    on<ToggleNotifications>(_onToggleNotifications);
    on<ChangeVideoQuality>(_onChangeVideoQuality);
    on<ChangePlaybackSpeed>(_onChangePlaybackSpeed);
    on<ToggleAutoPlay>(_onToggleAutoPlay);
    on<ChangeSubtitleSettings>(_onChangeSubtitleSettings);
    on<ClearCache>(_onClearCache);
    on<ExportSettings>(_onExportSettings);
    on<ImportSettings>(_onImportSettings);
    on<ResetSettings>(_onResetSettings);
    on<ChangeSendAnalytics>(_onChangeSendAnalytics);
  }

  Future<void> _onLoadSettings(
    LoadSettings event,
    Emitter<SettingsState> emit,
  ) async {
    emit(const SettingsLoading());
    
    try {
      final settings = await settingsService.getSettings();
      emit(SettingsLoaded(settings: settings));
    } catch (e) {
      emit(SettingsError(message: 'Failed to load settings: ${e.toString()}'));
    }
  }

  Future<void> _onChangeTheme(
    ChangeTheme event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      await settingsService.setTheme(event.theme);
      add(LoadSettings());
    } catch (e) {
      emit(SettingsError(message: 'Failed to change theme: ${e.toString()}'));
    }
  }

  Future<void> _onChangeLanguage(
    ChangeLanguage event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      await settingsService.setLanguage(event.language);
      add(LoadSettings());
    } catch (e) {
      emit(SettingsError(message: 'Failed to change language: ${e.toString()}'));
    }
  }

  Future<void> _onToggleNotifications(
    ToggleNotifications event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      await settingsService.setNotificationsEnabled(event.enabled);
      add(LoadSettings());
    } catch (e) {
      emit(SettingsError(message: 'Failed to toggle notifications: ${e.toString()}'));
    }
  }

  Future<void> _onChangeVideoQuality(
    ChangeVideoQuality event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      await settingsService.setVideoQuality(event.quality);
      add(LoadSettings());
    } catch (e) {
      emit(SettingsError(message: 'Failed to change video quality: ${e.toString()}'));
    }
  }

  Future<void> _onChangePlaybackSpeed(
    ChangePlaybackSpeed event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      await settingsService.setPlaybackSpeed(event.speed);
      add(LoadSettings());
    } catch (e) {
      emit(SettingsError(message: 'Failed to change playback speed: ${e.toString()}'));
    }
  }

  Future<void> _onToggleAutoPlay(
    ToggleAutoPlay event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      await settingsService.setAutoPlayEnabled(event.enabled);
      add(LoadSettings());
    } catch (e) {
      emit(SettingsError(message: 'Failed to toggle autoplay: ${e.toString()}'));
    }
  }

  Future<void> _onChangeSubtitleSettings(
    ChangeSubtitleSettings event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      await settingsService.setSubtitleSettings(event.settings);
      add(LoadSettings());
    } catch (e) {
      emit(SettingsError(message: 'Failed to change subtitle settings: ${e.toString()}'));
    }
  }

  Future<void> _onClearCache(
    ClearCache event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      await settingsService.clearCache();
      emit(const SettingsCacheCleared());
      add(LoadSettings());
    } catch (e) {
      emit(SettingsError(message: 'Failed to clear cache: ${e.toString()}'));
    }
  }

  Future<void> _onExportSettings(
    ExportSettings event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      final settings = await settingsService.exportSettings();
      emit(SettingsExported(settings: settings));
    } catch (e) {
      emit(SettingsError(message: 'Failed to export settings: ${e.toString()}'));
    }
  }

  Future<void> _onImportSettings(
    ImportSettings event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      await settingsService.importSettings(event.settings);
      emit(const SettingsImported());
      add(LoadSettings());
    } catch (e) {
      emit(SettingsError(message: 'Failed to import settings: ${e.toString()}'));
    }
  }

  Future<void> _onResetSettings(
    ResetSettings event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      await settingsService.resetToDefaults();
      emit(const SettingsReset());
      add(LoadSettings());
    } catch (e) {
      emit(SettingsError(message: 'Failed to reset settings: ${e.toString()}'));
    }
  }

  Future<void> _onChangeSendAnalytics(
    ChangeSendAnalytics event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      await settingsService.setSendAnalytics(event.enabled);
      add(LoadSettings());
    } catch (e) {
      emit(SettingsError(message: 'Failed to change analytics setting: ${e.toString()}'));
    }
  }
}