import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rose_player/core/localization/app_localizations.dart';
import 'package:rose_player/core/error/feedback_service.dart';
import 'package:rose_player/core/error/loading_widget.dart';
import 'package:rose_player/presentation/parental_controls/parental_controls_screen.dart';
import 'package:rose_player/presentation/settings/cubit/settings_cubit.dart';
import 'package:rose_player/presentation/settings/cubit/settings_state.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<SettingsCubit>().loadSettings();
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(localizations.settings),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: _showAppInfo,
            tooltip: localizations.about,
          ),
        ],
      ),
      body: BlocBuilder<SettingsCubit, SettingsState>(
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(child: LoadingWidget.large());
          }

          if (state.error != null) {
            return Center(
              child: RetryWidget.genericError(
                context: context,
                onRetry: () => context.read<SettingsCubit>().loadSettings(),
                customMessage: state.error,
              ),
            );
          }

          return _buildSettingsList(context, state);
        },
      ),
    );
  }

  Widget _buildSettingsList(BuildContext context, SettingsState state) {
    final localizations = AppLocalizations.of(context);
    
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        _buildSectionHeader(localizations.general),
        _buildThemeSettings(context, state),
        _buildLanguageSettings(context, state),
        _buildSectionHeader(localizations.player),
        _buildPlayerSettings(context, state),
        _buildSectionHeader(localizations.network),
        _buildNetworkSettings(context, state),
        _buildSectionHeader(localizations.parentalControls),
        _buildParentalControlsSettings(context, state),
        _buildSectionHeader(localizations.storage),
        _buildStorageSettings(context, state),
        _buildSectionHeader(localizations.advanced),
        _buildAdvancedSettings(context, state),
        const SizedBox(height: 32),
        _buildDangerZone(context, state),
        const SizedBox(height: 32),
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Theme.of(context).colorScheme.primary,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildThemeSettings(BuildContext context, SettingsState state) {
    final localizations = AppLocalizations.of(context);
    
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.brightness_6),
            title: Text(localizations.theme),
            subtitle: Text(_getThemeSubtitle(context, state)),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () => _showThemeDialog(context, state),
          ),
          const Divider(height: 1),
          SwitchListTile(
            title: Text(localizations.autoDarkMode),
            subtitle: Text(localizations.autoDarkModeDescription),
            value: state.autoDarkMode,
            onChanged: (value) {
              context.read<SettingsCubit>().toggleAutoDarkMode(value);
            },
            secondary: const Icon(Icons.brightness_auto),
          ),
          if (state.autoDarkMode) ...[
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.schedule),
              title: Text(localizations.darkModeSchedule),
              subtitle: Text(_getScheduleSubtitle(context, state)),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => _showScheduleDialog(context, state),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLanguageSettings(BuildContext context, SettingsState state) {
    final localizations = AppLocalizations.of(context);
    
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: const Icon(Icons.language),
        title: Text(localizations.language),
        subtitle: Text(_getLanguageSubtitle(context, state)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () => _showLanguageDialog(context, state),
      ),
    );
  }

  Widget _buildPlayerSettings(BuildContext context, SettingsState state) {
    final localizations = AppLocalizations.of(context);
    
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.video_settings),
            title: Text(localizations.videoQuality),
            subtitle: Text(state.videoQuality),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () => _showVideoQualityDialog(context, state),
          ),
          const Divider(height: 1),
          SwitchListTile(
            title: Text(localizations.autoPlay),
            subtitle: Text(localizations.autoPlayDescription),
            value: state.autoPlay,
            onChanged: (value) {
              context.read<SettingsCubit>().toggleAutoPlay(value);
            },
            secondary: const Icon(Icons.play_arrow),
          ),
          const Divider(height: 1),
          SwitchListTile(
            title: Text(localizations.loopVideos),
            subtitle: Text(localizations.loopVideosDescription),
            value: state.loopVideos,
            onChanged: (value) {
              context.read<SettingsCubit>().toggleLoopVideos(value);
            },
            secondary: const Icon(Icons.repeat),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.volume_up),
            title: Text(localizations.defaultVolume),
            subtitle: Text('${state.defaultVolume}%'),
            trailing: SizedBox(
              width: 100,
              child: Slider(
                value: state.defaultVolume.toDouble(),
                min: 0,
                max: 100,
                divisions: 20,
                onChanged: (value) {
                  context.read<SettingsCubit>().setDefaultVolume(value.round());
                },
              ),
            ),
          ),
          const Divider(height: 1),
          SwitchListTile(
            title: Text(localizations.subtitlesEnabled),
            value: state.subtitlesEnabled,
            onChanged: (value) {
              context.read<SettingsCubit>().toggleSubtitles(value);
            },
            secondary: const Icon(Icons.subtitles),
          ),
          if (state.subtitlesEnabled) ...[
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.text_fields),
              title: Text(localizations.subtitleSize),
              subtitle: Text('${state.subtitleSize}px'),
              trailing: SizedBox(
                width: 100,
                child: Slider(
                  value: state.subtitleSize.toDouble(),
                  min: 12,
                  max: 24,
                  divisions: 12,
                  onChanged: (value) {
                    context.read<SettingsCubit>().setSubtitleSize(value.round());
                  },
                ),
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.color_lens),
              title: Text(localizations.subtitleColor),
              subtitle: Text(_getColorName(context, state.subtitleColor)),
              trailing: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: _parseColor(state.subtitleColor),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.grey.shade300),
                ),
              ),
              onTap: () => _showSubtitleColorDialog(context, state),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNetworkSettings(BuildContext context, SettingsState state) {
    final localizations = AppLocalizations.of(context);
    
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        children: [
          SwitchListTile(
            title: Text(localizations.allowMobileData),
            subtitle: Text(localizations.allowMobileDataDescription),
            value: state.allowMobileData,
            onChanged: (value) {
              context.read<SettingsCubit>().toggleAllowMobileData(value);
            },
            secondary: const Icon(Icons.network_cell),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.speed),
            title: Text(localizations.bufferSize),
            subtitle: Text('${state.bufferSize} MB'),
            trailing: SizedBox(
              width: 100,
              child: Slider(
                value: state.bufferSize.toDouble(),
                min: 1,
                max: 10,
                divisions: 9,
                onChanged: (value) {
                  context.read<SettingsCubit>().setBufferSize(value.round());
                },
              ),
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.timer),
            title: Text(localizations.networkTimeout),
            subtitle: Text('${state.networkTimeout} ${localizations.seconds}'),
            trailing: SizedBox(
              width: 100,
              child: Slider(
                value: state.networkTimeout.toDouble(),
                min: 5,
                max: 60,
                divisions: 11,
                onChanged: (value) {
                  context.read<SettingsCubit>().setNetworkTimeout(value.round());
                },
              ),
            ),
          ),
          const Divider(height: 1),
          SwitchListTile(
            title: Text(localizations.useProxy),
            subtitle: Text(localizations.useProxyDescription),
            value: state.useProxy,
            onChanged: (value) {
              context.read<SettingsCubit>().toggleUseProxy(value);
            },
            secondary: const Icon(Icons.vpn_key),
          ),
          if (state.useProxy) ...[
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.link),
              title: Text(localizations.proxyUrl),
              subtitle: Text(state.proxyUrl.isEmpty ? localizations.notSet : state.proxyUrl),
              trailing: const Icon(Icons.edit, size: 20),
              onTap: () => _showProxyDialog(context, state),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildParentalControlsSettings(BuildContext context, SettingsState state) {
    final localizations = AppLocalizations.of(context);
    
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        children: [
          SwitchListTile(
            title: Text(localizations.enableParentalControls),
            subtitle: Text(localizations.enableParentalControlsDescription),
            value: state.parentalControlsEnabled,
            onChanged: (value) {
              if (value) {
                _navigateToParentalControls(context);
              } else {
                context.read<SettingsCubit>().toggleParentalControls(false);
              }
            },
            secondary: const Icon(Icons.shield),
          ),
          if (state.parentalControlsEnabled) ...[
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.lock),
              title: Text(localizations.changePIN),
              subtitle: Text(localizations.changePINDescription),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => _navigateToParentalControls(context),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStorageSettings(BuildContext context, SettingsState state) {
    final localizations = AppLocalizations.of(context);
    
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        children: [
          SwitchListTile(
            title: Text(localizations.autoClearCache),
            subtitle: Text(localizations.autoClearCacheDescription),
            value: state.autoClearCache,
            onChanged: (value) {
              context.read<SettingsCubit>().toggleAutoClearCache(value);
            },
            secondary: const Icon(Icons.delete_outline),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.folder),
            title: Text(localizations.downloadLocation),
            subtitle: Text(state.downloadLocation),
            trailing: const Icon(Icons.folder_open, size: 20),
            onTap: () => _showDownloadLocationDialog(context, state),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.storage),
            title: Text(localizations.maxCacheSize),
            subtitle: Text('${state.maxCacheSize} MB'),
            trailing: SizedBox(
              width: 100,
              child: Slider(
                value: state.maxCacheSize.toDouble(),
                min: 100,
                max: 2000,
                divisions: 19,
                onChanged: (value) {
                  context.read<SettingsCubit>().setMaxCacheSize(value.round());
                },
              ),
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.clear_all),
            title: Text(localizations.clearCache),
            subtitle: Text(localizations.clearCacheDescription),
            trailing: const Icon(Icons.delete, size: 20),
            onTap: () => _showClearCacheDialog(context),
          ),
        ],
      ),
    );
  }

  Widget _buildAdvancedSettings(BuildContext context, SettingsState state) {
    final localizations = AppLocalizations.of(context);
    
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        children: [
          SwitchListTile(
            title: Text(localizations.enableDebugMode),
            subtitle: Text(localizations.enableDebugModeDescription),
            value: state.debugMode,
            onChanged: (value) {
              context.read<SettingsCubit>().toggleDebugMode(value);
            },
            secondary: const Icon(Icons.bug_report),
          ),
          const Divider(height: 1),
          SwitchListTile(
            title: Text(localizations.sendAnalytics),
            subtitle: Text(localizations.sendAnalyticsDescription),
            value: state.sendAnalytics,
            onChanged: (value) {
              context.read<SettingsCubit>().toggleSendAnalytics(value);
            },
            secondary: const Icon(Icons.analytics),
          ),
          const Divider(height: 1),
          SwitchListTile(
            title: Text(localizations.crashReporting),
            subtitle: Text(localizations.crashReportingDescription),
            value: state.crashReporting,
            onChanged: (value) {
              context.read<SettingsCubit>().toggleCrashReporting(value);
            },
            secondary: const Icon(Icons.report),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.code),
            title: Text(localizations.appVersion),
            subtitle: Text(state.appVersion),
            trailing: const Icon(Icons.copy, size: 20),
            onTap: () => _copyVersionToClipboard(context, state.appVersion),
          ),
        ],
      ),
    );
  }

  Widget _buildDangerZone(BuildContext context, SettingsState state) {
    final localizations = AppLocalizations.of(context);
    
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      color: Colors.red.shade50,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Icon(Icons.warning, color: Colors.red.shade700),
                const SizedBox(width: 8),
                Text(
                  localizations.dangerZone,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.red.shade700,
                  ),
                ),
              ],
            ),
          ),
          ListTile(
            leading: Icon(Icons.restore, color: Colors.red.shade700),
            title: Text(
              localizations.resetAllSettings,
              style: TextStyle(color: Colors.red.shade700),
            ),
            subtitle: Text(localizations.resetAllSettingsDescription),
            onTap: () => _showResetSettingsDialog(context),
          ),
          const Divider(height: 1, color: Colors.red),
          ListTile(
            leading: Icon(Icons.delete_forever, color: Colors.red.shade700),
            title: Text(
              localizations.clearAllData,
              style: TextStyle(color: Colors.red.shade700),
            ),
            subtitle: Text(localizations.clearAllDataDescription),
            onTap: () => _showClearAllDataDialog(context),
          ),
        ],
      ),
    );
  }

  // Helper methods
  String _getThemeSubtitle(BuildContext context, SettingsState state) {
    final localizations = AppLocalizations.of(context);
    switch (state.themeMode) {
      case ThemeMode.light:
        return localizations.lightTheme;
      case ThemeMode.dark:
        return localizations.darkTheme;
      case ThemeMode.system:
      default:
        return localizations.systemTheme;
    }
  }

  String _getLanguageSubtitle(BuildContext context, SettingsState state) {
    final localizations = AppLocalizations.of(context);
    switch (state.languageCode) {
      case 'ar':
        return 'العربية';
      case 'en':
      default:
        return 'English';
    }
  }

  String _getScheduleSubtitle(BuildContext context, SettingsState state) {
    final localizations = AppLocalizations.of(context);
    return '${state.darkModeStartTime.format(context)} - ${state.darkModeEndTime.format(context)}';
  }

  String _getColorName(BuildContext context, String colorString) {
    final localizations = AppLocalizations.of(context);
    switch (colorString.toLowerCase()) {
      case 'white':
        return localizations.white;
      case 'black':
        return localizations.black;
      case 'red':
        return localizations.red;
      case 'green':
        return localizations.green;
      case 'blue':
        return localizations.blue;
      case 'yellow':
        return localizations.yellow;
      case 'orange':
        return localizations.orange;
      case 'purple':
        return localizations.purple;
      case 'pink':
        return localizations.pink;
      default:
        return colorString;
    }
  }

  Color _parseColor(String colorString) {
    switch (colorString.toLowerCase()) {
      case 'white':
        return Colors.white;
      case 'black':
        return Colors.black;
      case 'red':
        return Colors.red;
      case 'green':
        return Colors.green;
      case 'blue':
        return Colors.blue;
      case 'yellow':
        return Colors.yellow;
      case 'orange':
        return Colors.orange;
      case 'purple':
        return Colors.purple;
      case 'pink':
        return Colors.pink;
      default:
        return Colors.white;
    }
  }

  // Dialog methods
  void _showThemeDialog(BuildContext context, SettingsState state) {
    final localizations = AppLocalizations.of(context);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(localizations.chooseTheme),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<ThemeMode>(
              title: Text(localizations.lightTheme),
              value: ThemeMode.light,
              groupValue: state.themeMode,
              onChanged: (value) {
                context.read<SettingsCubit>().setThemeMode(value!);
                Navigator.pop(context);
              },
            ),
            RadioListTile<ThemeMode>(
              title: Text(localizations.darkTheme),
              value: ThemeMode.dark,
              groupValue: state.themeMode,
              onChanged: (value) {
                context.read<SettingsCubit>().setThemeMode(value!);
                Navigator.pop(context);
              },
            ),
            RadioListTile<ThemeMode>(
              title: Text(localizations.systemTheme),
              value: ThemeMode.system,
              groupValue: state.themeMode,
              onChanged: (value) {
                context.read<SettingsCubit>().setThemeMode(value!);
                Navigator.pop(context);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(localizations.cancel),
          ),
        ],
      ),
    );
  }

  void _showLanguageDialog(BuildContext context, SettingsState state) {
    final localizations = AppLocalizations.of(context);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(localizations.chooseLanguage),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<String>(
              title: const Text('English'),
              value: 'en',
              groupValue: state.languageCode,
              onChanged: (value) {
                context.read<SettingsCubit>().setLanguage(value!);
                Navigator.pop(context);
              },
            ),
            RadioListTile<String>(
              title: const Text('العربية'),
              value: 'ar',
              groupValue: state.languageCode,
              onChanged: (value) {
                context.read<SettingsCubit>().setLanguage(value!);
                Navigator.pop(context);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(localizations.cancel),
          ),
        ],
      ),
    );
  }

  void _showVideoQualityDialog(BuildContext context, SettingsState state) {
    final localizations = AppLocalizations.of(context);
    final qualities = ['Auto', '1080p', '720p', '480p', '360p', '240p'];
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(localizations.videoQuality),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: qualities.length,
            itemBuilder: (context, index) {
              final quality = qualities[index];
              return RadioListTile<String>(
                title: Text(quality),
                value: quality,
                groupValue: state.videoQuality,
                onChanged: (value) {
                  context.read<SettingsCubit>().setVideoQuality(value!);
                  Navigator.pop(context);
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(localizations.cancel),
          ),
        ],
      ),
    );
  }

  void _showScheduleDialog(BuildContext context, SettingsState state) {
    final localizations = AppLocalizations.of(context);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(localizations.darkModeSchedule),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(localizations.startTime),
              trailing: TextButton(
                onPressed: () async {
                  final time = await showTimePicker(
                    context: context,
                    initialTime: state.darkModeStartTime,
                  );
                  if (time != null) {
                    context.read<SettingsCubit>().setDarkModeSchedule(
                      startTime: time,
                      endTime: state.darkModeEndTime,
                    );
                    Navigator.pop(context);
                  }
                },
                child: Text(state.darkModeStartTime.format(context)),
              ),
            ),
            ListTile(
              title: Text(localizations.endTime),
              trailing: TextButton(
                onPressed: () async {
                  final time = await showTimePicker(
                    context: context,
                    initialTime: state.darkModeEndTime,
                  );
                  if (time != null) {
                    context.read<SettingsCubit>().setDarkModeSchedule(
                      startTime: state.darkModeStartTime,
                      endTime: time,
                    );
                    Navigator.pop(context);
                  }
                },
                child: Text(state.darkModeEndTime.format(context)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(localizations.close),
          ),
        ],
      ),
    );
  }

  void _showSubtitleColorDialog(BuildContext context, SettingsState state) {
    final localizations = AppLocalizations.of(context);
    final colors = [
      'white', 'black', 'red', 'green', 'blue', 'yellow', 'orange', 'purple', 'pink'
    ];
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(localizations.subtitleColor),
        content: SizedBox(
          width: double.maxFinite,
          child: GridView.builder(
            shrinkWrap: true,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: 2,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: colors.length,
            itemBuilder: (context, index) {
              final color = colors[index];
              return InkWell(
                onTap: () {
                  context.read<SettingsCubit>().setSubtitleColor(color);
                  Navigator.pop(context);
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: _parseColor(color),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: state.subtitleColor == color
                          ? Theme.of(context).primaryColor
                          : Colors.grey.shade300,
                      width: state.subtitleColor == color ? 2 : 1,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      _getColorName(context, color),
                      style: TextStyle(
                        color: color == 'black' ? Colors.white : Colors.black,
                        fontSize: 12,
                        fontWeight: state.subtitleColor == color
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(localizations.cancel),
          ),
        ],
      ),
    );
  }

  void _showProxyDialog(BuildContext context, SettingsState state) {
    final localizations = AppLocalizations.of(context);
    final controller = TextEditingController(text: state.proxyUrl);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(localizations.proxySettings),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: localizations.proxyUrl,
            hintText: 'http://proxy.example.com:8080',
            border: const OutlineInputBorder(),
          ),
          keyboardType: TextInputType.url,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(localizations.cancel),
          ),
          ElevatedButton(
            onPressed: () {
              context.read<SettingsCubit>().setProxyUrl(controller.text);
              Navigator.pop(context);
            },
            child: Text(localizations.save),
          ),
        ],
      ),
    );
  }

  void _showDownloadLocationDialog(BuildContext context, SettingsState state) {
    final localizations = AppLocalizations.of(context);
    final controller = TextEditingController(text: state.downloadLocation);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(localizations.downloadLocation),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: localizations.downloadPath,
            hintText: '/storage/downloads',
            border: const OutlineInputBorder(),
          ),
          keyboardType: TextInputType.text,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(localizations.cancel),
          ),
          ElevatedButton(
            onPressed: () {
              context.read<SettingsCubit>().setDownloadLocation(controller.text);
              Navigator.pop(context);
            },
            child: Text(localizations.save),
          ),
        ],
      ),
    );
  }

  void _showClearCacheDialog(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(localizations.clearCache),
        content: Text(localizations.clearCacheConfirmation),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(localizations.cancel),
          ),
          ElevatedButton(
            onPressed: () {
              context.read<SettingsCubit>().clearCache();
              Navigator.pop(context);
              context.showSuccess(localizations.cacheClearedSuccessfully);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text(localizations.clear),
          ),
        ],
      ),
    );
  }

  void _showResetSettingsDialog(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(localizations.resetAllSettings),
        content: Text(localizations.resetAllSettingsConfirmation),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(localizations.cancel),
          ),
          ElevatedButton(
            onPressed: () {
              context.read<SettingsCubit>().resetAllSettings();
              Navigator.pop(context);
              context.showSuccess(localizations.settingsResetSuccessfully);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text(localizations.reset),
          ),
        ],
      ),
    );
  }

  void _showClearAllDataDialog(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(localizations.clearAllData),
        content: Text(localizations.clearAllDataConfirmation),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(localizations.cancel),
          ),
          ElevatedButton(
            onPressed: () {
              context.read<SettingsCubit>().clearAllData();
              Navigator.pop(context);
              context.showSuccess(localizations.allDataClearedSuccessfully);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text(localizations.clear),
          ),
        ],
      ),
    );
  }

  void _showAppInfo() {
    final localizations = AppLocalizations.of(context);
    
    showAboutDialog(
      context: context,
      applicationName: 'Rose Player',
      applicationVersion: '1.0.0',
      applicationIcon: const FlutterLogo(),
      children: [
        Text(localizations.appDescription),
        const SizedBox(height: 16),
        Text('${localizations.developedBy}: Rose Player Team'),
        Text('${localizations.contact}: support@roseplayer.com'),
      ],
    );
  }

  void _navigateToParentalControls(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ParentalControlsScreen(),
      ),
    ).then((_) {
      // Refresh settings when returning from parental controls
      context.read<SettingsCubit>().loadSettings();
    });
  }

  void _copyVersionToClipboard(BuildContext context, String version) {
    Clipboard.setData(ClipboardData(text: version));
    context.showSuccess(AppLocalizations.of(context).versionCopiedToClipboard);
  }
}