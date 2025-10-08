import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/app_manager.dart';
import 'core/logging/logger.dart';
import 'core/performance/performance_manager.dart';
import 'core/settings/settings_manager.dart';
import 'core/performance/cache_manager.dart';
import 'core/analytics/analytics_manager.dart';
import 'core/content/content_manager.dart';
import 'core/user/user_manager.dart';
import 'core/playlist/playlist_manager.dart';
import 'core/search/search_manager.dart';
import 'core/parental_controls/parental_controls.dart';
import 'core/download/download_manager.dart';
import 'core/offline_playback/offline_playback_manager.dart';
import 'core/notifications/notification_service.dart';
import 'core/notifications/push_notification_config.dart';
import 'core/notifications/push_notification_server_service.dart';
import 'core/notifications/notification_routing_service.dart';
import 'core/background/background_processing_service.dart';
import 'core/localization/app_localizations.dart';
import 'presentation/theme/app_theme.dart';
import 'presentation/routes/app_router.dart';
import 'presentation/blocs/epg/epg_cubit.dart';
import 'ui/memory_efficient_widgets.dart';
import 'ui/performance_widgets.dart';

/// Rose Player App
class RosePlayerApp extends StatefulWidget {
  const RosePlayerApp({Key? key}) : super(key: key);

  @override
  State<RosePlayerApp> createState() => _RosePlayerAppState();
}

class _RosePlayerAppState extends State<RosePlayerApp> with WidgetsBindingObserver {
  final AppManager _appManager = AppManager();
  final Logger _logger = Logger();
  final PerformanceManager _performanceManager = PerformanceManager();
  final SettingsManager _settingsManager = SettingsManager();
  final AnalyticsManager _analyticsManager = AnalyticsManager();
  final UserManager _userManager = UserManager();
  final ContentManager _contentManager = ContentManager();
  final PlaylistManager _playlistManager = PlaylistManager();
  final SearchManager _searchManager = SearchManager();
  final ParentalControls _parentalControls = ParentalControls();
  final DownloadManager _downloadManager = DownloadManager();
  final OfflinePlaybackManager _offlinePlaybackManager = OfflinePlaybackManager();
  final NotificationService _notificationService = NotificationService();
  final PushNotificationConfig _pushNotificationConfig = PushNotificationConfig();
  final PushNotificationServerService _pushNotificationServerService = PushNotificationServerService();
  final NotificationRoutingService _notificationRoutingService = NotificationRoutingService();
  final BackgroundProcessingService _backgroundService = BackgroundProcessingService();

  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = '';
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeApp();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _disposeApp();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _handleAppLifecycleState(state);
  }

  /// Initialize the app
  Future<void> _initializeApp() async {
    try {
      _logger.info('Initializing Rose Player App...');
      
      // Initialize core managers
      await _initializeCoreManagers();
      
      // Setup event listeners
      await _setupEventListeners();
      
      // Load initial data
      await _loadInitialData();
      
      setState(() {
        _isInitialized = true;
        _isLoading = false;
      });
      
      _logger.info('Rose Player App initialized successfully');
      _analyticsManager.trackAppLaunch();
      
    } catch (e, stackTrace) {
      _logger.error('Failed to initialize app', error: e, stackTrace: stackTrace);
      setState(() {
        _hasError = true;
        _errorMessage = 'Failed to initialize app: ${e.toString()}';
        _isLoading = false;
      });
      _analyticsManager.trackError(
        errorType: 'AppInitializationError',
        errorMessage: e.toString(),
        errorStackTrace: stackTrace.toString(),
      );
    }
  }

  /// Initialize core managers
  Future<void> _initializeCoreManagers() async {
    try {
      // Initialize core managers
      await _logger.initialize();
      await _performanceManager.initialize();
      await _settingsManager.initialize();
      await _appManager.initialize();
      await _analyticsManager.initialize();
      await _userManager.initialize();
      await _playlistManager.initialize();
      await _searchManager.initialize();
      await _parentalControls.initialize();
      await _downloadManager.initialize();
      await _offlinePlaybackManager.initialize();
      await _pushNotificationConfig.initialize();
      await _pushNotificationServerService.initialize();
      await _notificationRoutingService.initialize();
      await _notificationService.initialize();
      await _backgroundService.initialize();
      await _contentManager.initialize();
      
      _logger.info('All core managers initialized successfully');
    } catch (e, stackTrace) {
      _logger.error('Failed to initialize core managers', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Setup event listeners
  Future<void> _setupEventListeners() async {
    try {
      // Listen to app manager events
      _appManager.eventStream.listen((event) {
        _handleAppManagerEvent(event);
      });
      
      // Listen to user manager events
      _userManager.eventStream.listen((event) {
        _handleUserManagerEvent(event);
      });
      
      // Listen to content manager events
      _contentManager.eventStream.listen((event) {
        _handleContentManagerEvent(event);
      });
      
      // Listen to download manager events
      _downloadManager.eventStream.listen((event) {
        _handleDownloadManagerEvent(event);
      });
      
      // Listen to performance events
      _performanceManager.performanceStream.listen((event) {
        _handlePerformanceEvent(event);
      });
      
      // Listen to notification events
      _notificationService.notificationStream.listen((event) {
        _handleNotificationEvent(event);
      });
      
      // Listen to background processing events
      _backgroundService.taskStream.listen((event) {
        _handleBackgroundTaskEvent(event);
      });
      
      _logger.info('Event listeners setup completed');
    } catch (e, stackTrace) {
      _logger.error('Failed to setup event listeners', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Load initial data
  Future<void> _loadInitialData() async {
    try {
      // Load user data
      await _userManager.loadUserData();
      
      // Load content data
      await _contentManager.loadContentData();
      
      // Load playlist data
      await _playlistManager.loadPlaylists();
      
      // Load search history
      await _searchManager.loadSearchHistory();
      
      // Load parental controls
      await _parentalControls.loadSettings();
      
      _logger.info('Initial data loaded successfully');
    } catch (e, stackTrace) {
      _logger.error('Failed to load initial data', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Handle app lifecycle state
  void _handleAppLifecycleState(AppLifecycleState state) {
    try {
      switch (state) {
        case AppLifecycleState.paused:
          _analyticsManager.trackAppBackground();
          _appManager.handleAppBackground();
          break;
        case AppLifecycleState.resumed:
          _analyticsManager.trackAppForeground();
          _appManager.handleAppForeground();
          break;
        case AppLifecycleState.inactive:
          break;
        case AppLifecycleState.detached:
          _analyticsManager.trackAppTermination();
          break;
      }
      
      _logger.info('App lifecycle state changed to: ${state.name}');
    } catch (e, stackTrace) {
      _logger.error('Failed to handle app lifecycle state', error: e, stackTrace: stackTrace);
    }
  }

  /// Handle app manager events
  void _handleAppManagerEvent(dynamic event) {
    try {
      if (event is Map<String, dynamic>) {
        final eventType = event['type'] as String?;
        final data = event['data'] as Map<String, dynamic>?;
        
        switch (eventType) {
          case 'network_status_changed':
            _handleNetworkStatusChanged(data);
            break;
          case 'memory_warning':
            _handleMemoryWarning(data);
            break;
          case 'emergency_cleanup':
            _handleEmergencyCleanup(data);
            break;
        }
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to handle app manager event', error: e, stackTrace: stackTrace);
    }
  }

  /// Handle user manager events
  void _handleUserManagerEvent(dynamic event) {
    try {
      if (event is Map<String, dynamic>) {
        final eventType = event['type'] as String?;
        final data = event['data'] as Map<String, dynamic>?;
        
        switch (eventType) {
          case 'user_logged_in':
            _analyticsManager.trackUserInteraction(
              interactionType: 'user_login',
              interactionTarget: 'app',
            );
            break;
          case 'user_logged_out':
            _analyticsManager.trackUserInteraction(
              interactionType: 'user_logout',
              interactionTarget: 'app',
            );
            break;
        }
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to handle user manager event', error: e, stackTrace: stackTrace);
    }
  }

  /// Handle content manager events
  void _handleContentManagerEvent(dynamic event) {
    try {
      if (event is Map<String, dynamic>) {
        final eventType = event['type'] as String?;
        final data = event['data'] as Map<String, dynamic>?;
        
        switch (eventType) {
          case 'content_playback_started':
            _analyticsManager.trackContentPlayback(
              contentId: data?['contentId'] ?? '',
              contentTitle: data?['contentTitle'] ?? '',
              contentType: data?['contentType'] ?? '',
              duration: Duration(seconds: data?['duration'] ?? 0),
              progress: data?['progress'] ?? 0.0,
              isOffline: data?['isOffline'] ?? false,
              quality: data?['quality'],
              playbackSpeed: data?['playbackSpeed'],
            );
            break;
        }
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to handle content manager event', error: e, stackTrace: stackTrace);
    }
  }

  /// Handle download manager events
  void _handleDownloadManagerEvent(dynamic event) {
    try {
      if (event is Map<String, dynamic>) {
        final eventType = event['type'] as String?;
        final data = event['data'] as Map<String, dynamic>?;
        
        switch (eventType) {
          case 'download_completed':
            _analyticsManager.trackContentDownload(
              contentId: data?['contentId'] ?? '',
              contentTitle: data?['contentTitle'] ?? '',
              contentType: data?['contentType'] ?? '',
              fileSize: data?['fileSize'] ?? 0,
              quality: data?['quality'] ?? '',
              success: true,
            );
            break;
          case 'download_failed':
            _analyticsManager.trackContentDownload(
              contentId: data?['contentId'] ?? '',
              contentTitle: data?['contentTitle'] ?? '',
              contentType: data?['contentType'] ?? '',
              fileSize: data?['fileSize'] ?? 0,
              quality: data?['quality'] ?? '',
              success: false,
              error: data?['error'],
            );
            break;
        }
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to handle download manager event', error: e, stackTrace: stackTrace);
    }
  }

  /// Handle performance events
  void _handlePerformanceEvent(dynamic event) {
    try {
      if (event is Map<String, dynamic>) {
        final eventType = event['type'] as String?;
        final data = event['data'] as Map<String, dynamic>?;
        
        switch (eventType) {
          case 'performance_metric':
            _analyticsManager.trackPerformance(
              metricType: data?['metricType'] ?? '',
              value: data?['value'] ?? 0.0,
              unit: data?['unit'] ?? '',
            );
            break;
        }
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to handle performance event', error: e, stackTrace: stackTrace);
    }
  }

  /// Handle notification events
  void _handleNotificationEvent(dynamic event) {
    try {
      if (event is Map<String, dynamic>) {
        final eventType = event['type'] as String?;
        final data = event['data'] as Map<String, dynamic>?;
        
        switch (eventType) {
          case 'notification_received':
            _analyticsManager.trackUserInteraction(
              interactionType: 'notification_received',
              interactionTarget: data?['notificationType'] ?? 'unknown',
            );
            break;
          case 'notification_tapped':
            _analyticsManager.trackUserInteraction(
              interactionType: 'notification_tapped',
              interactionTarget: data?['notificationType'] ?? 'unknown',
            );
            break;
        }
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to handle notification event', error: e, stackTrace: stackTrace);
    }
  }

  /// Handle background processing events
  void _handleBackgroundTaskEvent(dynamic event) {
    try {
      if (event is Map<String, dynamic>) {
        final eventType = event['type'] as String?;
        final data = event['data'] as Map<String, dynamic>?;
        
        switch (eventType) {
          case 'task_completed':
            _analyticsManager.trackSystemEvent(
              eventType: 'background_task_completed',
              additionalData: {
                'task_type': data?['taskType'] ?? 'unknown',
                'task_id': data?['taskId'] ?? '',
                'duration': data?['duration'] ?? 0,
              },
            );
            break;
          case 'task_failed':
            _analyticsManager.trackSystemEvent(
              eventType: 'background_task_failed',
              additionalData: {
                'task_type': data?['taskType'] ?? 'unknown',
                'task_id': data?['taskId'] ?? '',
                'error': data?['error'] ?? '',
              },
            );
            break;
        }
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to handle background task event', error: e, stackTrace: stackTrace);
    }
  }

  /// Handle network status changed
  void _handleNetworkStatusChanged(Map<String, dynamic>? data) {
    try {
      final isConnected = data?['isConnected'] ?? false;
      final networkType = data?['networkType'] ?? 'unknown';
      
      _logger.info('Network status changed: connected=$isConnected, type=$networkType');
      
      _analyticsManager.trackSystemEvent(
        eventType: 'network_status_changed',
        additionalData: {
          'is_connected': isConnected,
          'network_type': networkType,
        },
      );
    } catch (e, stackTrace) {
      _logger.error('Failed to handle network status change', error: e, stackTrace: stackTrace);
    }
  }

  /// Handle memory warning
  void _handleMemoryWarning(Map<String, dynamic>? data) {
    try {
      final memoryUsage = data?['memoryUsage'] ?? 0;
      
      _logger.warning('Memory warning received: usage=$memoryUsage MB');
      
      // Perform memory cleanup
      _performanceManager.performMemoryCleanup();
      
      _analyticsManager.trackSystemEvent(
        eventType: 'memory_warning',
        additionalData: {
          'memory_usage_mb': memoryUsage,
        },
      );
    } catch (e, stackTrace) {
      _logger.error('Failed to handle memory warning', error: e, stackTrace: stackTrace);
    }
  }

  /// Handle emergency cleanup
  void _handleEmergencyCleanup(Map<String, dynamic>? data) {
    try {
      final reason = data?['reason'] ?? 'unknown';
      
      _logger.warning('Emergency cleanup triggered: reason=$reason');
      
      // Perform emergency cleanup
      _appManager.performEmergencyCleanup();
      
      _analyticsManager.trackSystemEvent(
        eventType: 'emergency_cleanup',
        additionalData: {
          'reason': reason,
        },
      );
    } catch (e, stackTrace) {
      _logger.error('Failed to handle emergency cleanup', error: e, stackTrace: stackTrace);
    }
  }

  /// Dispose the app
  Future<void> _disposeApp() async {
    try {
      _logger.info('Disposing Rose Player App...');
      
      // Dispose managers in reverse order
      await _contentManager.dispose();
      await _backgroundService.dispose();
      await _notificationService.dispose();
      await _notificationRoutingService.dispose();
      await _pushNotificationServerService.dispose();
      await _pushNotificationConfig.dispose();
      await _offlinePlaybackManager.dispose();
      await _downloadManager.dispose();
      await _parentalControls.dispose();
      await _searchManager.dispose();
      await _playlistManager.dispose();
      await _userManager.dispose();
      await _analyticsManager.dispose();
      await _appManager.dispose();
      await _settingsManager.dispose();
      await _performanceManager.dispose();
      await _logger.dispose();
      
      _logger.info('Rose Player App disposed successfully');
    } catch (e, stackTrace) {
      _logger.error('Failed to dispose app', error: e, stackTrace: stackTrace);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return _buildLoadingWidget();
    }
    
    if (_hasError || _errorMessage.isNotEmpty) {
      return _buildErrorWidget();
    }
    
    if (!_isInitialized) {
      return _buildErrorWidget();
    }
    
    return _buildAppWidget();
  }

  /// Build loading widget
  Widget _buildLoadingWidget() {
    return MaterialApp(
      title: 'Rose Player',
      theme: ThemeData.dark(),
      home: Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.pink),
              ),
              const SizedBox(height: 20),
              Text(
                'Loading Rose Player...',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.8),
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Build error widget
  Widget _buildErrorWidget() {
    return MaterialApp(
      title: 'Rose Player',
      theme: ThemeData.dark(),
      home: Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 64,
                color: Colors.red.withOpacity(0.8),
              ),
              const SizedBox(height: 20),
              Text(
                'Rose Player Error',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.9),
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _errorMessage.isNotEmpty ? _errorMessage : 'Failed to initialize application',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.6),
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _hasError = false;
                    _errorMessage = '';
                    _isLoading = true;
                  });
                  _initializeApp();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.pink.withOpacity(0.8),
                  foregroundColor: Colors.white,
                ),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Build app widget
  Widget _buildAppWidget() {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (context) => EpgCubit()),
      ],
      child: MaterialApp.router(
        title: 'Rose Player',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.system,
        routerConfig: AppRouter.router,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('en'),
          Locale('ar'),
        ],
        localeResolutionCallback: (locale, supportedLocales) {
          for (var supportedLocale in supportedLocales) {
            if (supportedLocale.languageCode == locale?.languageCode) {
              return supportedLocale;
            }
          }
          return const Locale('en');
        },
      ),
    );
  }


}

/// Main function
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Set preferred orientations
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  
  // Set system UI overlay style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.black,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  
  runApp(const RosePlayerApp());
}