import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../logging/logger.dart';
import '../performance/performance_manager.dart';

/// Comprehensive download and offline playback manager
class DownloadManager {
  static final DownloadManager _instance = DownloadManager._internal();
  factory DownloadManager() => _instance;
  DownloadManager._internal();

  final Logger _logger = Logger();
  final PerformanceManager _performanceManager = PerformanceManager();
  final StreamController<DownloadEvent> _downloadStreamController = StreamController<DownloadEvent>.broadcast();
  final Map<String, DownloadTask> _activeDownloads = {};
  final Map<String, DownloadedContent> _downloadedContent = {};
  final Map<String, StreamSubscription> _downloadSubscriptions = {};

  bool _isInitialized = false;
  int _maxConcurrentDownloads = 3;
  int _maxStorageGB = 5; // Max 5GB for downloads
  String _downloadQuality = 'medium'; // low, medium, high
  bool _wifiOnlyDownloads = true;
  bool _autoCleanupEnabled = true;
  int _autoCleanupDays = 30;

  Stream<DownloadEvent> get downloadStream => _downloadStreamController.stream;
  List<DownloadedContent> get downloadedContent => List.unmodifiable(_downloadedContent.values);
  List<DownloadTask> get activeDownloads => List.unmodifiable(_activeDownloads.values);

  /// Initialize the download manager
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      await _loadDownloadSettings();
      await _loadDownloadedContent();
      await _initializeDownloadDirectory();
      
      _isInitialized = true;
      _logger.info('DownloadManager initialized successfully');
      
      // Start periodic cleanup
      _startPeriodicCleanup();
    } catch (e, stackTrace) {
      _logger.error('Failed to initialize DownloadManager', error: e, stackTrace: stackTrace);
    }
  }

  /// Load download settings from SharedPreferences
  Future<void> _loadDownloadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _maxConcurrentDownloads = prefs.getInt('max_concurrent_downloads') ?? _maxConcurrentDownloads;
      _maxStorageGB = prefs.getInt('max_storage_gb') ?? _maxStorageGB;
      _downloadQuality = prefs.getString('download_quality') ?? _downloadQuality;
      _wifiOnlyDownloads = prefs.getBool('wifi_only_downloads') ?? _wifiOnlyDownloads;
      _autoCleanupEnabled = prefs.getBool('auto_cleanup_enabled') ?? _autoCleanupEnabled;
      _autoCleanupDays = prefs.getInt('auto_cleanup_days') ?? _autoCleanupDays;
    } catch (e, stackTrace) {
      _logger.error('Failed to load download settings', error: e, stackTrace: stackTrace);
    }
  }

  /// Load downloaded content from SharedPreferences
  Future<void> _loadDownloadedContent() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final downloadedContentJson = prefs.getString('downloaded_content');
      
      if (downloadedContentJson != null) {
        final List<dynamic> contentList = jsonDecode(downloadedContentJson);
        _downloadedContent.clear();
        
        for (final item in contentList) {
          final content = DownloadedContent.fromJson(item);
          
          // Verify file still exists
          if (await _verifyDownloadedFile(content)) {
            _downloadedContent[content.id] = content;
          } else {
            _logger.info('Downloaded file no longer exists: ${content.title}');
          }
        }
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to load downloaded content', error: e, stackTrace: stackTrace);
    }
  }

  /// Initialize download directory
  Future<void> _initializeDownloadDirectory() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final downloadDirectory = Directory('${directory.path}/downloads');
      
      if (!await downloadDirectory.exists()) {
        await downloadDirectory.create(recursive: true);
      }
      
      _logger.info('Download directory initialized: ${downloadDirectory.path}');
    } catch (e, stackTrace) {
      _logger.error('Failed to initialize download directory', error: e, stackTrace: stackTrace);
    }
  }

  /// Save downloaded content to SharedPreferences
  Future<void> _saveDownloadedContent() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final contentJson = jsonEncode(_downloadedContent.values.map((content) => content.toJson()).toList());
      await prefs.setString('downloaded_content', contentJson);
    } catch (e, stackTrace) {
      _logger.error('Failed to save downloaded content', error: e, stackTrace: stackTrace);
    }
  }

  /// Start downloading content
  Future<String?> startDownload({
    required String contentId,
    required String title,
    required String url,
    String? thumbnailUrl,
    Duration? duration,
    DownloadType type = DownloadType.video,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      // Check if already downloaded
      if (_downloadedContent.containsKey(contentId)) {
        _logger.info('Content already downloaded: $title');
        return contentId;
      }

      // Check if already downloading
      if (_activeDownloads.containsKey(contentId)) {
        _logger.info('Content already downloading: $title');
        return contentId;
      }

      // Check concurrent download limit
      if (_activeDownloads.length >= _maxConcurrentDownloads) {
        _logger.warning('Maximum concurrent downloads reached');
        return null;
      }

      // Check network requirements
      if (_wifiOnlyDownloads && !await _isWifiConnected()) {
        _logger.warning('WiFi required for downloads');
        return null;
      }

      // Check storage availability
      if (!await _hasSufficientStorage()) {
        _logger.warning('Insufficient storage for download');
        return null;
      }

      final downloadId = contentId;
      final downloadTask = DownloadTask(
        id: downloadId,
        contentId: contentId,
        title: title,
        url: url,
        thumbnailUrl: thumbnailUrl,
        duration: duration,
        type: type,
        metadata: metadata,
        status: DownloadStatus.queued,
        progress: 0.0,
        createdAt: DateTime.now(),
      );

      _activeDownloads[downloadId] = downloadTask;
      
      _emitDownloadEvent(DownloadEvent.started(downloadTask));
      _logger.info('Download started: $title');
      
      // Start the download process
      _processDownload(downloadTask);
      
      return downloadId;
    } catch (e, stackTrace) {
      _logger.error('Failed to start download', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  /// Process download
  Future<void> _processDownload(DownloadTask task) async {
    try {
      task.status = DownloadStatus.downloading;
      _emitDownloadEvent(DownloadEvent.progress(task));

      final directory = await getApplicationDocumentsDirectory();
      final downloadDirectory = Directory('${directory.path}/downloads');
      final fileName = '${task.id}_${task.title.replaceAll(RegExp(r'[^\w\s-]'), '').replaceAll(RegExp(r'\s+'), '_')}';
      final filePath = '${downloadDirectory.path}/$fileName';

      final client = http.Client();
      final request = http.Request('GET', Uri.parse(task.url));
      
      final response = await client.send();
      
      if (response.statusCode != 200) {
        throw Exception('Download failed with status: ${response.statusCode}');
      }

      final totalBytes = response.contentLength ?? 0;
      final file = File(filePath);
      final sink = file.openWrite();
      
      int downloadedBytes = 0;
      
      final subscription = response.stream.listen(
        (List<int> chunk) {
          sink.add(chunk);
          downloadedBytes += chunk.length;
          
          if (totalBytes > 0) {
            task.progress = downloadedBytes / totalBytes;
            _emitDownloadEvent(DownloadEvent.progress(task));
          }
        },
        onDone: () async {
          await sink.close();
          client.close();
          
          // Download completed successfully
          task.status = DownloadStatus.completed;
          task.progress = 1.0;
          task.completedAt = DateTime.now();
          
          // Create downloaded content entry
          final downloadedContent = DownloadedContent(
            id: task.id,
            contentId: task.contentId,
            title: task.title,
            filePath: filePath,
            thumbnailUrl: task.thumbnailUrl,
            duration: task.duration,
            type: task.type,
            sizeBytes: await file.length(),
            downloadQuality: _downloadQuality,
            metadata: task.metadata,
            downloadedAt: DateTime.now(),
            lastAccessedAt: DateTime.now(),
            accessCount: 0,
          );
          
          _downloadedContent[task.contentId] = downloadedContent;
          _activeDownloads.remove(task.id);
          
          await _saveDownloadedContent();
          
          _emitDownloadEvent(DownloadEvent.completed(downloadedContent));
          _logger.info('Download completed: ${task.title}');
          
          // Record performance metrics
          _performanceManager.collectMetrics();
        },
        onError: (error) async {
          await sink.close();
          client.close();
          
          task.status = DownloadStatus.failed;
          task.error = error.toString();
          _activeDownloads.remove(task.id);
          
          _emitDownloadEvent(DownloadEvent.failed(task));
          _logger.error('Download failed: ${task.title}', error: error);
        },
      );
      
      _downloadSubscriptions[task.id] = subscription;
      
    } catch (e, stackTrace) {
      task.status = DownloadStatus.failed;
      task.error = e.toString();
      _activeDownloads.remove(task.id);
      
      _emitDownloadEvent(DownloadEvent.failed(task));
      _logger.error('Download failed: ${task.title}', error: e, stackTrace: stackTrace);
    }
  }

  /// Pause download
  Future<bool> pauseDownload(String downloadId) async {
    try {
      final task = _activeDownloads[downloadId];
      if (task == null) {
        _logger.warning('Download not found: $downloadId');
        return false;
      }

      if (task.status != DownloadStatus.downloading) {
        _logger.warning('Download not in progress: $downloadId');
        return false;
      }

      // Cancel the subscription
      _downloadSubscriptions[downloadId]?.cancel();
      _downloadSubscriptions.remove(downloadId);
      
      task.status = DownloadStatus.paused;
      _emitDownloadEvent(DownloadEvent.paused(task));
      _logger.info('Download paused: ${task.title}');
      
      return true;
    } catch (e, stackTrace) {
      _logger.error('Failed to pause download', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// Resume download
  Future<bool> resumeDownload(String downloadId) async {
    try {
      final task = _activeDownloads[downloadId];
      if (task == null) {
        _logger.warning('Download not found: $downloadId');
        return false;
      }

      if (task.status != DownloadStatus.paused) {
        _logger.warning('Download not paused: $downloadId');
        return false;
      }

      task.status = DownloadStatus.queued;
      _emitDownloadEvent(DownloadEvent.resumed(task));
      _logger.info('Download resumed: ${task.title}');
      
      // Restart the download process
      _processDownload(task);
      
      return true;
    } catch (e, stackTrace) {
      _logger.error('Failed to resume download', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// Cancel download
  Future<bool> cancelDownload(String downloadId) async {
    try {
      final task = _activeDownloads[downloadId];
      if (task == null) {
        _logger.warning('Download not found: $downloadId');
        return false;
      }

      // Cancel the subscription
      _downloadSubscriptions[downloadId]?.cancel();
      _downloadSubscriptions.remove(downloadId);
      
      task.status = DownloadStatus.cancelled;
      _activeDownloads.remove(downloadId);
      
      _emitDownloadEvent(DownloadEvent.cancelled(task));
      _logger.info('Download cancelled: ${task.title}');
      
      return true;
    } catch (e, stackTrace) {
      _logger.error('Failed to cancel download', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// Delete downloaded content
  Future<bool> deleteDownloadedContent(String contentId) async {
    try {
      final content = _downloadedContent[contentId];
      if (content == null) {
        _logger.warning('Downloaded content not found: $contentId');
        return false;
      }

      // Delete the file
      final file = File(content.filePath);
      if (await file.exists()) {
        await file.delete();
      }
      
      _downloadedContent.remove(contentId);
      await _saveDownloadedContent();
      
      _emitDownloadEvent(DownloadEvent.deleted(content));
      _logger.info('Downloaded content deleted: ${content.title}');
      
      return true;
    } catch (e, stackTrace) {
      _logger.error('Failed to delete downloaded content', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  /// Get downloaded content
  DownloadedContent? getDownloadedContent(String contentId) {
    final content = _downloadedContent[contentId];
    if (content != null) {
      // Update access tracking
      content.lastAccessedAt = DateTime.now();
      content.accessCount++;
      _saveDownloadedContent();
    }
    return content;
  }

  /// Check if content is downloaded
  bool isContentDownloaded(String contentId) {
    return _downloadedContent.containsKey(contentId);
  }

  /// Get download progress
  double? getDownloadProgress(String contentId) {
    final task = _activeDownloads[contentId];
    return task?.progress;
  }

  /// Get total storage used
  Future<int> getTotalStorageUsed() async {
    int totalBytes = 0;
    for (final content in _downloadedContent.values) {
      totalBytes += content.sizeBytes;
    }
    return totalBytes;
  }

  /// Check WiFi connection
  Future<bool> _isWifiConnected() async {
    try {
      // This is a simplified check - in a real app, you'd use a proper network info plugin
      return true; // Assume connected for now
    } catch (e) {
      return false;
    }
  }

  /// Check storage availability
  Future<bool> _hasSufficientStorage() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final stat = await FileStat.stat(directory.path);
      final availableSpace = stat.size;
      final maxStorageBytes = _maxStorageGB * 1024 * 1024 * 1024;
      final currentUsage = await getTotalStorageUsed();
      
      return (availableSpace - currentUsage) > (100 * 1024 * 1024); // At least 100MB free
    } catch (e) {
      return false;
    }
  }

  /// Verify downloaded file
  Future<bool> _verifyDownloadedFile(DownloadedContent content) async {
    try {
      final file = File(content.filePath);
      return await file.exists() && await file.length() > 0;
    } catch (e) {
      return false;
    }
  }

  /// Start periodic cleanup
  void _startPeriodicCleanup() {
    Timer.periodic(const Duration(hours: 24), (timer) async {
      if (_autoCleanupEnabled) {
        await _performAutoCleanup();
      }
    });
  }

  /// Perform auto cleanup
  Future<void> _performAutoCleanup() async {
    try {
      final cutoffDate = DateTime.now().subtract(Duration(days: _autoCleanupDays));
      final contentToRemove = _downloadedContent.values.where((content) {
        return content.lastAccessedAt.isBefore(cutoffDate);
      }).toList();
      
      for (final content in contentToRemove) {
        await deleteDownloadedContent(content.contentId);
      }
      
      _logger.info('Auto cleanup completed: removed ${contentToRemove.length} items');
    } catch (e, stackTrace) {
      _logger.error('Auto cleanup failed', error: e, stackTrace: stackTrace);
    }
  }

  /// Emit download event
  void _emitDownloadEvent(DownloadEvent event) {
    if (!_downloadStreamController.isClosed) {
      _downloadStreamController.add(event);
    }
  }

  /// Dispose the download manager
  Future<void> dispose() async {
    // Cancel all active downloads
    for (final subscription in _downloadSubscriptions.values) {
      subscription.cancel();
    }
    _downloadSubscriptions.clear();
    
    if (!_downloadStreamController.isClosed) {
      await _downloadStreamController.close();
    }
    
    await _saveDownloadedContent();
  }
}

/// Download task model
class DownloadTask {
  final String id;
  final String contentId;
  final String title;
  final String url;
  final String? thumbnailUrl;
  final Duration? duration;
  final DownloadType type;
  final Map<String, dynamic>? metadata;
  DownloadStatus status;
  double progress;
  String? error;
  final DateTime createdAt;
  DateTime? completedAt;

  DownloadTask({
    required this.id,
    required this.contentId,
    required this.title,
    required this.url,
    this.thumbnailUrl,
    this.duration,
    required this.type,
    this.metadata,
    required this.status,
    required this.progress,
    this.error,
    required this.createdAt,
    this.completedAt,
  });
}

/// Downloaded content model
class DownloadedContent {
  final String id;
  final String contentId;
  final String title;
  final String filePath;
  final String? thumbnailUrl;
  final Duration? duration;
  final DownloadType type;
  final int sizeBytes;
  final String downloadQuality;
  final Map<String, dynamic>? metadata;
  final DateTime downloadedAt;
  DateTime lastAccessedAt;
  int accessCount;

  DownloadedContent({
    required this.id,
    required this.contentId,
    required this.title,
    required this.filePath,
    this.thumbnailUrl,
    this.duration,
    required this.type,
    required this.sizeBytes,
    required this.downloadQuality,
    this.metadata,
    required this.downloadedAt,
    required this.lastAccessedAt,
    required this.accessCount,
  });

  factory DownloadedContent.fromJson(Map<String, dynamic> json) {
    return DownloadedContent(
      id: json['id'] ?? '',
      contentId: json['contentId'] ?? '',
      title: json['title'] ?? '',
      filePath: json['filePath'] ?? '',
      thumbnailUrl: json['thumbnailUrl'],
      duration: json['duration'] != null ? Duration(milliseconds: json['duration']) : null,
      type: DownloadType.values.firstWhere(
        (type) => type.name == json['type'],
        orElse: () => DownloadType.video,
      ),
      sizeBytes: json['sizeBytes'] ?? 0,
      downloadQuality: json['downloadQuality'] ?? 'medium',
      metadata: json['metadata'] as Map<String, dynamic>?,
      downloadedAt: DateTime.parse(json['downloadedAt'] ?? DateTime.now().toIso8601String()),
      lastAccessedAt: DateTime.parse(json['lastAccessedAt'] ?? DateTime.now().toIso8601String()),
      accessCount: json['accessCount'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'contentId': contentId,
      'title': title,
      'filePath': filePath,
      'thumbnailUrl': thumbnailUrl,
      'duration': duration?.inMilliseconds,
      'type': type.name,
      'sizeBytes': sizeBytes,
      'downloadQuality': downloadQuality,
      'metadata': metadata,
      'downloadedAt': downloadedAt.toIso8601String(),
      'lastAccessedAt': lastAccessedAt.toIso8601String(),
      'accessCount': accessCount,
    };
  }
}

/// Download event
class DownloadEvent {
  final DownloadEventType type;
  final dynamic data;

  DownloadEvent._(this.type, this.data);

  factory DownloadEvent.started(DownloadTask task) => DownloadEvent._(DownloadEventType.started, task);
  factory DownloadEvent.progress(DownloadTask task) => DownloadEvent._(DownloadEventType.progress, task);
  factory DownloadEvent.paused(DownloadTask task) => DownloadEvent._(DownloadEventType.paused, task);
  factory DownloadEvent.resumed(DownloadTask task) => DownloadEvent._(DownloadEventType.resumed, task);
  factory DownloadEvent.completed(DownloadedContent content) => DownloadEvent._(DownloadEventType.completed, content);
  factory DownloadEvent.failed(DownloadTask task) => DownloadEvent._(DownloadEventType.failed, task);
  factory DownloadEvent.cancelled(DownloadTask task) => DownloadEvent._(DownloadEventType.cancelled, task);
  factory DownloadEvent.deleted(DownloadedContent content) => DownloadEvent._(DownloadEventType.deleted, content);
}

/// Download event type
enum DownloadEventType {
  started,
  progress,
  paused,
  resumed,
  completed,
  failed,
  cancelled,
  deleted,
}

/// Download status
enum DownloadStatus {
  queued,
  downloading,
  paused,
  completed,
  failed,
  cancelled,
}

/// Download type
enum DownloadType {
  video,
  audio,
  subtitle,
  thumbnail,
  metadata,
}