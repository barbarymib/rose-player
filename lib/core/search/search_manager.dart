import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../logging/logger.dart';

/// Comprehensive search functionality for Rose Player
class SearchManager {
  static final SearchManager _instance = SearchManager._internal();
  factory SearchManager() => _instance;
  SearchManager._internal();

  final Logger _logger = Logger();
  final StreamController<SearchResult> _searchStreamController = StreamController<SearchResult>.broadcast();
  final List<SearchResult> _searchHistory = [];
  final Map<String, List<SearchResult>> _searchCache = {};
  final Map<String, Timer> _debounceTimers = {};

  bool _isInitialized = false;
  String _apiBaseUrl = 'https://api.roseplayer.com';
  int _maxHistoryItems = 100;
  int _cacheExpirationMinutes = 60;
  Duration _searchTimeout = const Duration(seconds: 10);
  int _maxConcurrentSearches = 3;
  int _currentActiveSearches = 0;

  Stream<SearchResult> get searchStream => _searchStreamController.stream;
  List<SearchResult> get searchHistory => List.unmodifiable(_searchHistory);

  /// Initialize the search manager
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      await _loadSearchHistory();
      await _loadSearchSettings();
      
      _isInitialized = true;
      _logger.info('SearchManager initialized successfully');
    } catch (e, stackTrace) {
      _logger.error('Failed to initialize SearchManager', error: e, stackTrace: stackTrace);
    }
  }

  /// Load search history from SharedPreferences
  Future<void> _loadSearchHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = prefs.getString('search_history');
      
      if (historyJson != null) {
        final List<dynamic> historyList = jsonDecode(historyJson);
        _searchHistory.clear();
        _searchHistory.addAll(
          historyList.map((item) => SearchResult.fromJson(item)).toList()
        );
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to load search history', error: e, stackTrace: stackTrace);
    }
  }

  /// Load search settings from SharedPreferences
  Future<void> _loadSearchSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _apiBaseUrl = prefs.getString('search_api_base_url') ?? _apiBaseUrl;
      _maxHistoryItems = prefs.getInt('search_max_history_items') ?? _maxHistoryItems;
      _cacheExpirationMinutes = prefs.getInt('search_cache_expiration_minutes') ?? _cacheExpirationMinutes;
      
      final timeoutSeconds = prefs.getInt('search_timeout_seconds') ?? 10;
      _searchTimeout = Duration(seconds: timeoutSeconds);
      
      _maxConcurrentSearches = prefs.getInt('search_max_concurrent') ?? _maxConcurrentSearches;
    } catch (e, stackTrace) {
      _logger.error('Failed to load search settings', error: e, stackTrace: stackTrace);
    }
  }

  /// Save search history to SharedPreferences
  Future<void> _saveSearchHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = jsonEncode(_searchHistory.map((item) => item.toJson()).toList());
      await prefs.setString('search_history', historyJson);
    } catch (e, stackTrace) {
      _logger.error('Failed to save search history', error: e, stackTrace: stackTrace);
    }
  }

  /// Perform a search with debouncing
  Future<void> search(String query, {
    SearchType type = SearchType.all,
    int limit = 20,
    Duration debounceDelay = const Duration(milliseconds: 300),
  }) async {
    if (query.trim().isEmpty) return;

    final searchKey = '${query.trim()}_$type';
    
    // Cancel previous debounce timer for this search key
    _debounceTimers[searchKey]?.cancel();
    
    // Set up new debounce timer
    _debounceTimers[searchKey] = Timer(debounceDelay, () async {
      await _performSearch(query.trim(), type, limit);
      _debounceTimers.remove(searchKey);
    });
  }

  /// Internal search implementation
  Future<void> _performSearch(String query, SearchType type, int limit) async {
    try {
      // Check cache first
      final cacheKey = '${query}_$type';
      if (_searchCache.containsKey(cacheKey) && !_isCacheExpired(cacheKey)) {
        final cachedResults = _searchCache[cacheKey]!;
        _emitSearchResults(cachedResults, query, isFromCache: true);
        return;
      }

      // Check concurrent search limit
      if (_currentActiveSearches >= _maxConcurrentSearches) {
        _logger.warning('Search limit reached, queuing search for: $query');
        await Future.delayed(Duration(milliseconds: 100));
        return _performSearch(query, type, limit);
      }

      _currentActiveSearches++;

      // Perform actual search
      final results = await _executeSearchQuery(query, type, limit);
      
      // Cache results
      _searchCache[cacheKey] = results;
      
      // Add to history
      await _addToSearchHistory(query, results);
      
      // Emit results
      _emitSearchResults(results, query);
      
      _logger.info('Search completed for: $query, found ${results.length} results');
    } catch (e, stackTrace) {
      _logger.error('Search failed for: $query', error: e, stackTrace: stackTrace);
      _emitSearchError(query, e.toString());
    } finally {
      _currentActiveSearches--;
    }
  }

  /// Execute search query
  Future<List<SearchResult>> _executeSearchQuery(String query, SearchType type, int limit) async {
    final client = http.Client();
    
    try {
      final uri = Uri.parse('$_apiBaseUrl/search').replace(queryParameters: {
        'q': query,
        'type': type.name,
        'limit': limit.toString(),
      });

      final response = await client.get(uri).timeout(_searchTimeout);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<dynamic> results = data['results'] ?? [];
        
        return results.map((item) => SearchResult.fromJson(item)).toList();
      } else {
        throw Exception('Search API returned ${response.statusCode}');
      }
    } finally {
      client.close();
    }
  }

  /// Check if cache is expired
  bool _isCacheExpired(String cacheKey) {
    // Simple cache expiration check (would be more sophisticated in production)
    return false; // For now, cache doesn't expire
  }

  /// Add search to history
  Future<void> _addToSearchHistory(String query, List<SearchResult> results) async {
    try {
      final existingIndex = _searchHistory.indexWhere((item) => item.query == query);
      if (existingIndex != -1) {
        _searchHistory.removeAt(existingIndex);
      }

      final searchResult = SearchResult(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: query,
        query: query,
        type: SearchType.all,
        timestamp: DateTime.now(),
      );

      _searchHistory.insert(0, searchResult);
      
      if (_searchHistory.length > _maxHistoryItems) {
        _searchHistory.removeRange(_maxHistoryItems, _searchHistory.length);
      }

      await _saveSearchHistory();
    } catch (e, stackTrace) {
      _logger.error('Failed to add to search history', error: e, stackTrace: stackTrace);
    }
  }

  /// Emit search results
  void _emitSearchResults(List<SearchResult> results, String query, {bool isFromCache = false}) {
    for (final result in results) {
      final searchResult = SearchResult(
        id: result.id,
        title: result.title,
        description: result.description,
        thumbnailUrl: result.thumbnailUrl,
        contentUrl: result.contentUrl,
        duration: result.duration,
        type: result.type,
        query: query,
        timestamp: DateTime.now(),
        isFromCache: isFromCache,
      );
      
      if (!_searchStreamController.isClosed) {
        _searchStreamController.add(searchResult);
      }
    }
  }

  /// Emit search error
  void _emitSearchError(String query, String error) {
    final errorResult = SearchResult(
      id: 'error_${DateTime.now().millisecondsSinceEpoch}',
      title: 'Search Error',
      description: error,
      type: SearchType.error,
      query: query,
      timestamp: DateTime.now(),
      isError: true,
    );
    
    if (!_searchStreamController.isClosed) {
      _searchStreamController.add(errorResult);
    }
  }

  /// Get search suggestions
  Future<List<String>> getSearchSuggestions(String query, {int limit = 10}) async {
    if (query.trim().isEmpty) return [];

    try {
      final client = http.Client();
      final uri = Uri.parse('$_apiBaseUrl/search/suggestions').replace(queryParameters: {
        'q': query.trim(),
        'limit': limit.toString(),
      });

      final response = await client.get(uri).timeout(_searchTimeout);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<dynamic> suggestions = data['suggestions'] ?? [];
        
        return suggestions.cast<String>();
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to get search suggestions', error: e, stackTrace: stackTrace);
    }
    
    return [];
  }

  /// Clear search history
  Future<void> clearSearchHistory() async {
    try {
      _searchHistory.clear();
      _searchCache.clear();
      await _saveSearchHistory();
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('search_history');
      
      _logger.info('Search history cleared');
    } catch (e, stackTrace) {
      _logger.error('Failed to clear search history', error: e, stackTrace: stackTrace);
    }
  }

  /// Dispose the search manager
  Future<void> dispose() async {
    for (final timer in _debounceTimers.values) {
      timer.cancel();
    }
    _debounceTimers.clear();
    
    if (!_searchStreamController.isClosed) {
      await _searchStreamController.close();
    }
  }
}

/// Search result model
class SearchResult {
  final String id;
  final String title;
  final String? description;
  final String? thumbnailUrl;
  final String? contentUrl;
  final Duration? duration;
  final SearchType type;
  final String query;
  final DateTime timestamp;
  final bool isFromCache;
  final bool isError;

  SearchResult({
    required this.id,
    required this.title,
    this.description,
    this.thumbnailUrl,
    this.contentUrl,
    this.duration,
    required this.type,
    required this.query,
    required this.timestamp,
    this.isFromCache = false,
    this.isError = false,
  });

  factory SearchResult.fromJson(Map<String, dynamic> json) {
    return SearchResult(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      description: json['description'],
      thumbnailUrl: json['thumbnailUrl'],
      contentUrl: json['contentUrl'],
      duration: json['duration'] != null ? Duration(milliseconds: json['duration']) : null,
      type: SearchType.values.firstWhere(
        (type) => type.name == json['type'],
        orElse: () => SearchType.all,
      ),
      query: json['query'] ?? '',
      timestamp: DateTime.parse(json['timestamp'] ?? DateTime.now().toIso8601String()),
      isFromCache: json['isFromCache'] ?? false,
      isError: json['isError'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'thumbnailUrl': thumbnailUrl,
      'contentUrl': contentUrl,
      'duration': duration?.inMilliseconds,
      'type': type.name,
      'query': query,
      'timestamp': timestamp.toIso8601String(),
      'isFromCache': isFromCache,
      'isError': isError,
    };
  }
}

/// Search type enum
enum SearchType {
  all,
  video,
  audio,
  playlist,
  channel,
  error,
}