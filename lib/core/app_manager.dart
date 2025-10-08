import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../logging/logger.dart';
import '../performance/performance_manager.dart';
import '../settings/settings_manager.dart';
import '../cache/cache_manager.dart';
import '../download/download_manager.dart';
import '../offline/offline_playback_manager.dart';
import '../search/search_manager.dart';
import '../playlist/playlist_manager.dart';
import '../parental_controls/parental_controls.dart';

/// Main application manager for Rose Player - integrates all core systems
class AppManager {
  static final AppManager _instance = AppManager._internal();
  factory AppManager() => _instance;
  AppManager._internal();

  final Logger _logger = Logger();
  final PerformanceManager _performanceManager = PerformanceManager();
  final SettingsManager _settingsManager = SettingsManager();
  final CacheManager _cacheManager = CacheManager();
  final DownloadManager _downloadManager = DownloadManager();
  final OfflinePlaybackManager _offlinePlaybackManager = OfflinePlaybackManager();
  final SearchManager _searchManager = SearchManager();
  final PlaylistManager _playlistManager = PlaylistManager();
  final ParentalControls _parentalControls = ParentalControls();
  
  final StreamController<AppEvent> _eventController = StreamController<AppEvent>.broadcast();
  final StreamController<AppState> _stateController = StreamController<AppState>.broadcast();

  bool _isInitialized = false;
  bool _isOnline = true;
  AppState _currentState = AppState.idle;
  DateTime _lastActivity = DateTime.now();
  Timer? _inactivityTimer;
  Timer? _heartbeatTimer;

  Stream<AppEvent> get eventStream => _eventController.stream;
  Stream<AppState> get stateStream => _stateController.stream;
  
  bool get isInitialized => _isInitialized;
  bool get isOnline => _isOnline;
  AppState get currentState => _currentState;

  /// Initialize the application manager
  Future<bool> initialize() async {
    if (_isInitialized) {
      _logger.warning('AppManager already initialized');
      return true;
    }

    try {
      _logger.info('Initializing AppManager...');
      
      // Initialize logging first
      await _logger.initialize(
        debugMode: true,
        verboseLogging: true,
        enableFileLogging: true,
        maxLogFileSize: 10 * 1024 * 1024, // 10MB
        maxLogFiles: 5,
      );
      
      _logger.info('Logger initialized successfully');
      
      // Initialize settings manager
      await _settingsManager.initialize();
      _logger.info('SettingsManager initialized successfully');
      
      // Initialize performance manager
      final performanceSettings = PerformanceSettings(
        enableOptimization: _settingsManager.getSetting('enable_performance_optimization'),
        memoryOptimizationLevel: _settingsManager.getSetting('memory_optimization_level'),
        cpuOptimizationLevel: _settingsManager.getSetting('cpu_optimization_level'),
        enableLazyLoading: _settingsManager.getSetting('enable_lazy_loading'),
        enableCodeSplitting: _settingsManager.getSetting('enable_code_splitting'),
        maxMemoryCacheSize: _settingsManager.getSetting('max_memory_cache_size_mb') * 1024 * 1024,
        maxDiskCacheSize: _settingsManager.getSetting('max_disk_cache_size_mb') * 1024 * 1024,
        cacheExpiryDuration: Duration(hours: _settingsManager.getSetting('cache_expiry_hours')),
      );
      
      await _performanceManager.initialize(performanceSettings);
      _logger.info('PerformanceManager initialized successfully');
      
      // Initialize cache manager
      await _cacheManager.initialize(
        maxMemoryCacheSize: _settingsManager.getSetting('max_memory_cache_size_mb') * 1024 * 1024,
        maxDiskCacheSize: _settingsManager.getSetting('max_disk_cache_size_mb') * 1024 * 1024,
        defaultCacheDuration: Duration(hours: _settingsManager.getSetting('cache_expiry_hours')),
      );
      _logger.info('CacheManager initialized successfully');
      
      // Initialize download manager
      await _downloadManager.initialize();
      _logger.info('DownloadManager initialized successfully');
      
      // Initialize offline playback manager
      await _offlinePlaybackManager.initialize();
      _logger.info('OfflinePlaybackManager initialized successfully');
      
      // Initialize search manager
      await _searchManager.initialize();
      _logger.info('SearchManager initialized successfully');
      
      // Initialize playlist manager
      await _playlistManager.initialize();
      _logger.info('PlaylistManager initialized successfully');
      
      // Initialize parental controls
      await _parentalControls.initialize();
      _logger.info('ParentalControls initialized successfully');
      
      // Setup event listeners
      _setupEventListeners();
      
      // Start monitoring
      _startNetworkMonitoring();
      _startInactivityMonitoring();
      _startHeartbeat();
      
      _isInitialized = true;
      _currentState = AppState.ready;
      _emitState(_currentState);
      _emitEvent(AppEvent.initialized());
      
      _logger.info('AppManager initialized successfully');
      return true;
    } catch (e, stackTrace) {
      _logger.error('Failed to initialize AppManager', error: e, stackTrace: stackTrace);
      _currentState = AppState.error;
      _emitState(_currentState);
      return false;
    }
  }

  /// Setup event listeners for all managers
  void _setupEventListeners() {
    try {
      // Performance manager events
      _performanceManager.metricsStream.listen(
        (metrics) {
          _handlePerformanceMetrics(metrics);
        },
        onError: (error) {
          _logger.error('Performance metrics stream error', error: error);
        },
      );
      
      // Settings manager events
      _settingsManager.eventStream.listen(
        (event) {
          _handleSettingsEvent(event);
        },
        onError: (error) {
          _logger.error('Settings event stream error', error: error);
        },
      );
      
      // Download manager events
      _downloadManager.downloadStream.listen(
        (event) {
          _handleDownloadEvent(event);
        },
        onError: (error) {
          _logger.error('Download event stream error', error: error);
        },
      );
      
      // Offline playback manager events
      _offlinePlaybackManager.eventStream.listen(
        (event) {
          _handleOfflinePlaybackEvent(event);
        },
        onError: (error) {
          _logger.error('Offline playback event stream error', error: error);
        },
      );
      
      // Search manager events
      _searchManager.eventStream.listen(
        (event) {
          _handleSearchEvent(event);
        },
        onError: (error) {
          _logger.error('Search event stream error', error: error);
        },
      );
      
      // Playlist manager events
      _playlistManager.eventStream.listen(
        (event) {
          _handlePlaylistEvent(event);
        },
        onError: (error) {
          _logger.error('Playlist event stream error', error: error);
        },
      );
      
      // Parental controls events
      _parentalControls.eventStream.listen(
        (event) {
          _handleParentalControlsEvent(event);
        },
        onError: (error) {
          _logger.error('Parental controls event stream error', error: error);
        },
      );
      
      _logger.info('Event listeners setup completed');
    } catch (e, stackTrace) {
      _logger.error('Failed to setup event listeners', error: e, stackTrace: stackTrace);
    }
  }

  /// Handle performance metrics
  void _handlePerformanceMetrics(PerformanceMetrics metrics) {
    try {
      // Check for performance issues
      if (metrics.memoryUsage > 0.8) {
        _logger.warning('High memory usage detected: ${(metrics.memoryUsage * 100).toStringAsFixed(1)}%');
        _performanceManager.triggerOptimization(OptimizationLevel.aggressive);
      }
      
      if (metrics.cpuUsage > 0.9) {
        _logger.warning('High CPU usage detected: ${(metrics.cpuUsage * 100).toStringAsFixed(1)}%');
      }
      
      if (metrics.networkLatency > 1000) {
        _logger.warning('High network latency detected: ${metrics.networkLatency}ms');
        _isOnline = false;
        _emitEvent(AppEvent.offline());
      } else {
        _isOnline = true;
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to handle performance metrics', error: e, stackTrace: stackTrace);
    }
  }

  /// Handle settings events
  void _handleSettingsEvent(SettingsEvent event) {
    try {
      _emitEvent(AppEvent.settingsChanged(event));
      _logger.info('Settings event handled: ${event.type}');
    } catch (e, stackTrace) {
      _logger.error('Failed to handle settings event', error: e, stackTrace: stackTrace);
    }
  }

  /// Handle download events
  void _handleDownloadEvent(DownloadEvent event) {
    try {
      _emitEvent(AppEvent.downloadEvent(event));
      _logger.info('Download event handled: ${event.type}');
    } catch (e, stackTrace) {
      _logger.error('Failed to handle download event', error: e, stackTrace: stackTrace);
    }
  }

  /// Handle offline playback events
  void _handleOfflinePlaybackEvent(OfflinePlaybackEvent event) {
    try {
      _emitEvent(AppEvent.offlinePlaybackEvent(event));
      _logger.info('Offline playback event handled: ${event.type}');
    } catch (e, stackTrace) {
      _logger.error('Failed to handle offline playback event', error: e, stackTrace: stackTrace);
    }
  }

  /// Handle search events
  void _handleSearchEvent(SearchEvent event) {
    try {
      _emitEvent(AppEvent.searchEvent(event));
      _logger.info('Search event handled: ${event.type}');
    } catch (e, stackTrace) {
      _logger.error('Failed to handle search event', error: e, stackTrace: stackTrace);
    }
  }

  /// Handle playlist events
  void _handlePlaylistEvent(PlaylistEvent event) {
    try {
      _emitEvent(AppEvent.playlistEvent(event));
      _logger.info('Playlist event handled: ${event.type}');
    } catch (e, stackTrace) {
      _logger.error('Failed to handle playlist event', error: e, stackTrace: stackTrace);
    }
  }

  /// Handle parental controls events
  void _handleParentalControlsEvent(ParentalControlEvent event) {
    try {
      _emitEvent(AppEvent.parentalControlsEvent(event));
      _logger.info('Parental controls event handled: ${event.type}');
    } catch (e, stackTrace) {
      _logger.error('Failed to handle parental controls event', error: e, stackTrace: stackTrace);
    }
  }

  /// Start network monitoring
  void _startNetworkMonitoring() {
    try {
      Timer.periodic(const Duration(seconds: 30), (timer) async {
        if (!_isInitialized) {
          timer.cancel();
          return;
        }
        
        try {
          final response = await http.get(Uri.parse('https://www.google.com')).timeout(const Duration(seconds: 10));
          _isOnline = response.statusCode == 200;
          
          if (_isOnline) {
            _emitEvent(AppEvent.online());
          } else {
            _emitEvent(AppEvent.offline());
          }
        } catch (e) {
          _isOnline = false;
          _emitEvent(AppEvent.offline());
        }
      });
      
      _logger.info('Network monitoring started');
    } catch (e, stackTrace) {
      _logger.error('Failed to start network monitoring', error: e, stackTrace: stackTrace);
    }
  }

  /// Start inactivity monitoring
  void _startInactivityMonitoring() {
    try {
      _inactivityTimer?.cancel();
      _inactivityTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
        if (!_isInitialized) {
          timer.cancel();
          return;
        }
        
        final inactivityDuration = DateTime.now().difference(_lastActivity);
        
        if (inactivityDuration > const Duration(minutes: 30)) {
          _currentState = AppState.inactive;
          _emitState(_currentState);
          _emitEvent(AppEvent.inactive());
          _logger.info('App marked as inactive due to inactivity');
        }
      });
      
      _logger.info('Inactivity monitoring started');
    } catch (e, stackTrace) {
      _logger.error('Failed to start inactivity monitoring', error: e, stackTrace: stackTrace);
    }
  }

  /// Start heartbeat
  void _startHeartbeat() {
    try {
      _heartbeatTimer?.cancel();
      _heartbeatTimer = Timer.periodic(const Duration(minutes: 5), (timer) {
        if (!_isInitialized) {
          timer.cancel();
          return;
        }
        
        _emitEvent(AppEvent.heartbeat());
        _logger.debug('App heartbeat');
      });
      
      _logger.info('Heartbeat started');
    } catch (e, stackTrace) {
      _logger.error('Failed to start heartbeat', error: e, stackTrace: stackTrace);
    }
  }

  /// Update last activity time
  void updateActivity() {
    _lastActivity = DateTime.now();
    
    if (_currentState == AppState.inactive) {
      _currentState = AppState.active;
      _emitState(_currentState);
      _emitEvent(AppEvent.active());
    }
  }

  /// Get app statistics
  AppStatistics getAppStatistics() {
    try {
      final performanceStats = _performanceManager.getCurrentMetrics();
      final offlineStats = _offlinePlaybackManager.getOfflinePlaybackStatistics();
      final downloadStats = _downloadManager.downloadedContent;
      
      return AppStatistics(
        isOnline: _isOnline,
        currentState: _currentState,
        performanceMetrics: performanceStats,
        offlineStatistics: offlineStats,
        downloadedContentCount: downloadStats.length,
        totalDownloadsSize: downloadStats.fold<int>(0, (sum, content) => sum + content.sizeBytes),
        lastActivity: _lastActivity,
        uptime: DateTime.now().difference(_lastActivity),
      );
    } catch (e, stackTrace) {
      _logger.error('Failed to get app statistics', error: e, stackTrace: stackTrace);
      return AppStatistics.empty();
    }
  }

  /// Get system health status
  SystemHealth getSystemHealth() {
    try {
      final metrics = _performanceManager.getCurrentMetrics();
      final memoryUsage = metrics.memoryUsage;
      final cpuUsage = metrics.cpuUsage;
      final networkLatency = metrics.networkLatency;
      
      HealthStatus memoryHealth;
      if (memoryUsage < 0.6) {
        memoryHealth = HealthStatus.healthy;
      } else if (memoryUsage < 0.8) {
        memoryHealth = HealthStatus.warning;
      } else {
        memoryHealth = HealthStatus.critical;
      }
      
      HealthStatus cpuHealth;
      if (cpuUsage < 0.7) {
        cpuHealth = HealthStatus.healthy;
      } else if (cpuUsage < 0.9) {
        cpuHealth = HealthStatus.warning;
      } else {
        cpuHealth = HealthStatus.critical;
      }
      
      HealthStatus networkHealth;
      if (networkLatency < 500) {
        networkHealth = HealthStatus.healthy;
      } else if (networkLatency < 1000) {
        networkHealth = HealthStatus.warning;
      } else {
        networkHealth = HealthStatus.critical;
      }
      
      return SystemHealth(
        memoryHealth: memoryHealth,
        cpuHealth: cpuHealth,
        networkHealth: networkHealth,
        overallHealth: _calculateOverallHealth(memoryHealth, cpuHealth, networkHealth),
        lastCheckTime: DateTime.now(),
      );
    } catch (e, stackTrace) {
      _logger.error('Failed to get system health', error: e, stackTrace: stackTrace);
      return SystemHealth.unknown();
    }
  }

  /// Calculate overall health
  HealthStatus _calculateOverallHealth(HealthStatus memory, HealthStatus cpu, HealthStatus network) {
    if (memory == HealthStatus.critical || cpu == HealthStatus.critical || network == HealthStatus.critical) {
      return HealthStatus.critical;
    } else if (memory == HealthStatus.warning || cpu == HealthStatus.warning || network == HealthStatus.warning) {
      return HealthStatus.warning;
    } else {
      return HealthStatus.healthy;
    }
  }

  /// Perform emergency cleanup
  Future<void> performEmergencyCleanup() async {
    try {
      _logger.warning('Performing emergency cleanup');
      
      // Clear cache
      await _cacheManager.clearCache();
      
      // Clear download queue
      for (final download in _downloadManager.activeDownloads) {
        await _downloadManager.cancelDownload(download.id);
      }
      
      // Trigger garbage collection
      if (kDebugMode) {
        // In debug mode, we can suggest garbage collection
        _logger.info('Suggesting garbage collection');
      }
      
      _emitEvent(AppEvent.emergencyCleanup());
      _logger.info('Emergency cleanup completed');
    } catch (e, stackTrace) {
      _logger.error('Emergency cleanup failed', error: e, stackTrace: stackTrace);
    }
  }

  /// Emit app event
  void _emitEvent(AppEvent event) {
    if (!_eventController.isClosed) {
      _eventController.add(event);
    }
  }

  /// Emit app state
  void _emitState(AppState state) {
    if (!_stateController.isClosed) {
      _stateController.add(state);
    }
  }

  /// Dispose the app manager
  Future<void> dispose() async {
    try {
      _isInitialized = false;
      
      _inactivityTimer?.cancel();
      _heartbeatTimer?.cancel();
      
      await _performanceManager.dispose();
      await _settingsManager.dispose();
      await _cacheManager.dispose();
      await _downloadManager.dispose();
      await _offlinePlaybackManager.dispose();
      await _searchManager.dispose();
      await _playlistManager.dispose();
      await _parentalControls.dispose();
      
      if (!_eventController.isClosed) {
        await _eventController.close();
      }
      
      if (!_stateController.isClosed) {
        await _stateController.close();
      }
      
      _logger.info('AppManager disposed successfully');
    } catch (e, stackTrace) {
      _logger.error('Failed to dispose AppManager', error: e, stackTrace: stackTrace);
    }
  }
}

/// App event
class AppEvent {
  final AppEventType type;
  final dynamic data;
  final DateTime timestamp;

  AppEvent._(this.type, this.data) : timestamp = DateTime.now();

  factory AppEvent.initialized() => AppEvent._(AppEventType.initialized, null);
  factory AppEvent.online() => AppEvent._(AppEventType.online, null);
  factory AppEvent.offline() => AppEvent._(AppEventType.offline, null);
  factory AppEvent.active() => AppEvent._(AppEventType.active, null);
  factory AppEvent.inactive() => AppEvent._(AppEventType.inactive, null);
  factory AppEvent.heartbeat() => AppEvent._(AppEventType.heartbeat, null);
  factory AppEvent.emergencyCleanup() => AppEvent._(AppEventType.emergencyCleanup, null);
  factory AppEvent.settingsChanged(SettingsEvent event) => AppEvent._(AppEventType.settingsChanged, event);
  factory AppEvent.downloadEvent(DownloadEvent event) => AppEvent._(AppEventType.downloadEvent, event);
  factory AppEvent.offlinePlaybackEvent(OfflinePlaybackEvent event) => AppEvent._(AppEventType.offlinePlaybackEvent, event);
  factory AppEvent.searchEvent(SearchEvent event) => AppEvent._(AppEventType.searchEvent, event);
  factory AppEvent.playlistEvent(PlaylistEvent event) => AppEvent._(AppEventType.playlistEvent, event);
  factory AppEvent.parentalControlsEvent(ParentalControlEvent event) => AppEvent._(AppEventType.parentalControlsEvent, event);
}

/// App event type
enum AppEventType {
  initialized,
  online,
  offline,
  active,
  inactive,
  heartbeat,
  emergencyCleanup,
  settingsChanged,
  downloadEvent,
  offlinePlaybackEvent,
  searchEvent,
  playlistEvent,
  parentalControlsEvent,
}

/// App state
enum AppState {
  idle,
  initializing,
  ready,
  active,
  inactive,
  error,
  maintenance,
}

/// App statistics
class AppStatistics {
  final bool isOnline;
  final AppState currentState;
  final PerformanceMetrics performanceMetrics;
  final OfflinePlaybackStatistics offlineStatistics;
  final int downloadedContentCount;
  final int totalDownloadsSize;
  final DateTime lastActivity;
  final Duration uptime;

  AppStatistics({
    required this.isOnline,
    required this.currentState,
    required this.performanceMetrics,
    required this.offlineStatistics,
    required this.downloadedContentCount,
    required this.totalDownloadsSize,
    required this.lastActivity,
    required this.uptime,
  });

  factory AppStatistics.empty() {
    return AppStatistics(
      isOnline: false,
      currentState: AppState.idle,
      performanceMetrics: PerformanceMetrics.empty(),
      offlineStatistics: OfflinePlaybackStatistics(
        totalItems: 0,
        totalSizeBytes: 0,
        totalDuration: Duration.zero,
        mostAccessedItem: null,
        offlineMediaItems: [],
      ),
      downloadedContentCount: 0,
      totalDownloadsSize: 0,
      lastActivity: DateTime.now(),
      uptime: Duration.zero,
    );
  }
}

/// System health
class SystemHealth {
  final HealthStatus memoryHealth;
  final HealthStatus cpuHealth;
  final HealthStatus networkHealth;
  final HealthStatus overallHealth;
  final DateTime lastCheckTime;

  SystemHealth({
    required this.memoryHealth,
    required this.cpuHealth,
    required this.networkHealth,
    required this.overallHealth,
    required this.lastCheckTime,
  });

  factory SystemHealth.unknown() {
    return SystemHealth(
      memoryHealth: HealthStatus.unknown,
      cpuHealth: HealthStatus.unknown,
      networkHealth: HealthStatus.unknown,
      overallHealth: HealthStatus.unknown,
      lastCheckTime: DateTime.now(),
    );
  }
}

/// Health status
enum HealthStatus {
  healthy,
  warning,
  critical,
  unknown,
}