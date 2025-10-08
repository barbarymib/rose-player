import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rose_player/core/notifications/notification_service.dart';
import 'package:rose_player/core/settings/settings_manager.dart';
import 'package:rose_player/core/analytics/analytics_manager.dart';
import 'package:rose_player/core/localization/app_localizations.dart';
import 'package:rose_player/presentation/widgets/common/custom_app_bar.dart';

/// Model for notification settings
class NotificationSettings {
  final bool enabled;
  final bool pushNotifications;
  final bool localNotifications;
  final bool downloadNotifications;
  final bool syncNotifications;
  final bool recommendationNotifications;
  final bool watchPartyNotifications;
  final bool emailNotifications;
  final bool soundEnabled;
  final bool vibrationEnabled;
  final NotificationPriority defaultPriority;
  final bool quietHoursEnabled;
  final TimeOfDay quietHoursStart;
  final TimeOfDay quietHoursEnd;
  final Map<String, bool> categorySettings;

  const NotificationSettings({
    this.enabled = true,
    this.pushNotifications = true,
    this.localNotifications = true,
    this.downloadNotifications = true,
    this.syncNotifications = true,
    this.recommendationNotifications = false,
    this.watchPartyNotifications = true,
    this.emailNotifications = false,
    this.soundEnabled = true,
    this.vibrationEnabled = true,
    this.defaultPriority = NotificationPriority.normal,
    this.quietHoursEnabled = false,
    this.quietHoursStart = const TimeOfDay(hour: 22, minute: 0),
    this.quietHoursEnd = const TimeOfDay(hour: 7, minute: 0),
    this.categorySettings = const {},
  });

  /// Create a copy with updated fields
  NotificationSettings copyWith({
    bool? enabled,
    bool? pushNotifications,
    bool? localNotifications,
    bool? downloadNotifications,
    bool? syncNotifications,
    bool? recommendationNotifications,
    bool? watchPartyNotifications,
    bool? emailNotifications,
    bool? soundEnabled,
    bool? vibrationEnabled,
    NotificationPriority? defaultPriority,
    bool? quietHoursEnabled,
    TimeOfDay? quietHoursStart,
    TimeOfDay? quietHoursEnd,
    Map<String, bool>? categorySettings,
  }) {
    return NotificationSettings(
      enabled: enabled ?? this.enabled,
      pushNotifications: pushNotifications ?? this.pushNotifications,
      localNotifications: localNotifications ?? this.localNotifications,
      downloadNotifications: downloadNotifications ?? this.downloadNotifications,
      syncNotifications: syncNotifications ?? this.syncNotifications,
      recommendationNotifications: recommendationNotifications ?? this.recommendationNotifications,
      watchPartyNotifications: watchPartyNotifications ?? this.watchPartyNotifications,
      emailNotifications: emailNotifications ?? this.emailNotifications,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      defaultPriority: defaultPriority ?? this.defaultPriority,
      quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
      quietHoursStart: quietHoursStart ?? this.quietHoursStart,
      quietHoursEnd: quietHoursEnd ?? this.quietHoursEnd,
      categorySettings: categorySettings ?? this.categorySettings,
    );
  }
}

/// Cubit for managing notification settings state
class NotificationSettingsCubit extends Cubit<NotificationSettings> {
  final NotificationService _notificationService;
  final SettingsManager _settingsManager;
  final AnalyticsManager _analyticsManager;

  NotificationSettingsCubit({
    required NotificationService notificationService,
    required SettingsManager settingsManager,
    required AnalyticsManager analyticsManager,
  }) : _notificationService = notificationService,
       _settingsManager = settingsManager,
       _analyticsManager = analyticsManager,
       super(const NotificationSettings()) {
    _loadSettings();
  }

  /// Load notification settings
  Future<void> _loadSettings() async {
    try {
      final settingsData = await _settingsManager.getValue('notification_settings', {});
      
      final settings = NotificationSettings(
        enabled: settingsData['enabled'] ?? true,
        pushNotifications: settingsData['pushNotifications'] ?? true,
        localNotifications: settingsData['localNotifications'] ?? true,
        downloadNotifications: settingsData['downloadNotifications'] ?? true,
        syncNotifications: settingsData['syncNotifications'] ?? true,
        recommendationNotifications: settingsData['recommendationNotifications'] ?? false,
        watchPartyNotifications: settingsData['watchPartyNotifications'] ?? true,
        emailNotifications: settingsData['emailNotifications'] ?? false,
        soundEnabled: settingsData['soundEnabled'] ?? true,
        vibrationEnabled: settingsData['vibrationEnabled'] ?? true,
        defaultPriority: NotificationPriority.values.firstWhere(
          (p) => p.name == settingsData['defaultPriority'],
          orElse: () => NotificationPriority.normal,
        ),
        quietHoursEnabled: settingsData['quietHoursEnabled'] ?? false,
        quietHoursStart: _parseTimeOfDay(settingsData['quietHoursStart']) ?? const TimeOfDay(hour: 22, minute: 0),
        quietHoursEnd: _parseTimeOfDay(settingsData['quietHoursEnd']) ?? const TimeOfDay(hour: 7, minute: 0),
        categorySettings: Map<String, bool>.from(settingsData['categorySettings'] ?? {}),
      );

      emit(settings);
    } catch (e) {
      // Keep default settings if loading fails
      emit(state);
    }
  }

  /// Parse TimeOfDay from string
  TimeOfDay? _parseTimeOfDay(String? timeString) {
    if (timeString == null) return null;
    
    try {
      final parts = timeString.split(':');
      if (parts.length == 2) {
        final hour = int.parse(parts[0]);
        final minute = int.parse(parts[1]);
        return TimeOfDay(hour: hour, minute: minute);
      }
    } catch (e) {
      return null;
    }
    return null;
  }

  /// Format TimeOfDay to string
  String _formatTimeOfDay(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  /// Save notification settings
  Future<void> _saveSettings() async {
    try {
      final settingsData = {
        'enabled': state.enabled,
        'pushNotifications': state.pushNotifications,
        'localNotifications': state.localNotifications,
        'downloadNotifications': state.downloadNotifications,
        'syncNotifications': state.syncNotifications,
        'recommendationNotifications': state.recommendationNotifications,
        'watchPartyNotifications': state.watchPartyNotifications,
        'emailNotifications': state.emailNotifications,
        'soundEnabled': state.soundEnabled,
        'vibrationEnabled': state.vibrationEnabled,
        'defaultPriority': state.defaultPriority.name,
        'quietHoursEnabled': state.quietHoursEnabled,
        'quietHoursStart': _formatTimeOfDay(state.quietHoursStart),
        'quietHoursEnd': _formatTimeOfDay(state.quietHoursEnd),
        'categorySettings': state.categorySettings,
      };

      await _settingsManager.setValue('notification_settings', settingsData);
      
      // Apply settings to notification service
      await _applySettingsToService();
    } catch (e) {
      // Handle save error silently
    }
  }

  /// Apply settings to notification service
  Future<void> _applySettingsToService() async {
    try {
      // Enable/disable notifications
      if (state.enabled) {
        await _notificationService.enableNotifications();
      } else {
        await _notificationService.disableNotifications();
      }

      // Configure notification channels based on settings
      await _notificationService.configureChannels({
        'downloads': state.downloadNotifications,
        'sync': state.syncNotifications,
        'recommendations': state.recommendationNotifications,
        'watch_party': state.watchPartyNotifications,
      });
    } catch (e) {
      // Handle configuration error silently
    }
  }

  /// Update notification enabled state
  Future<void> updateEnabled(bool enabled) async {
    final newSettings = state.copyWith(enabled: enabled);
    emit(newSettings);
    await _saveSettings();
    
    _analyticsManager.trackUserInteraction(
      interactionType: 'notification_settings_changed',
      interactionTarget: 'enabled',
      additionalData: {'value': enabled},
    );
  }

  /// Update push notifications setting
  Future<void> updatePushNotifications(bool enabled) async {
    final newSettings = state.copyWith(pushNotifications: enabled);
    emit(newSettings);
    await _saveSettings();
    
    _analyticsManager.trackUserInteraction(
      interactionType: 'notification_settings_changed',
      interactionTarget: 'push_notifications',
      additionalData: {'value': enabled},
    );
  }

  /// Update local notifications setting
  Future<void> updateLocalNotifications(bool enabled) async {
    final newSettings = state.copyWith(localNotifications: enabled);
    emit(newSettings);
    await _saveSettings();
    
    _analyticsManager.trackUserInteraction(
      interactionType: 'notification_settings_changed',
      interactionTarget: 'local_notifications',
      additionalData: {'value': enabled},
    );
  }

  /// Update download notifications setting
  Future<void> updateDownloadNotifications(bool enabled) async {
    final newSettings = state.copyWith(downloadNotifications: enabled);
    emit(newSettings);
    await _saveSettings();
    
    _analyticsManager.trackUserInteraction(
      interactionType: 'notification_settings_changed',
      interactionTarget: 'download_notifications',
      additionalData: {'value': enabled},
    );
  }

  /// Update sync notifications setting
  Future<void> updateSyncNotifications(bool enabled) async {
    final newSettings = state.copyWith(syncNotifications: enabled);
    emit(newSettings);
    await _saveSettings();
    
    _analyticsManager.trackUserInteraction(
      interactionType: 'notification_settings_changed',
      interactionTarget: 'sync_notifications',
      additionalData: {'value': enabled},
    );
  }

  /// Update recommendation notifications setting
  Future<void> updateRecommendationNotifications(bool enabled) async {
    final newSettings = state.copyWith(recommendationNotifications: enabled);
    emit(newSettings);
    await _saveSettings();
    
    _analyticsManager.trackUserInteraction(
      interactionType: 'notification_settings_changed',
      interactionTarget: 'recommendation_notifications',
      additionalData: {'value': enabled},
    );
  }

  /// Update watch party notifications setting
  Future<void> updateWatchPartyNotifications(bool enabled) async {
    final newSettings = state.copyWith(watchPartyNotifications: enabled);
    emit(newSettings);
    await _saveSettings();
    
    _analyticsManager.trackUserInteraction(
      interactionType: 'notification_settings_changed',
      interactionTarget: 'watch_party_notifications',
      additionalData: {'value': enabled},
    );
  }

  /// Update sound setting
  Future<void> updateSoundEnabled(bool enabled) async {
    final newSettings = state.copyWith(soundEnabled: enabled);
    emit(newSettings);
    await _saveSettings();
    
    _analyticsManager.trackUserInteraction(
      interactionType: 'notification_settings_changed',
      interactionTarget: 'sound_enabled',
      additionalData: {'value': enabled},
    );
  }

  /// Update vibration setting
  Future<void> updateVibrationEnabled(bool enabled) async {
    final newSettings = state.copyWith(vibrationEnabled: enabled);
    emit(newSettings);
    await _saveSettings();
    
    _analyticsManager.trackUserInteraction(
      interactionType: 'notification_settings_changed',
      interactionTarget: 'vibration_enabled',
      additionalData: {'value': enabled},
    );
  }

  /// Update default priority
  Future<void> updateDefaultPriority(NotificationPriority priority) async {
    final newSettings = state.copyWith(defaultPriority: priority);
    emit(newSettings);
    await _saveSettings();
    
    _analyticsManager.trackUserInteraction(
      interactionType: 'notification_settings_changed',
      interactionTarget: 'default_priority',
      additionalData: {'priority': priority.name},
    );
  }

  /// Update quiet hours settings
  Future<void> updateQuietHours({
    bool? enabled,
    TimeOfDay? startTime,
    TimeOfDay? endTime,
  }) async {
    final newSettings = state.copyWith(
      quietHoursEnabled: enabled ?? state.quietHoursEnabled,
      quietHoursStart: startTime ?? state.quietHoursStart,
      quietHoursEnd: endTime ?? state.quietHoursEnd,
    );
    emit(newSettings);
    await _saveSettings();
    
    _analyticsManager.trackUserInteraction(
      interactionType: 'notification_settings_changed',
      interactionTarget: 'quiet_hours',
      additionalData: {
        'enabled': enabled ?? state.quietHoursEnabled,
        'start_time': startTime != null ? '${startTime.hour}:${startTime.minute}' : null,
        'end_time': endTime != null ? '${endTime.hour}:${endTime.minute}' : null,
      },
    );
  }

  /// Reset all settings to defaults
  Future<void> resetToDefaults() async {
    emit(const NotificationSettings());
    await _saveSettings();
    
    _analyticsManager.trackUserInteraction(
      interactionType: 'notification_settings_changed',
      interactionTarget: 'reset_to_defaults',
    );
  }
}

/// Notification settings screen
class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => NotificationSettingsCubit(
        notificationService: NotificationService(),
        settingsManager: SettingsManager(),
        analyticsManager: AnalyticsManager(),
      ),
      child: const _NotificationSettingsView(),
    );
  }
}

class _NotificationSettingsView extends StatelessWidget {
  const _NotificationSettingsView();

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    
    return Scaffold(
      appBar: CustomAppBar(
        title: 'Notification Settings',
        showBackButton: true,
      ),
      body: BlocBuilder<NotificationSettingsCubit, NotificationSettings>(
        builder: (context, settings) {
          return ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              _buildMainSwitch(context, settings),
              const SizedBox(height: 16),
              _buildNotificationTypes(context, settings),
              const SizedBox(height: 16),
              _buildSoundAndVibration(context, settings),
              const SizedBox(height: 16),
              _buildQuietHours(context, settings),
              const SizedBox(height: 16),
              _buildAdvancedSettings(context, settings),
              const SizedBox(height: 32),
              _buildResetButton(context),
            ],
          );
        },
      ),
    );
  }

  /// Build main notification switch
  Widget _buildMainSwitch(BuildContext context, NotificationSettings settings) {
    return Card(
      child: SwitchListTile(
        title: const Text('Enable Notifications'),
        subtitle: const Text('Turn on to receive all notifications'),
        value: settings.enabled,
        onChanged: (value) {
          context.read<NotificationSettingsCubit>().updateEnabled(value);
        },
      ),
    );
  }

  /// Build notification types section
  Widget _buildNotificationTypes(BuildContext context, NotificationSettings settings) {
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              'Notification Types',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          SwitchListTile(
            title: const Text('Push Notifications'),
            subtitle: const Text('Receive notifications from our servers'),
            value: settings.pushNotifications,
            onChanged: settings.enabled
                ? (value) {
                    context.read<NotificationSettingsCubit>().updatePushNotifications(value);
                  }
                : null,
          ),
          SwitchListTile(
            title: const Text('Local Notifications'),
            subtitle: const Text('App-generated notifications'),
            value: settings.localNotifications,
            onChanged: settings.enabled
                ? (value) {
                    context.read<NotificationSettingsCubit>().updateLocalNotifications(value);
                  }
                : null,
          ),
          SwitchListTile(
            title: const Text('Download Notifications'),
            subtitle: const Text('Updates about your downloads'),
            value: settings.downloadNotifications,
            onChanged: settings.enabled
                ? (value) {
                    context.read<NotificationSettingsCubit>().updateDownloadNotifications(value);
                  }
                : null,
          ),
          SwitchListTile(
            title: const Text('Sync Notifications'),
            subtitle: const Text('Data synchronization updates'),
    value: settings.syncNotifications,
            onChanged: settings.enabled
                ? (value) {
                    context.read<NotificationSettingsCubit>().updateSyncNotifications(value);
                  }
                : null,
          ),
          SwitchListTile(
            title: const Text('Watch Party Notifications'),
            subtitle: const Text('Invitations and party updates'),
            value: settings.watchPartyNotifications,
            onChanged: settings.enabled
                ? (value) {
                    context.read<NotificationSettingsCubit>().updateWatchPartyNotifications(value);
                  }
                : null,
          ),
          SwitchListTile(
            title: const Text('Recommendation Notifications'),
            subtitle: const Text('New content recommendations'),
            value: settings.recommendationNotifications,
            onChanged: settings.enabled
                ? (value) {
                    context.read<NotificationSettingsCubit>().updateRecommendationNotifications(value);
                  }
                : null,
          ),
        ],
      ),
    );
  }

  /// Build sound and vibration settings
  Widget _buildSoundAndVibration(BuildContext context, NotificationSettings settings) {
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              'Sound & Vibration',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          SwitchListTile(
            title: const Text('Sound'),
            subtitle: const Text('Play sound for notifications'),
            value: settings.soundEnabled,
            onChanged: settings.enabled
                ? (value) {
                    context.read<NotificationSettingsCubit>().updateSoundEnabled(value);
                  }
                : null,
          ),
          SwitchListTile(
            title: const Text('Vibration'),
            subtitle: const Text('Vibrate for notifications'),
            value: settings.vibrationEnabled,
            onChanged: settings.enabled
                ? (value) {
                    context.read<NotificationSettingsCubit>().updateVibrationEnabled(value);
                  }
                : null,
          ),
          ListTile(
            title: const Text('Default Priority'),
            subtitle: Text(_getPriorityText(settings.defaultPriority)),
            onTap: settings.enabled
                ? () => _showPriorityDialog(context, settings)
                : null,
          ),
        ],
      ),
    );
  }

  /// Build quiet hours section
  Widget _buildQuietHours(BuildContext context, NotificationSettings settings) {
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              'Quiet Hours',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          SwitchListTile(
            title: const Text('Enable Quiet Hours'),
            subtitle: const Text('Silence notifications during specified hours'),
            value: settings.quietHoursEnabled,
            onChanged: settings.enabled
                ? (value) {
                    context.read<NotificationSettingsCubit>().updateQuietHours(enabled: value);
                  }
                : null,
          ),
          if (settings.quietHoursEnabled) ...[
            ListTile(
              title: const Text('Start Time'),
              subtitle: Text(_formatTimeOfDay(settings.quietHoursStart)),
              onTap: settings.enabled
                  ? () => _showTimePicker(context, settings, isStartTime: true)
                  : null,
            ),
            ListTile(
              title: const Text('End Time'),
              subtitle: Text(_formatTimeOfDay(settings.quietHoursEnd)),
              onTap: settings.enabled
                  ? () => _showTimePicker(context, settings, isStartTime: false)
                  : null,
            ),
          ],
        ],
      ),
    );
  }

  /// Build advanced settings
  Widget _buildAdvancedSettings(BuildContext context, NotificationSettings settings) {
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              'Advanced Settings',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          SwitchListTile(
            title: const Text('Email Notifications'),
            subtitle: const Text('Receive notifications via email'),
            value: settings.emailNotifications,
            onChanged: settings.enabled
                ? (value) {
                    // Email notifications would require additional setup
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Email notifications require account setup'),
                      ),
                    );
                  }
                : null,
          ),
          ListTile(
            title: const Text('Notification History'),
            subtitle: const Text('View recent notifications'),
            onTap: () {
              // Navigate to notification history screen
              Navigator.pushNamed(context, '/notification_history');
            },
          ),
        ],
      ),
    );
  }

  /// Build reset button
  Widget _buildResetButton(BuildContext context) {
    return Center(
      child: ElevatedButton.icon(
        onPressed: () => _showResetDialog(context),
        icon: const Icon(Icons.restore),
        label: const Text('Reset to Defaults'),
        style: ElevatedButton.styleFrom(
          backgroundColor: Theme.of(context).colorScheme.error,
          foregroundColor: Theme.of(context).colorScheme.onError,
        ),
      ),
    );
  }

  /// Format TimeOfDay for display
  String _formatTimeOfDay(TimeOfDay time) {
    final hour = time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  /// Get priority text
  String _getPriorityText(NotificationPriority priority) {
    switch (priority) {
      case NotificationPriority.low:
        return 'Low';
      case NotificationPriority.normal:
        return 'Normal';
      case NotificationPriority.high:
        return 'High';
      case NotificationPriority.critical:
        return 'Critical';
    }
  }

  /// Show priority selection dialog
  void _showPriorityDialog(BuildContext context, NotificationSettings settings) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Default Priority'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: NotificationPriority.values.map((priority) => 
            RadioListTile<NotificationPriority>(
              title: Text(_getPriorityText(priority)),
              value: priority,
              groupValue: settings.defaultPriority,
              onChanged: (value) {
                if (value != null) {
                  Navigator.pop(context);
                  context.read<NotificationSettingsCubit>().updateDefaultPriority(value);
                }
              },
            ),
          ).toList(),
        ),
      ),
    );
  }

  /// Show time picker dialog
  Future<void> _showTimePicker(
    BuildContext context,
    NotificationSettings settings, {
    required bool isStartTime,
  }) async {
    final initialTime = isStartTime ? settings.quietHoursStart : settings.quietHoursEnd;
    
    final selectedTime = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );

    if (selectedTime != null) {
      context.read<NotificationSettingsCubit>().updateQuietHours(
        startTime: isStartTime ? selectedTime : null,
        endTime: !isStartTime ? selectedTime : null,
      );
    }
  }

  /// Show reset confirmation dialog
  void _showResetDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset to Defaults'),
        content: const Text('Are you sure you want to reset all notification settings to their default values?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              context.read<NotificationSettingsCubit>().resetToDefaults();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Settings reset to defaults'),
                ),
              );
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }
}