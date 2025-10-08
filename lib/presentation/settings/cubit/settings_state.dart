part of 'settings_cubit.dart';

class SettingsState extends Equatable {
  final bool isLoading;
  final String? error;
  
  // Theme settings
  final ThemeMode themeMode;
  final bool autoDarkMode;
  final TimeOfDay darkModeStartTime;
  final TimeOfDay darkModeEndTime;
  
  // Language settings
  final String languageCode;
  
  // Player settings
  final String videoQuality;
  final bool autoPlay;
  final bool loopVideos;
  final int defaultVolume;
  final bool subtitlesEnabled;
  final int subtitleSize;
  final String subtitleColor;
  
  // Network settings
  final bool allowMobileData;
  final int bufferSize;
  final int networkTimeout;
  final bool useProxy;
  final String proxyUrl;
  
  // Parental controls
  final bool parentalControlsEnabled;
  
  // Storage settings
  final bool autoClearCache;
  final String downloadLocation;
  final int maxCacheSize;
  
  // Advanced settings
  final bool debugMode;
  final bool sendAnalytics;
  final bool crashReporting;
  final String appVersion;

  const SettingsState({
    this.isLoading = false,
    this.error,
    this.themeMode = ThemeMode.system,
    this.autoDarkMode = false,
    this.darkModeStartTime = const TimeOfDay(hour: 20, minute: 0),
    this.darkModeEndTime = const TimeOfDay(hour: 6, minute: 0),
    this.languageCode = 'en',
    this.videoQuality = 'Auto',
    this.autoPlay = true,
    this.loopVideos = false,
    this.defaultVolume = 50,
    this.subtitlesEnabled = true,
    this.subtitleSize = 16,
    this.subtitleColor = 'white',
    this.allowMobileData = true,
    this.bufferSize = 5,
    this.networkTimeout = 30,
    this.useProxy = false,
    this.proxyUrl = '',
    this.parentalControlsEnabled = false,
    this.autoClearCache = true,
    this.downloadLocation = '/storage/downloads',
    this.maxCacheSize = 500,
    this.debugMode = false,
    this.sendAnalytics = true,
    this.crashReporting = true,
    this.appVersion = '1.0.0',
  });

  SettingsState copyWith({
    bool? isLoading,
    String? error,
    ThemeMode? themeMode,
    bool? autoDarkMode,
    TimeOfDay? darkModeStartTime,
    TimeOfDay? darkModeEndTime,
    String? languageCode,
    String? videoQuality,
    bool? autoPlay,
    bool? loopVideos,
    int? defaultVolume,
    bool? subtitlesEnabled,
    int? subtitleSize,
    String? subtitleColor,
    bool? allowMobileData,
    int? bufferSize,
    int? networkTimeout,
    bool? useProxy,
    String? proxyUrl,
    bool? parentalControlsEnabled,
    bool? autoClearCache,
    String? downloadLocation,
    int? maxCacheSize,
    bool? debugMode,
    bool? sendAnalytics,
    bool? crashReporting,
    String? appVersion,
  }) {
    return SettingsState(
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      themeMode: themeMode ?? this.themeMode,
      autoDarkMode: autoDarkMode ?? this.autoDarkMode,
      darkModeStartTime: darkModeStartTime ?? this.darkModeStartTime,
      darkModeEndTime: darkModeEndTime ?? this.darkModeEndTime,
      languageCode: languageCode ?? this.languageCode,
      videoQuality: videoQuality ?? this.videoQuality,
      autoPlay: autoPlay ?? this.autoPlay,
      loopVideos: loopVideos ?? this.loopVideos,
      defaultVolume: defaultVolume ?? this.defaultVolume,
      subtitlesEnabled: subtitlesEnabled ?? this.subtitlesEnabled,
      subtitleSize: subtitleSize ?? this.subtitleSize,
      subtitleColor: subtitleColor ?? this.subtitleColor,
      allowMobileData: allowMobileData ?? this.allowMobileData,
      bufferSize: bufferSize ?? this.bufferSize,
      networkTimeout: networkTimeout ?? this.networkTimeout,
      useProxy: useProxy ?? this.useProxy,
      proxyUrl: proxyUrl ?? this.proxyUrl,
      parentalControlsEnabled: parentalControlsEnabled ?? this.parentalControlsEnabled,
      autoClearCache: autoClearCache ?? this.autoClearCache,
      downloadLocation: downloadLocation ?? this.downloadLocation,
      maxCacheSize: maxCacheSize ?? this.maxCacheSize,
      debugMode: debugMode ?? this.debugMode,
      sendAnalytics: sendAnalytics ?? this.sendAnalytics,
      crashReporting: crashReporting ?? this.crashReporting,
      appVersion: appVersion ?? this.appVersion,
    );
  }

  @override
  List<Object?> get props => [
        isLoading,
        error,
        themeMode,
        autoDarkMode,
        darkModeStartTime,
        darkModeEndTime,
        languageCode,
        videoQuality,
        autoPlay,
        loopVideos,
        defaultVolume,
        subtitlesEnabled,
        subtitleSize,
        subtitleColor,
        allowMobileData,
        bufferSize,
        networkTimeout,
        useProxy,
        proxyUrl,
        parentalControlsEnabled,
        autoClearCache,
        downloadLocation,
        maxCacheSize,
        debugMode,
        sendAnalytics,
        crashReporting,
        appVersion,
      ];
}