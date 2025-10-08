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
import '../app_manager.dart';

/// Comprehensive content manager for Rose Player
class ContentManager {
  static final ContentManager _instance = ContentManager._internal();
  factory ContentManager() => _instance;
  ContentManager._internal();

  final Logger _logger = Logger();
  final PerformanceManager _performanceManager = PerformanceManager();
  final SettingsManager _settingsManager = SettingsManager();
  final CacheManager _cacheManager = CacheManager();
  final DownloadManager _downloadManager = DownloadManager();
  final OfflinePlaybackManager _offlinePlaybackManager = OfflinePlaybackManager();
  final SearchManager _searchManager = SearchManager();
  final PlaylistManager _playlistManager = PlaylistManager();
  final ParentalControls _parentalControls = ParentalControls();
  final AppManager _appManager = AppManager();
  
  final StreamController<ContentEvent> _eventController = StreamController<ContentEvent>.broadcast();
  final Map<String, ContentItem> _contentCache = {};
  final Map<String, StreamSubscription> _downloadSubscriptions = {};

  bool _isInitialized = false;
  String _contentApiBaseUrl = 'https://api.roseplayer.com';
  String _contentApiKey = '';
  Duration _contentCacheDuration = const Duration(hours: 24);
  int _maxContentCacheSize = 1000;

  Stream<ContentEvent> get eventStream => _eventController.stream;
  List<ContentItem> get cachedContent => List.unmodifiable(_contentCache.values);

  /// Initialize the content manager
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      await _loadContentSettings();
      await _setupContentProviders();
      await _loadCachedContent();
      
      _setupEventListeners();
      _isInitialized = true;
      
      _logger.info('ContentManager initialized successfully');
      _emitEvent(ContentEvent.initialized());
    } catch (e, stackTrace) {
      _logger.error('Failed to initialize ContentManager', error: e, stackTrace: stackTrace);
    }
  }

  /// Load content settings
  Future<void> _loadContentSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _contentApiBaseUrl = prefs.getString('content_api_base_url') ?? _contentApiBaseUrl;
      _contentApiKey = prefs.getString('content_api_key') ?? _contentApiKey;
      _contentCacheDuration = Duration(hours: prefs.getInt('content_cache_duration_hours') ?? 24);
      _maxContentCacheSize = prefs.getInt('max_content_cache_size') ?? 1000;
      
      _logger.info('Content settings loaded successfully');
    } catch (e, stackTrace) {
      _logger.error('Failed to load content settings', error: e, stackTrace: stackTrace);
    }
  }

  /// Setup content providers
  Future<void> _setupContentProviders() async {
    try {
      // Initialize content providers based on settings
      _logger.info('Content providers setup completed');
    } catch (e, stackTrace) {
      _logger.error('Failed to setup content providers', error: e, stackTrace: stackTrace);
    }
  }

  /// Load cached content
  Future<void> _loadCachedContent() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedContentJson = prefs.getString('cached_content');
      
      if (cachedContentJson != null) {
        final List<dynamic> contentList = jsonDecode(cachedContentJson);
        _contentCache.clear();
        
        for (final item in contentList) {
          final contentItem = ContentItem.fromJson(item);
          
          // Check if content is still valid
          if (contentItem.isValid()) {
            _contentCache[contentItem.id] = contentItem;
          }
        }
      }
      
      _logger.info('Cached content loaded: ${_contentCache.length} items');
    } catch (e, stackTrace) {
      _logger.error('Failed to load cached content', error: e, stackTrace: stackTrace);
    }
  }

  /// Save cached content
  Future<void> _saveCachedContent() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final contentJson = jsonEncode(_contentCache.values.map((item) => item.toJson()).toList());
      await prefs.setString('cached_content', contentJson);
      
      _logger.info('Cached content saved successfully');
    } catch (e, stackTrace) {
      _logger.error('Failed to save cached content', error: e, stackTrace: stackTrace);
    }
  }

  /// Setup event listeners
  void _setupEventListeners() {
    try {
      // Listen to download events
      _downloadManager.downloadStream.listen(
        (event) {
          _handleDownloadEvent(event);
        },
        onError: (error) {
          _logger.error('Download event stream error', error: error);
        },
      );
      
      // Listen to search events
      _searchManager.eventStream.listen(
        (event) {
          _handleSearchEvent(event);
        },
        onError: (error) {
          _logger.error('Search event stream error', error: error);
        },
      );
      
      _logger.info('Event listeners setup completed');
    } catch (e, stackTrace) {
      _logger.error('Failed to setup event listeners', error: e, stackTrace: stackTrace);
    }
  }

  /// Handle download events
  void _handleDownloadEvent(DownloadEvent event) {
    try {
      if (event.type == DownloadEventType.completed) {
        final downloadedContent = event.data as DownloadedContent;
        
        // Update content availability
        final contentItem = _contentCache[downloadedContent.contentId];
        if (contentItem != null) {
          contentItem.isAvailableOffline = true;
          contentItem.offlineFilePath = downloadedContent.filePath;
          contentItem.offlineSize = downloadedContent.sizeBytes;
          contentItem.offlineQuality = downloadedContent.downloadQuality;
          contentItem.downloadedAt = downloadedContent.downloadedAt;
          
          _emitEvent(ContentEvent.contentUpdated(contentItem));
        }
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to handle download event', error: e, stackTrace: stackTrace);
    }
  }

  /// Handle search events
  void _handleSearchEvent(SearchEvent event) {
    try {
      if (event.type == SearchEventType.resultsFound) {
        final results = event.data['results'] as List<SearchResult>;
        
        // Cache search results
        for (final result in results) {
          final contentItem = ContentItem.fromSearchResult(result);
          _cacheContentItem(contentItem);
        }
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to handle search event', error: e, stackTrace: stackTrace);
    }
  }

  /// Get content by ID
  Future<ContentItem?> getContent(String contentId) async {
    try {
      updateActivity(); // Update app activity
      
      // Check cache first
      final cachedItem = _contentCache[contentId];
      if (cachedItem != null && cachedItem.isValid()) {
        _logger.info('Content found in cache: $contentId');
        return cachedItem;
      }
      
      // Check offline availability
      if (_offlinePlaybackManager.isContentAvailableOffline(contentId)) {
        final offlineItem = _offlinePlaybackManager.getOfflineMediaItem(contentId);
        if (offlineItem != null) {
          final contentItem = ContentItem.fromOfflineMediaItem(offlineItem);
          _cacheContentItem(contentItem);
          return contentItem;
        }
      }
      
      // Check if online
      if (!_appManager.isOnline) {
        _logger.warning('Content not available offline and no internet connection');
        return null;
      }
      
      // Fetch from API
      final contentItem = await _fetchContentFromApi(contentId);
      if (contentItem != null) {
        _cacheContentItem(contentItem);
        return contentItem;
      }
      
      return null;
    } catch (e, stackTrace) {
      _logger.error('Failed to get content', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  /// Get multiple content items
  Future<List<ContentItem>> getMultipleContent(List<String> contentIds) async {
    try {
      final contentItems = <ContentItem>[];
      
      for (final contentId in contentIds) {
        final contentItem = await getContent(contentId);
        if (contentItem != null) {
          contentItems.add(contentItem);
        }
      }
      
      return contentItems;
    } catch (e, stackTrace) {
      _logger.error('Failed to get multiple content', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// Search content
  Future<List<ContentItem>> searchContent({
    required String query,
    SearchType? searchType,
    Map<String, dynamic>? filters,
    int? limit,
    int? offset,
  }) async {
    try {
      updateActivity(); // Update app activity
      
      // Use search manager
      final results = await _searchManager.search(
        query: query,
        searchType: searchType ?? SearchType.all,
        filters: filters,
        limit: limit ?? 50,
        offset: offset ?? 0,
      );
      
      final contentItems = <ContentItem>[];
      
      for (final result in results) {
        final contentItem = ContentItem.fromSearchResult(result);
        contentItems.add(contentItem);
        _cacheContentItem(contentItem);
      }
      
      _emitEvent(ContentEvent.searchCompleted(query, contentItems));
      return contentItems;
    } catch (e, stackTrace) {
      _logger.error('Failed to search content', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// Get trending content
  Future<List<ContentItem>> getTrendingContent({
    ContentCategory? category,
    int? limit,
    String? region,
  }) async {
    try {
      if (!_appManager.isOnline) {
        _logger.warning('Cannot fetch trending content - offline');
        return [];
      }
      
      final trendingContent = await _fetchTrendingContentFromApi(
        category: category,
        limit: limit ?? 20,
        region: region,
      );
      
      for (final contentItem in trendingContent) {
        _cacheContentItem(contentItem);
      }
      
      return trendingContent;
    } catch (e, stackTrace) {
      _logger.error('Failed to get trending content', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// Get recommended content
  Future<List<ContentItem>> getRecommendedContent({
    String? userId,
    ContentCategory? category,
    int? limit,
  }) async {
    try {
      if (!_appManager.isOnline) {
        _logger.warning('Cannot fetch recommended content - offline');
        return _getOfflineRecommendations(category: category, limit: limit ?? 10);
      }
      
      final recommendedContent = await _fetchRecommendedContentFromApi(
        userId: userId,
        category: category,
        limit: limit ?? 10,
      );
      
      for (final contentItem in recommendedContent) {
        _cacheContentItem(contentItem);
      }
      
      return recommendedContent;
    } catch (e, stackTrace) {
      _logger.error('Failed to get recommended content', error: e, stackTrace: stackTrace);
      return _getOfflineRecommendations(category: category, limit: limit ?? 10);
    }
  }

  /// Get offline recommendations
  List<ContentItem> _getOfflineRecommendations({
    ContentCategory? category,
    int? limit,
  }) {
    try {
      final offlineContent = _offlinePlaybackManager.offlineMediaItems;
      
      // Filter by category if specified
      var filteredContent = offlineContent;
      if (category != null) {
        filteredContent = offlineContent
            .where((item) => item.category == category.name)
            .toList();
      }
      
      // Sort by access count and recency
      filteredContent.sort((a, b) {
        final aScore = a.accessCount + (DateTime.now().difference(a.lastAccessedAt).inDays < 7 ? 10 : 0);
        final bScore = b.accessCount + (DateTime.now().difference(b.lastAccessedAt).inDays < 7 ? 10 : 0);
        return bScore.compareTo(aScore);
      });
      
      // Convert to ContentItem
      final recommendations = filteredContent
          .take(limit ?? 10)
          .map((item) => ContentItem.fromOfflineMediaItem(item))
          .toList();
      
      return recommendations;
    } catch (e, stackTrace) {
      _logger.error('Failed to get offline recommendations', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// Get content by category
  Future<List<ContentItem>> getContentByCategory({
    required ContentCategory category,
    int? limit,
    int? offset,
    String? sortBy,
  }) async {
    try {
      if (!_appManager.isOnline) {
        _logger.warning('Cannot fetch category content - offline');
        return _getOfflineContentByCategory(category: category, limit: limit ?? 20);
      }
      
      final categoryContent = await _fetchContentByCategoryFromApi(
        category: category,
        limit: limit ?? 20,
        offset: offset ?? 0,
        sortBy: sortBy ?? 'popularity',
      );
      
      for (final contentItem in categoryContent) {
        _cacheContentItem(contentItem);
      }
      
      return categoryContent;
    } catch (e, stackTrace) {
      _logger.error('Failed to get content by category', error: e, stackTrace: stackTrace);
      return _getOfflineContentByCategory(category: category, limit: limit ?? 20);
    }
  }

  /// Get offline content by category
  List<ContentItem> _getOfflineContentByCategory({
    required ContentCategory category,
    int? limit,
  }) {
    try {
      final offlineContent = _offlinePlaybackManager.getOfflineMediaItemsByCategory(category.name);
      
      final contentItems = offlineContent
          .take(limit ?? 20)
          .map((item) => ContentItem.fromOfflineMediaItem(item))
          .toList();
      
      return contentItems;
    } catch (e, stackTrace) {
      _logger.error('Failed to get offline content by category', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// Download content for offline access
  Future<String?> downloadContent(String contentId) async {
    try {
      final contentItem = await getContent(contentId);
      if (contentItem == null) {
        _logger.warning('Content not found for download: $contentId');
        return null;
      }
      
      // Check parental controls
      if (_parentalControls.isEnabled) {
        if (!_parentalControls.isContentAllowed(contentItem.title, contentItem.description ?? '')) {
          _logger.warning('Content blocked by parental controls: ${contentItem.title}');
          return null;
        }
      }
      
      // Start download
      final downloadId = await _downloadManager.startDownload(
        contentId: contentId,
        title: contentItem.title,
        url: contentItem.streamUrl,
        thumbnailUrl: contentItem.thumbnailUrl,
        duration: contentItem.duration,
        type: DownloadType.video,
        metadata: {
          'description': contentItem.description,
          'category': contentItem.category?.name,
          'tags': contentItem.tags,
          'rating': contentItem.rating,
          'releaseDate': contentItem.releaseDate?.toIso8601String(),
        },
      );
      
      if (downloadId != null) {
        _emitEvent(ContentEvent.contentDownloadStarted(contentItem, downloadId));
      }
      
      return downloadId;
    } catch (e, stackTrace) {
      _logger.error('Failed to download content', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  /// Get content metadata
  Future<ContentMetadata?> getContentMetadata(String contentId) async {
    try {
      final contentItem = await getContent(contentId);
      if (contentItem == null) {
        return null;
      }
      
      return ContentMetadata(
        contentId: contentItem.id,
        title: contentItem.title,
        description: contentItem.description,
        duration: contentItem.duration,
        fileSize: contentItem.fileSize,
        quality: contentItem.quality,
        rating: contentItem.rating,
        releaseDate: contentItem.releaseDate,
        category: contentItem.category,
        tags: contentItem.tags,
        isAvailableOffline: contentItem.isAvailableOffline,
        offlineFilePath: contentItem.offlineFilePath,
        offlineSize: contentItem.offlineSize,
        offlineQuality: contentItem.offlineQuality,
        downloadedAt: contentItem.downloadedAt,
      );
    } catch (e, stackTrace) {
      _logger.error('Failed to get content metadata', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  /// Get content stream URL
  Future<String?> getContentStreamUrl(String contentId) async {
    try {
      final contentItem = await getContent(contentId);
      if (contentItem == null) {
        return null;
      }
      
      // Check if offline
      if (_offlinePlaybackManager.isContentAvailableOffline(contentId)) {
        return await _offlinePlaybackManager.getOfflineMediaFilePath(contentId);
      }
      
      return contentItem.streamUrl;
    } catch (e, stackTrace) {
      _logger.error('Failed to get content stream URL', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  /// Get content thumbnail
  Future<Uint8List?> getContentThumbnail(String contentId) async {
    try {
      final contentItem = await getContent(contentId);
      if (contentItem == null) {
        return null;
      }
      
      if (contentItem.thumbnailUrl != null) {
        return await _cacheManager.getImage(contentItem.thumbnailUrl!);
      }
      
      return null;
    } catch (e, stackTrace) {
      _logger.error('Failed to get content thumbnail', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  /// Cache content item
  void _cacheContentItem(ContentItem contentItem) {
    try {
      if (_contentCache.length >= _maxContentCacheSize) {
        // Remove oldest items
        final sortedItems = _contentCache.values.toList()
          ..sort((a, b) => a.lastAccessed.compareTo(b.lastAccessed));
        
        final itemsToRemove = sortedItems.take(_maxContentCacheSize ~/ 10).toList();
        for (final item in itemsToRemove) {
          _contentCache.remove(item.id);
        }
      }
      
      _contentCache[contentItem.id] = contentItem;
      contentItem.lastAccessed = DateTime.now();
    } catch (e, stackTrace) {
      _logger.error('Failed to cache content item', error: e, stackTrace: stackTrace);
    }
  }

  /// Fetch content from API
  Future<ContentItem?> _fetchContentFromApi(String contentId) async {
    try {
      final response = await http.get(
        Uri.parse('$_contentApiBaseUrl/content/$contentId'),
        headers: {
          'Authorization': 'Bearer $_contentApiKey',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 30));
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return ContentItem.fromApiResponse(data);
      } else {
        _logger.warning('Content API returned status: ${response.statusCode}');
        return null;
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to fetch content from API', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  /// Fetch trending content from API
  Future<List<ContentItem>> _fetchTrendingContentFromApi({
    ContentCategory? category,
    int? limit,
    String? region,
  }) async {
    try {
      final uri = Uri.parse('$_contentApiBaseUrl/content/trending').replace(
        queryParameters: {
          if (category != null) 'category': category.name,
          if (limit != null) 'limit': limit.toString(),
          if (region != null) 'region': region,
        },
      );
      
      final response = await http.get(
        uri,
        headers: {
          'Authorization': 'Bearer $_contentApiKey',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 30));
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<dynamic> contentList = data['content'] ?? [];
        
        return contentList.map((item) => ContentItem.fromApiResponse(item)).toList();
      } else {
        _logger.warning('Trending content API returned status: ${response.statusCode}');
        return [];
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to fetch trending content from API', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// Fetch recommended content from API
  Future<List<ContentItem>> _fetchRecommendedContentFromApi({
    String? userId,
    ContentCategory? category,
    int? limit,
  }) async {
    try {
      final uri = Uri.parse('$_contentApiBaseUrl/content/recommended').replace(
        queryParameters: {
          if (userId != null) 'user_id': userId,
          if (category != null) 'category': category.name,
          if (limit != null) 'limit': limit.toString(),
        },
      );
      
      final response = await http.get(
        uri,
        headers: {
          'Authorization': 'Bearer $_contentApiKey',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 30));
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<dynamic> contentList = data['content'] ?? [];
        
        return contentList.map((item) => ContentItem.fromApiResponse(item)).toList();
      } else {
        _logger.warning('Recommended content API returned status: ${response.statusCode}');
        return [];
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to fetch recommended content from API', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// Fetch content by category from API
  Future<List<ContentItem>> _fetchContentByCategoryFromApi({
    required ContentCategory category,
    int? limit,
    int? offset,
    String? sortBy,
  }) async {
    try {
      final uri = Uri.parse('$_contentApiBaseUrl/content/category/${category.name}').replace(
        queryParameters: {
          if (limit != null) 'limit': limit.toString(),
          if (offset != null) 'offset': offset.toString(),
          if (sortBy != null) 'sort_by': sortBy,
        },
      );
      
      final response = await http.get(
        uri,
        headers: {
          'Authorization': 'Bearer $_contentApiKey',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 30));
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<dynamic> contentList = data['content'] ?? [];
        
        return contentList.map((item) => ContentItem.fromApiResponse(item)).toList();
      } else {
        _logger.warning('Category content API returned status: ${response.statusCode}');
        return [];
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to fetch content by category from API', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// Update app activity
  void updateActivity() {
    _appManager.updateActivity();
  }

  /// Emit content event
  void _emitEvent(ContentEvent event) {
    if (!_eventController.isClosed) {
      _eventController.add(event);
    }
  }

  /// Dispose the content manager
  Future<void> dispose() async {
    try {
      await _saveCachedContent();
      
      for (final subscription in _downloadSubscriptions.values) {
        subscription.cancel();
      }
      _downloadSubscriptions.clear();
      
      if (!_eventController.isClosed) {
        await _eventController.close();
      }
      
      _logger.info('ContentManager disposed successfully');
    } catch (e, stackTrace) {
      _logger.error('Failed to dispose ContentManager', error: e, stackTrace: stackTrace);
    }
  }
}

/// Content item model
class ContentItem {
  final String id;
  final String title;
  final String? description;
  final Duration? duration;
  final int? fileSize;
  final String? quality;
  final double? rating;
  final DateTime? releaseDate;
  final ContentCategory? category;
  final List<String>? tags;
  final String streamUrl;
  final String? thumbnailUrl;
  final String? posterUrl;
  final ContentType type;
  final ContentStatus status;
  final Map<String, dynamic>? metadata;
  
  // Offline availability
  bool isAvailableOffline;
  String? offlineFilePath;
  int? offlineSize;
  String? offlineQuality;
  DateTime? downloadedAt;
  
  // Access tracking
  DateTime lastAccessed;
  int accessCount;

  ContentItem({
    required this.id,
    required this.title,
    this.description,
    this.duration,
    this.fileSize,
    this.quality,
    this.rating,
    this.releaseDate,
    this.category,
    this.tags,
    required this.streamUrl,
    this.thumbnailUrl,
    this.posterUrl,
    required this.type,
    required this.status,
    this.metadata,
    this.isAvailableOffline = false,
    this.offlineFilePath,
    this.offlineSize,
    this.offlineQuality,
    this.downloadedAt,
    required this.lastAccessed,
    this.accessCount = 0,
  });

  factory ContentItem.fromSearchResult(SearchResult result) {
    return ContentItem(
      id: result.id,
      title: result.title,
      description: result.description,
      duration: result.duration,
      fileSize: result.fileSize,
      quality: result.quality,
      rating: result.rating,
      releaseDate: result.releaseDate,
      category: result.category != null ? ContentCategory.values.firstWhere(
        (cat) => cat.name == result.category,
        orElse: () => ContentCategory.other,
      ) : null,
      tags: result.tags,
      streamUrl: result.url,
      thumbnailUrl: result.thumbnailUrl,
      posterUrl: result.posterUrl,
      type: result.type ?? ContentType.video,
      status: ContentStatus.available,
      metadata: result.metadata,
      lastAccessed: DateTime.now(),
      accessCount: 0,
    );
  }

  factory ContentItem.fromOfflineMediaItem(OfflineMediaItem offlineItem) {
    return ContentItem(
      id: offlineItem.contentId,
      title: offlineItem.title,
      description: offlineItem.description,
      duration: offlineItem.duration,
      fileSize: offlineItem.fileSize,
      quality: offlineItem.downloadQuality,
      category: offlineItem.category != null ? ContentCategory.values.firstWhere(
        (cat) => cat.name == offlineItem.category,
        orElse: () => ContentCategory.other,
      ) : null,
      tags: offlineItem.tags,
      streamUrl: offlineItem.filePath,
      thumbnailUrl: offlineItem.thumbnailUrl,
      type: offlineItem.type == DownloadType.video ? ContentType.video : ContentType.audio,
      status: ContentStatus.availableOffline,
      metadata: offlineItem.metadata,
      isAvailableOffline: true,
      offlineFilePath: offlineItem.filePath,
      offlineSize: offlineItem.fileSize,
      offlineQuality: offlineItem.downloadQuality,
      downloadedAt: offlineItem.downloadedAt,
      lastAccessed: offlineItem.lastAccessedAt,
      accessCount: offlineItem.accessCount,
    );
  }

  factory ContentItem.fromApiResponse(Map<String, dynamic> data) {
    return ContentItem(
      id: data['id'] ?? '',
      title: data['title'] ?? '',
      description: data['description'],
      duration: data['duration'] != null ? Duration(seconds: data['duration']) : null,
      fileSize: data['file_size'],
      quality: data['quality'],
      rating: data['rating']?.toDouble(),
      releaseDate: data['release_date'] != null ? DateTime.parse(data['release_date']) : null,
      category: data['category'] != null ? ContentCategory.values.firstWhere(
        (cat) => cat.name == data['category'],
        orElse: () => ContentCategory.other,
      ) : null,
      tags: data['tags'] != null ? List<String>.from(data['tags']) : null,
      streamUrl: data['stream_url'] ?? '',
      thumbnailUrl: data['thumbnail_url'],
      posterUrl: data['poster_url'],
      type: data['type'] != null ? ContentType.values.firstWhere(
        (type) => type.name == data['type'],
        orElse: () => ContentType.video,
      ) : ContentType.video,
      status: data['status'] != null ? ContentStatus.values.firstWhere(
        (status) => status.name == data['status'],
        orElse: () => ContentStatus.available,
      ) : ContentStatus.available,
      metadata: data['metadata'] as Map<String, dynamic>?,
      lastAccessed: DateTime.now(),
      accessCount: 0,
    );
  }

  bool isValid() {
    return DateTime.now().difference(lastAccessed) < const Duration(hours: 24);
  }
}

/// Content metadata
class ContentMetadata {
  final String contentId;
  final String title;
  final String? description;
  final Duration? duration;
  final int? fileSize;
  final String? quality;
  final double? rating;
  final DateTime? releaseDate;
  final ContentCategory? category;
  final List<String>? tags;
  final bool isAvailableOffline;
  final String? offlineFilePath;
  final int? offlineSize;
  final String? offlineQuality;
  final DateTime? downloadedAt;

  ContentMetadata({
    required this.contentId,
    required this.title,
    this.description,
    this.duration,
    this.fileSize,
    this.quality,
    this.rating,
    this.releaseDate,
    this.category,
    this.tags,
    required this.isAvailableOffline,
    this.offlineFilePath,
    this.offlineSize,
    this.offlineQuality,
    this.downloadedAt,
  });
}

/// Content event
class ContentEvent {
  final ContentEventType type;
  final dynamic data;

  ContentEvent._(this.type, this.data);

  factory ContentEvent.initialized() => ContentEvent._(ContentEventType.initialized, null);
  factory ContentEvent.contentUpdated(ContentItem item) => ContentEvent._(ContentEventType.contentUpdated, item);
  factory ContentEvent.searchCompleted(String query, List<ContentItem> results) => ContentEvent._(ContentEventType.searchCompleted, {'query': query, 'results': results});
  factory ContentEvent.contentDownloadStarted(ContentItem item, String downloadId) => ContentEvent._(ContentEventType.contentDownloadStarted, {'item': item, 'downloadId': downloadId});
}

/// Content event type
enum ContentEventType {
  initialized,
  contentUpdated,
  searchCompleted,
  contentDownloadStarted,
}

/// Content type
enum ContentType {
  video,
  audio,
  live,
  series,
  movie,
  documentary,
  music,
  podcast,
}

/// Content status
enum ContentStatus {
  available,
  availableOffline,
  unavailable,
  processing,
  error,
}

/// Content category
enum ContentCategory {
  movie,
  tv_show,
  documentary,
  music,
  podcast,
  live_stream,
  sports,
  news,
  educational,
  kids,
  comedy,
  drama,
  action,
  horror,
  romance,
  sci_fi,
  fantasy,
  thriller,
  animation,
  other,
}