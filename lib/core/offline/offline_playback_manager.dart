import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../logging/logger.dart';
import '../performance/performance_manager.dart';
import '../download/download_manager.dart';
import '../cache/cache_manager.dart';

/// Comprehensive offline playback manager
class OfflinePlaybackManager {
  static final OfflinePlaybackManager _instance = OfflinePlaybackManager._internal();
  factory OfflinePlaybackManager() => _instance;
  OfflinePlaybackManager._internal();

  final Logger _logger = Logger();
  final PerformanceManager _performanceManager = PerformanceManager();
  final DownloadManager _downloadManager = DownloadManager();
  final CacheManager _cacheManager = CacheManager();
  final StreamController<OfflinePlaybackEvent> _eventController = StreamController<OfflinePlaybackEvent>.broadcast();

  bool _isInitialized = false;
  bool _isOfflineMode = false;
  final Map<String, OfflineMediaItem> _offlineMediaItems = {};
  final Map<String, StreamSubscription> _downloadSubscriptions = {};

  Stream<OfflinePlaybackEvent> get eventStream => _eventController.stream;
  bool get isOfflineMode => _isOfflineMode;
  List<OfflineMediaItem> get offlineMediaItems => List.unmodifiable(_offlineMediaItems.values);

  /// Initialize the offline playback manager
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      await _downloadManager.initialize();
      await _cacheManager.initialize();
      await _loadOfflineMediaItems();
      await _syncWithDownloadManager();
      
      _setupDownloadListeners();
      _isInitialized = true;
      
      _logger.info('OfflinePlaybackManager initialized successfully');
    } catch (e, stackTrace) {
      _logger.error('Failed to initialize OfflinePlaybackManager', error: e, stackTrace: stackTrace);
    }
  }

  /// Load offline media items from storage
  Future<void> _loadOfflineMediaItems() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final itemsJson = prefs.getString('offline_media_items');
      
      if (itemsJson != null) {
        final List<dynamic> itemsList = jsonDecode(itemsJson);
        _offlineMediaItems.clear();
        
        for (final item in itemsList) {
          final mediaItem = OfflineMediaItem.fromJson(item);
          
          // Verify file exists
          if (await _verifyMediaFile(mediaItem)) {
            _offlineMediaItems[mediaItem.contentId] = mediaItem;
          } else {
            _logger.info('Offline media file no longer exists: ${mediaItem.title}');
          }
        }
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to load offline media items', error: e, stackTrace: stackTrace);
    }
  }

  /// Sync with download manager
  Future<void> _syncWithDownloadManager() async {
    try {
      final downloadedContent = _downloadManager.downloadedContent;
      
      for (final content in downloadedContent) {
        if (!_offlineMediaItems.containsKey(content.contentId)) {
          final mediaItem = OfflineMediaItem.fromDownloadedContent(content);
          _offlineMediaItems[content.contentId] = mediaItem;
        }
      }
      
      await _saveOfflineMediaItems();
    } catch (e, stackTrace) {
      _logger.error('Failed to sync with download manager', error: e, stackTrace: stackTrace);
    }
  }

  /// Setup download listeners
  void _setupDownloadListeners() {
    _downloadManager.downloadStream.listen(
      (event) {
        _handleDownloadEvent(event);
      },
      onError: (error) {
        _logger.error('Download stream error', error: error);
      },
    );
  }

  /// Handle download events
  void _handleDownloadEvent(DownloadEvent event) {
    try {
      switch (event.type) {
        case DownloadEventType.completed:
          final downloadedContent = event.data as DownloadedContent;
          final mediaItem = OfflineMediaItem.fromDownloadedContent(downloadedContent);
          _offlineMediaItems[mediaItem.contentId] = mediaItem;
          _saveOfflineMediaItems();
          
          _emitEvent(OfflinePlaybackEvent.contentAdded(mediaItem));
          break;
          
        case DownloadEventType.deleted:
          final deletedContent = event.data as DownloadedContent;
          _offlineMediaItems.remove(deletedContent.contentId);
          _saveOfflineMediaItems();
          
          _emitEvent(OfflinePlaybackEvent.contentRemoved(deletedContent.contentId));
          break;
          
        default:
          break;
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to handle download event', error: e, stackTrace: stackTrace);
    }
  }

  /// Enable offline mode
  Future<void> enableOfflineMode() async {
    try {
      _isOfflineMode = true;
      _emitEvent(OfflinePlaybackEvent.offlineModeEnabled());
      _logger.info('Offline mode enabled');
    } catch (e, stackTrace) {
      _logger.error('Failed to enable offline mode', error: e, stackTrace: stackTrace);
    }
  }

  /// Disable offline mode
  Future<void> disableOfflineMode() async {
    try {
      _isOfflineMode = false;
      _emitEvent(OfflinePlaybackEvent.offlineModeDisabled());
      _logger.info('Offline mode disabled');
    } catch (e, stackTrace) {
      _logger.error('Failed to disable offline mode', error: e, stackTrace: stackTrace);
    }
  }

  /// Get offline media item
  OfflineMediaItem? getOfflineMediaItem(String contentId) {
    final mediaItem = _offlineMediaItems[contentId];
    if (mediaItem != null) {
      mediaItem.lastAccessedAt = DateTime.now();
      mediaItem.accessCount++;
      _saveOfflineMediaItems();
    }
    return mediaItem;
  }

  /// Check if content is available offline
  bool isContentAvailableOffline(String contentId) {
    return _offlineMediaItems.containsKey(contentId);
  }

  /// Get offline media stream
  Future<Uint8List?> getOfflineMediaStream(String contentId) async {
    try {
      final mediaItem = _offlineMediaItems[contentId];
      if (mediaItem == null) {
        return null;
      }

      // Update access tracking
      mediaItem.lastAccessedAt = DateTime.now();
      mediaItem.accessCount++;
      await _saveOfflineMediaItems();

      // Check cache first
      final cachedData = await _cacheManager.getImage(mediaItem.filePath);
      if (cachedData != null) {
        return cachedData;
      }

      // Load from file
      final file = File(mediaItem.filePath);
      if (await file.exists()) {
        final data = await file.readAsBytes();
        
        // Cache for future use
        await _cacheManager.cacheImage(mediaItem.filePath, data);
        
        return data;
      }
      
      return null;
    } catch (e, stackTrace) {
      _logger.error('Failed to get offline media stream', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  /// Get offline media file path
  Future<String?> getOfflineMediaFilePath(String contentId) async {
    try {
      final mediaItem = _offlineMediaItems[contentId];
      if (mediaItem == null) {
        return null;
      }

      // Update access tracking
      mediaItem.lastAccessedAt = DateTime.now();
      mediaItem.accessCount++;
      await _saveOfflineMediaItems();

      final file = File(mediaItem.filePath);
      if (await file.exists()) {
        return mediaItem.filePath;
      }
      
      return null;
    } catch (e, stackTrace) {
      _logger.error('Failed to get offline media file path', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  /// Get offline media metadata
  OfflineMediaMetadata? getOfflineMediaMetadata(String contentId) {
    final mediaItem = _offlineMediaItems[contentId];
    if (mediaItem != null) {
      return OfflineMediaMetadata(
        contentId: mediaItem.contentId,
        title: mediaItem.title,
        duration: mediaItem.duration,
        fileSize: mediaItem.fileSize,
        downloadQuality: mediaItem.downloadQuality,
        downloadedAt: mediaItem.downloadedAt,
        lastAccessedAt: mediaItem.lastAccessedAt,
        accessCount: mediaItem.accessCount,
        metadata: mediaItem.metadata,
      );
    }
    return null;
  }

  /// Get offline media items by type
  List<OfflineMediaItem> getOfflineMediaItemsByType(DownloadType type) {
    return _offlineMediaItems.values
        .where((item) => item.type == type)
        .toList();
  }

  /// Get offline media items by category
  List<OfflineMediaItem> getOfflineMediaItemsByCategory(String category) {
    return _offlineMediaItems.values
        .where((item) => item.category == category)
        .toList();
  }

  /// Search offline media items
  List<OfflineMediaItem> searchOfflineMediaItems(String query) {
    final lowerQuery = query.toLowerCase();
    return _offlineMediaItems.values
        .where((item) =>
            item.title.toLowerCase().contains(lowerQuery) ||
            (item.description?.toLowerCase().contains(lowerQuery) ?? false) ||
            (item.tags?.any((tag) => tag.toLowerCase().contains(lowerQuery)) ?? false))
        .toList();
  }

  /// Get offline playback statistics
  OfflinePlaybackStatistics getOfflinePlaybackStatistics() {
    final totalItems = _offlineMediaItems.length;
    final totalSize = _offlineMediaItems.values
        .fold<int>(0, (sum, item) => sum + item.fileSize);
    final totalDuration = _offlineMediaItems.values
        .fold<Duration>(Duration.zero, (sum, item) => sum + (item.duration ?? Duration.zero));
    final mostAccessed = _offlineMediaItems.values
        .fold<OfflineMediaItem?>(null, (most, item) {
          if (most == null || item.accessCount > most.accessCount) {
            return item;
          }
          return most;
        });
    
    return OfflinePlaybackStatistics(
      totalItems: totalItems,
      totalSizeBytes: totalSize,
      totalDuration: totalDuration,
      mostAccessedItem: mostAccessed,
      offlineMediaItems: List.unmodifiable(_offlineMediaItems.values),
    );
  }

  /// Verify media file
  Future<bool> _verifyMediaFile(OfflineMediaItem mediaItem) async {
    try {
      final file = File(mediaItem.filePath);
      return await file.exists() && await file.length() > 0;
    } catch (e) {
      return false;
    }
  }

  /// Save offline media items
  Future<void> _saveOfflineMediaItems() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final itemsJson = jsonEncode(_offlineMediaItems.values.map((item) => item.toJson()).toList());
      await prefs.setString('offline_media_items', itemsJson);
    } catch (e, stackTrace) {
      _logger.error('Failed to save offline media items', error: e, stackTrace: stackTrace);
    }
  }

  /// Emit event
  void _emitEvent(OfflinePlaybackEvent event) {
    if (!_eventController.isClosed) {
      _eventController.add(event);
    }
  }

  /// Dispose the offline playback manager
  Future<void> dispose() async {
    for (final subscription in _downloadSubscriptions.values) {
      subscription.cancel();
    }
    _downloadSubscriptions.clear();
    
    if (!_eventController.isClosed) {
      await _eventController.close();
    }
    
    await _saveOfflineMediaItems();
  }
}

/// Offline media item model
class OfflineMediaItem {
  final String contentId;
  final String title;
  final String filePath;
  final String? thumbnailUrl;
  final Duration? duration;
  final DownloadType type;
  final int fileSize;
  final String downloadQuality;
  final String? description;
  final String? category;
  final List<String>? tags;
  final Map<String, dynamic>? metadata;
  final DateTime downloadedAt;
  DateTime lastAccessedAt;
  int accessCount;

  OfflineMediaItem({
    required this.contentId,
    required this.title,
    required this.filePath,
    this.thumbnailUrl,
    this.duration,
    required this.type,
    required this.fileSize,
    required this.downloadQuality,
    this.description,
    this.category,
    this.tags,
    this.metadata,
    required this.downloadedAt,
    required this.lastAccessedAt,
    required this.accessCount,
  });

  factory OfflineMediaItem.fromDownloadedContent(DownloadedContent content) {
    return OfflineMediaItem(
      contentId: content.contentId,
      title: content.title,
      filePath: content.filePath,
      thumbnailUrl: content.thumbnailUrl,
      duration: content.duration,
      type: content.type,
      fileSize: content.sizeBytes,
      downloadQuality: content.downloadQuality,
      description: content.metadata?['description'] as String?,
      category: content.metadata?['category'] as String?,
      tags: content.metadata?['tags'] != null
          ? List<String>.from(content.metadata!['tags'])
          : null,
      metadata: content.metadata,
      downloadedAt: content.downloadedAt,
      lastAccessedAt: content.lastAccessedAt,
      accessCount: content.accessCount,
    );
  }

  factory OfflineMediaItem.fromJson(Map<String, dynamic> json) {
    return OfflineMediaItem(
      contentId: json['contentId'] ?? '',
      title: json['title'] ?? '',
      filePath: json['filePath'] ?? '',
      thumbnailUrl: json['thumbnailUrl'],
      duration: json['duration'] != null ? Duration(milliseconds: json['duration']) : null,
      type: DownloadType.values.firstWhere(
        (type) => type.name == json['type'],
        orElse: () => DownloadType.video,
      ),
      fileSize: json['fileSize'] ?? 0,
      downloadQuality: json['downloadQuality'] ?? 'medium',
      description: json['description'],
      category: json['category'],
      tags: json['tags'] != null ? List<String>.from(json['tags']) : null,
      metadata: json['metadata'] as Map<String, dynamic>?,
      downloadedAt: DateTime.parse(json['downloadedAt'] ?? DateTime.now().toIso8601String()),
      lastAccessedAt: DateTime.parse(json['lastAccessedAt'] ?? DateTime.now().toIso8601String()),
      accessCount: json['accessCount'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'contentId': contentId,
      'title': title,
      'filePath': filePath,
      'thumbnailUrl': thumbnailUrl,
      'duration': duration?.inMilliseconds,
      'type': type.name,
      'fileSize': fileSize,
      'downloadQuality': downloadQuality,
      'description': description,
      'category': category,
      'tags': tags,
      'metadata': metadata,
      'downloadedAt': downloadedAt.toIso8601String(),
      'lastAccessedAt': lastAccessedAt.toIso8601String(),
      'accessCount': accessCount,
    };
  }
}

/// Offline media metadata
class OfflineMediaMetadata {
  final String contentId;
  final String title;
  final Duration? duration;
  final int fileSize;
  final String downloadQuality;
  final DateTime downloadedAt;
  final DateTime lastAccessedAt;
  final int accessCount;
  final Map<String, dynamic>? metadata;

  OfflineMediaMetadata({
    required this.contentId,
    required this.title,
    this.duration,
    required this.fileSize,
    required this.downloadQuality,
    required this.downloadedAt,
    required this.lastAccessedAt,
    required this.accessCount,
    this.metadata,
  });
}

/// Offline playback statistics
class OfflinePlaybackStatistics {
  final int totalItems;
  final int totalSizeBytes;
  final Duration totalDuration;
  final OfflineMediaItem? mostAccessedItem;
  final List<OfflineMediaItem> offlineMediaItems;

  OfflinePlaybackStatistics({
    required this.totalItems,
    required this.totalSizeBytes,
    required this.totalDuration,
    this.mostAccessedItem,
    required this.offlineMediaItems,
  });

  String get totalSizeFormatted {
    if (totalSizeBytes < 1024) return '${totalSizeBytes}B';
    if (totalSizeBytes < 1024 * 1024) return '${(totalSizeBytes / 1024).toStringAsFixed(1)}KB';
    if (totalSizeBytes < 1024 * 1024 * 1024) return '${(totalSizeBytes / (1024 * 1024)).toStringAsFixed(1)}MB';
    return '${(totalSizeBytes / (1024 * 1024 * 1024)).toStringAsFixed(1)}GB';
  }

  String get totalDurationFormatted {
    final hours = totalDuration.inHours;
    final minutes = totalDuration.inMinutes % 60;
    final seconds = totalDuration.inSeconds % 60;
    
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    } else if (minutes > 0) {
      return '${minutes}m ${seconds}s';
    } else {
      return '${seconds}s';
    }
  }
}

/// Offline playback event
class OfflinePlaybackEvent {
  final OfflinePlaybackEventType type;
  final dynamic data;

  OfflinePlaybackEvent._(this.type, this.data);

  factory OfflinePlaybackEvent.offlineModeEnabled() => OfflinePlaybackEvent._(OfflinePlaybackEventType.offlineModeEnabled, null);
  factory OfflinePlaybackEvent.offlineModeDisabled() => OfflinePlaybackEvent._(OfflinePlaybackEventType.offlineModeDisabled, null);
  factory OfflinePlaybackEvent.contentAdded(OfflineMediaItem item) => OfflinePlaybackEvent._(OfflinePlaybackEventType.contentAdded, item);
  factory OfflinePlaybackEvent.contentRemoved(String contentId) => OfflinePlaybackEvent._(OfflinePlaybackEventType.contentRemoved, contentId);
  factory OfflinePlaybackEvent.playbackStarted(String contentId) => OfflinePlaybackEvent._(OfflinePlaybackEventType.playbackStarted, contentId);
  factory OfflinePlaybackEvent.playbackCompleted(String contentId) => OfflinePlaybackEvent._(OfflinePlaybackEventType.playbackCompleted, contentId);
  factory OfflinePlaybackEvent.playbackError(String contentId, String error) => OfflinePlaybackEvent._(OfflinePlaybackEventType.playbackError, {'contentId': contentId, 'error': error});
}

/// Offline playback event type
enum OfflinePlaybackEventType {
  offlineModeEnabled,
  offlineModeDisabled,
  contentAdded,
  contentRemoved,
  playbackStarted,
  playbackCompleted,
  playbackError,
}