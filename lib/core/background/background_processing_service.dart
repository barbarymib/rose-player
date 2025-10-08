import 'dart:async';
import 'dart:isolate';
import 'package:flutter/foundation.dart';
import 'package:workmanager/workmanager.dart';
import 'package:rose_player/core/logging/logger.dart';
import 'package:rose_player/core/cache/cache_manager.dart';
import 'package:rose_player/core/settings/settings_manager.dart';
import 'package:rose_player/core/notifications/notification_service.dart';
import 'package:rose_player/core/download/download_manager.dart';
import 'package:rose_player/core/content/content_manager.dart';
import 'package:rose_player/core/analytics/analytics_manager.dart';

/// Types of background tasks
enum BackgroundTaskType {
  download,
  syncContent,
  updateRecommendations,
  cleanupCache,
  sendAnalytics,
  refreshPlaylist,
  checkUpdates,
}

/// Status of background tasks
enum BackgroundTaskStatus {
  pending,
  running,
  completed,
  failed,
  cancelled,
}

/// Model for background task information
class BackgroundTask {
  final String id;
  final BackgroundTaskType type;
  final BackgroundTaskStatus status;
  final Map<String, dynamic> data;
  final DateTime createdAt;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final String? error;
  final double progress;
  final String? description;

  BackgroundTask({
    required this.id,
    required this.type,
    this.status = BackgroundTaskStatus.pending,
    this.data = const {},
    DateTime? createdAt,
    this.startedAt,
    this.completedAt,
    this.error,
    this.progress = 0.0,
    this.description,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'status': status.name,
    'data': data,
    'createdAt': createdAt.toIso8601String(),
    'startedAt': startedAt?.toIso8601String(),
    'completedAt': completedAt?.toIso8601String(),
    'error': error,
    'progress': progress,
    'description': description,
  };

  factory BackgroundTask.fromJson(Map<String, dynamic> json) => BackgroundTask(
    id: json['id'],
    type: BackgroundTaskType.values.firstWhere((e) => e.name == json['type']),
    status: BackgroundTaskStatus.values.firstWhere((e) => e.name == json['status']),
    data: json['data'] ?? {},
    createdAt: DateTime.parse(json['createdAt']),
    startedAt: json['startedAt'] != null ? DateTime.parse(json['startedAt']) : null,
    completedAt: json['completedAt'] != null ? DateTime.parse(json['completedAt']) : null,
    error: json['error'],
    progress: json['progress']?.toDouble() ?? 0.0,
    description: json['description'],
  );

  BackgroundTask copyWith({
    String? id,
    BackgroundTaskType? type,
    BackgroundTaskStatus? status,
    Map<String, dynamic>? data,
    DateTime? createdAt,
    DateTime? startedAt,
    DateTime? completedAt,
    String? error,
    double? progress,
    String? description,
  }) => BackgroundTask(
    id: id ?? this.id,
    type: type ?? this.type,
    status: status ?? this.status,
    data: data ?? this.data,
    createdAt: createdAt ?? this.createdAt,
    startedAt: startedAt ?? this.startedAt,
    completedAt: completedAt ?? this.completedAt,
    error: error ?? this.error,
    progress: progress ?? this.progress,
    description: description ?? this.description,
  );
}

/// Service for managing background tasks and processing
class BackgroundProcessingService {
  static final BackgroundProcessingService _instance = BackgroundProcessingService._internal();
  factory BackgroundProcessingService() => _instance;
  BackgroundProcessingService._internal();

  static const String _taskPrefix = 'rose_player_task';
  
  final Logger _logger = Logger();
  final CacheManager _cacheManager = CacheManager();
  final SettingsManager _settingsManager = SettingsManager();
  final NotificationService _notificationService = NotificationService();
  final AnalyticsManager _analyticsManager = AnalyticsManager();
  
  final StreamController<BackgroundTask> _taskController = StreamController<BackgroundTask>.broadcast();
  final Map<String, BackgroundTask> _activeTasks = {};
  final List<BackgroundTask> _taskHistory = [];
  
  bool _isInitialized = false;
  bool _backgroundProcessingEnabled = true;
  int _maxConcurrentTasks = 3;
  int _maxTaskHistory = 50;
  Timer? _cleanupTimer;
  
  Stream<BackgroundTask> get taskStream => _taskController.stream;
  List<BackgroundTask> get activeTasks => List.unmodifiable(_activeTasks.values);
  List<BackgroundTask> get taskHistory => List.unmodifiable(_taskHistory);
  bool get isInitialized => _isInitialized;
  bool get backgroundProcessingEnabled => _backgroundProcessingEnabled;

  /// Initialize the background processing service
  Future<void> initialize() async {
    try {
      _logger.info('Initializing background processing service...');
      
      // Load settings
      _backgroundProcessingEnabled = await _settingsManager.getBackgroundProcessingEnabled();
      
      // Initialize WorkManager
      await Workmanager().initialize(_onBackgroundTaskExecution, isInDebugMode: kDebugMode);
      
      // Load task history
      await _loadTaskHistory();
      
      // Start cleanup timer
      _startCleanupTimer();
      
      _isInitialized = true;
      _logger.info('Background processing service initialized successfully');
      
      // Track initialization
      _analyticsManager.trackEvent(
        AnalyticsEventType.systemEvent,
        properties: {
          'event': 'background_processing_initialized',
          'enabled': _backgroundProcessingEnabled,
        },
      );
    } catch (e) {
      _logger.error('Failed to initialize background processing service', error: e);
      rethrow;
    }
  }

  /// Schedule a background task
  Future<String> scheduleTask({
    required BackgroundTaskType type,
    Map<String, dynamic> data = const {},
    Duration? initialDelay,
    bool requiresNetwork = true,
    bool requiresCharging = false,
    String? description,
  }) async {
    if (!_backgroundProcessingEnabled) {
      throw Exception('Background processing is disabled');
    }

    final taskId = '${_taskPrefix}_${type.name}_${DateTime.now().millisecondsSinceEpoch}';
    
    final task = BackgroundTask(
      id: taskId,
      type: type,
      data: data,
      description: description ?? _getDefaultDescription(type),
    );

    try {
      // Schedule with WorkManager
      await Workmanager().registerOneOffTask(
        taskId,
        type.name,
        initialDelay: initialDelay ?? Duration.zero,
        constraints: Constraints(
          networkType: requiresNetwork ? NetworkType.connected : NetworkType.not_required,
          requiresBatteryNotLow: false,
          requiresCharging: requiresCharging,
          requiresDeviceIdle: false,
          requiresStorageNotLow: false,
        ),
        inputData: {
          'taskId': taskId,
          'type': type.name,
          'data': data,
        },
      );

      _activeTasks[taskId] = task;
      _taskController.add(task);

      _logger.info('Scheduled background task: $taskId');
      return taskId;
    } catch (e) {
      _logger.error('Failed to schedule background task', error: e);
      rethrow;
    }
  }

  /// Schedule a periodic background task
  Future<String> schedulePeriodicTask({
    required BackgroundTaskType type,
    required Duration frequency,
    Map<String, dynamic> data = const {},
    bool requiresNetwork = true,
    bool requiresCharging = false,
    String? description,
  }) async {
    if (!_backgroundProcessingEnabled) {
      throw Exception('Background processing is disabled');
    }

    final taskId = '${_taskPrefix}_${type.name}_periodic';
    
    try {
      await Workmanager().registerPeriodicTask(
        taskId,
        type.name,
        frequency: frequency,
        constraints: Constraints(
          networkType: requiresNetwork ? NetworkType.connected : NetworkType.not_required,
          requiresBatteryNotLow: false,
          requiresCharging: requiresCharging,
          requiresDeviceIdle: false,
          requiresStorageNotLow: false,
        ),
        inputData: {
          'taskId': taskId,
          'type': type.name,
          'data': data,
          'periodic': true,
        },
      );

      _logger.info('Scheduled periodic background task: $taskId');
      return taskId;
    } catch (e) {
      _logger.error('Failed to schedule periodic background task', error: e);
      rethrow;
    }
  }

  /// Cancel a background task
  Future<void> cancelTask(String taskId) async {
    try {
      await Workmanager().cancelByUniqueName(taskId);
      
      if (_activeTasks.containsKey(taskId)) {
        final task = _activeTasks[taskId]!.copyWith(status: BackgroundTaskStatus.cancelled);
        _activeTasks.remove(taskId);
        _taskController.add(task);
      }

      _logger.info('Cancelled background task: $taskId');
    } catch (e) {
      _logger.error('Failed to cancel background task', error: e);
      rethrow;
    }
  }

  /// Cancel all background tasks
  Future<void> cancelAllTasks() async {
    try {
      await Workmanager().cancelAll();
      
      for (final task in _activeTasks.values) {
        final cancelledTask = task.copyWith(status: BackgroundTaskStatus.cancelled);
        _taskController.add(cancelledTask);
      }
      
      _activeTasks.clear();
      _logger.info('Cancelled all background tasks');
    } catch (e) {
      _logger.error('Failed to cancel all background tasks', error: e);
      rethrow;
    }
  }

  /// Execute background task (called by WorkManager)
  static void _onBackgroundTaskExecution() {
    Workmanager().executeTask((task, inputData) async {
      final taskId = inputData?['taskId'] as String?;
      final taskType = inputData?['type'] as String?;
      final taskData = inputData?['data'] as Map<String, dynamic>?;
      final isPeriodic = inputData?['periodic'] as bool? ?? false;

      if (taskId == null || taskType == null) {
        return false;
      }

      final instance = BackgroundProcessingService._instance;
      
      try {
        // Update task status
        if (instance._activeTasks.containsKey(taskId)) {
          final currentTask = instance._activeTasks[taskId]!;
          final updatedTask = currentTask.copyWith(
            status: BackgroundTaskStatus.running,
            startedAt: DateTime.now(),
          );
          instance._activeTasks[taskId] = updatedTask;
          instance._taskController.add(updatedTask);
        }

        // Execute the task
        await instance._executeTask(taskType, taskData ?? {});

        // Update task status to completed
        if (instance._activeTasks.containsKey(taskId)) {
          final currentTask = instance._activeTasks[taskId]!;
          final completedTask = currentTask.copyWith(
            status: BackgroundTaskStatus.completed,
            completedAt: DateTime.now(),
            progress: 1.0,
          );
          instance._activeTasks.remove(taskId);
          instance._addToHistory(completedTask);
          instance._taskController.add(completedTask);
        }

        instance._logger.info('Background task completed: $taskId');
        return true;
      } catch (e) {
        // Update task status to failed
        if (instance._activeTasks.containsKey(taskId)) {
          final currentTask = instance._activeTasks[taskId]!;
          final failedTask = currentTask.copyWith(
            status: BackgroundTaskStatus.failed,
            completedAt: DateTime.now(),
            error: e.toString(),
          );
          instance._activeTasks.remove(taskId);
          instance._addToHistory(failedTask);
          instance._taskController.add(failedTask);
        }

        instance._logger.error('Background task failed: $taskId', error: e);
        return false;
      }
    });
  }

  /// Execute the actual task
  Future<void> _executeTask(String taskType, Map<String, dynamic> data) async {
    final type = BackgroundTaskType.values.firstWhere((e) => e.name == taskType);
    
    switch (type) {
      case BackgroundTaskType.download:
        await _executeDownloadTask(data);
        break;
      case BackgroundTaskType.syncContent:
        await _executeSyncContentTask(data);
        break;
      case BackgroundTaskType.updateRecommendations:
        await _executeUpdateRecommendationsTask(data);
        break;
      case BackgroundTaskType.cleanupCache:
        await _executeCleanupCacheTask(data);
        break;
      case BackgroundTaskType.sendAnalytics:
        await _executeSendAnalyticsTask(data);
        break;
      case BackgroundTaskType.refreshPlaylist:
        await _executeRefreshPlaylistTask(data);
        break;
      case BackgroundTaskType.checkUpdates:
        await _executeCheckUpdatesTask(data);
        break;
    }
  }

  /// Execute download task
  Future<void> _executeDownloadTask(Map<String, dynamic> data) async {
    final contentId = data['contentId'] as String?;
    final contentType = data['contentType'] as String?;
    final contentUrl = data['contentUrl'] as String?;
    
    if (contentId == null || contentType == null || contentUrl == null) {
      throw Exception('Missing required download parameters');
    }

    // Use DownloadManager to handle the download
    final downloadManager = DownloadManager();
    await downloadManager.downloadContent(
      contentId: contentId,
      contentType: contentType,
      contentUrl: contentUrl,
    );
  }

  /// Execute sync content task
  Future<void> _executeSyncContentTask(Map<String, dynamic> data) async {
    final contentManager = ContentManager();
    await contentManager.syncContent();
  }

  /// Execute update recommendations task
  Future<void> _executeUpdateRecommendationsTask(Map<String, dynamic> data) async {
    // This would integrate with the recommendation engine
    _logger.info('Updating recommendations in background');
  }

  /// Execute cleanup cache task
  Future<void> _executeCleanupCacheTask(Map<String, dynamic> data) async {
    final cacheManager = CacheManager();
    await cacheManager.cleanup();
  }

  /// Execute send analytics task
  Future<void> _executeSendAnalyticsTask(Map<String, dynamic> data) async {
    // Send any pending analytics events
    _logger.info('Sending analytics in background');
  }

  /// Execute refresh playlist task
  Future<void> _executeRefreshPlaylistTask(Map<String, dynamic> data) async {
    final playlistUrl = data['playlistUrl'] as String?;
    if (playlistUrl != null) {
      // Refresh playlist
      _logger.info('Refreshing playlist in background');
    }
  }

  /// Execute check updates task
  Future<void> _executeCheckUpdatesTask(Map<String, dynamic> data) async {
    // Check for app updates
    _logger.info('Checking for updates in background');
  }

  /// Get default description for task type
  String _getDefaultDescription(BackgroundTaskType type) {
    switch (type) {
      case BackgroundTaskType.download:
        return 'Downloading content';
      case BackgroundTaskType.syncContent:
        return 'Syncing content';
      case BackgroundTaskType.updateRecommendations:
        return 'Updating recommendations';
      case BackgroundTaskType.cleanupCache:
        return 'Cleaning up cache';
      case BackgroundTaskType.sendAnalytics:
        return 'Sending analytics';
      case BackgroundTaskType.refreshPlaylist:
        return 'Refreshing playlist';
      case BackgroundTaskType.checkUpdates:
        return 'Checking for updates';
    }
  }

  /// Add task to history
  void _addToHistory(BackgroundTask task) {
    _taskHistory.insert(0, task);
    
    // Limit history size
    if (_taskHistory.length > _maxTaskHistory) {
      _taskHistory.removeRange(_maxTaskHistory, _taskHistory.length);
    }
    
    // Save to cache
    _saveTaskHistory();
  }

  /// Load task history
  Future<void> _loadTaskHistory() async {
    try {
      final cachedData = await _cacheManager.get('task_history');
      if (cachedData != null) {
        final List<dynamic> historyList = jsonDecode(cachedData);
        _taskHistory.clear();
        _taskHistory.addAll(
          historyList.map((item) => BackgroundTask.fromJson(item)).toList(),
        );
      }
    } catch (e) {
      _logger.error('Failed to load task history', error: e);
    }
  }

  /// Save task history
  Future<void> _saveTaskHistory() async {
    try {
      final historyJson = jsonEncode(_taskHistory.map((t) => t.toJson()).toList());
      await _cacheManager.set('task_history', historyJson);
    } catch (e) {
      _logger.error('Failed to save task history', error: e);
    }
  }

  /// Start cleanup timer
  void _startCleanupTimer() {
    _cleanupTimer = Timer.periodic(const Duration(hours: 1), (_) {
      _cleanupOldTasks();
    });
  }

  /// Cleanup old tasks
  void _cleanupOldTasks() {
    final cutoffDate = DateTime.now().subtract(const Duration(days: 7));
    _taskHistory.removeWhere((task) => task.createdAt.isBefore(cutoffDate));
    _saveTaskHistory();
  }

  /// Enable/disable background processing
  Future<void> setBackgroundProcessingEnabled(bool enabled) async {
    _backgroundProcessingEnabled = enabled;
    await _settingsManager.setBackgroundProcessingEnabled(enabled);
    
    if (!enabled) {
      await cancelAllTasks();
    }
    
    _analyticsManager.trackEvent(
      AnalyticsEventType.settingsChanged,
      properties: {
        'setting': 'background_processing_enabled',
        'value': enabled,
      },
    );
  }

  /// Get task by ID
  BackgroundTask? getTask(String taskId) {
    return _activeTasks[taskId] ?? _taskHistory.firstWhere((t) => t.id == taskId);
  }

  /// Clear task history
  Future<void> clearTaskHistory() async {
    _taskHistory.clear();
    await _saveTaskHistory();
  }

  /// Dispose resources
  void dispose() {
    _cleanupTimer?.cancel();
    _taskController.close();
  }
}