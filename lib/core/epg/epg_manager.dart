import 'dart:async';
import 'dart:convert';
import 'package:rose_player/core/logging/logger.dart';
import 'package:rose_player/core/performance/cache_manager.dart';
import 'epg_service.dart';
import 'epg_data_provider.dart';
import 'models/epg_channel.dart';
import 'models/epg_program.dart';

class EpgManager {
  final EpgService _epgService;
  final CacheManager _cacheManager;
  final Logger _logger;

  // Cache keys
  static const String _epgDataCacheKey = 'epg_data';
  static const String _epgChannelsCacheKey = 'epg_channels';
  static const Duration _epgCacheDuration = Duration(hours: 6);

  // State management
  final _epgDataController = StreamController<Map<String, List<EpgProgram>>>.broadcast();
  final _currentProgramsController = StreamController<Map<String, EpgProgram?>>.broadcast();
  
  Timer? _refreshTimer;
  bool _isLoading = false;
  String? _lastError;

  EpgManager({
    EpgService? epgService,
    CacheManager? cacheManager,
    Logger? logger,
  }) : _epgService = epgService ?? EpgService(),
       _cacheManager = cacheManager ?? CacheManager(),
       _logger = logger ?? Logger() {
    _initialize();
  }

  /// Stream of EPG data
  Stream<Map<String, List<EpgProgram>>> get epgDataStream => _epgDataController.stream;

  /// Stream of current programs
  Stream<Map<String, EpgProgram?>> get currentProgramsStream => _currentProgramsController.stream;

  /// Current EPG data
  Map<String, List<EpgProgram>>? _currentEpgData;
  Map<String, List<EpgProgram>>? get currentEpgData => _currentEpgData;

  /// Current programs
  Map<String, EpgProgram?>? _currentPrograms;
  Map<String, EpgProgram?>? get currentPrograms => _currentPrograms;

  /// Loading state
  bool get isLoading => _isLoading;

  /// Last error
  String? get lastError => _lastError;

  /// Initialize EPG manager
  Future<void> _initialize() async {
    _logger.log('Initializing EPG Manager');
    
    // Try to load cached EPG data
    await _loadCachedEpgData();
    
    // Start refresh timer
    _startRefreshTimer();
    
    // Initial refresh if no cached data
    if (_currentEpgData == null) {
      await refreshEpgData();
    }
  }

  /// Load EPG data from URL
  Future<void> loadEpgFromUrl(String url) async {
    if (_isLoading) return;
    
    _isLoading = true;
    _lastError = null;
    
    try {
      _logger.log('Loading EPG data from URL: $url');
      final epgData = await _epgService.loadEpgFromUrl(url);
      
      await _processEpgData(epgData);
      await _cacheEpgData(epgData);
      
      _logger.log('EPG data loaded successfully');
    } catch (e, stackTrace) {
      _lastError = e.toString();
      _logger.error('Failed to load EPG data from URL', error: e, stackTrace: stackTrace);
      rethrow;
    } finally {
      _isLoading = false;
    }
  }

  /// Load EPG data from file
  Future<void> loadEpgFromFile(String filePath) async {
    if (_isLoading) return;
    
    _isLoading = true;
    _lastError = null;
    
    try {
      _logger.log('Loading EPG data from file: $filePath');
      final epgData = await _epgService.loadEpgFromFile(filePath);
      
      await _processEpgData(epgData);
      await _cacheEpgData(epgData);
      
      _logger.log('EPG data loaded successfully from file');
    } catch (e, stackTrace) {
      _lastError = e.toString();
      _logger.error('Failed to load EPG data from file', error: e, stackTrace: stackTrace);
      rethrow;
    } finally {
      _isLoading = false;
    }
  }

  /// Refresh EPG data
  Future<void> refreshEpgData() async {
    _logger.log('Refreshing EPG data');
    
    try {
      // Load sample data for demonstration
      final channels = EpgDataProvider.generateSampleChannels();
      final epgData = <String, List<EpgProgram>>{};
      
      for (final channel in channels) {
        epgData[channel.id] = EpgDataProvider.generateSamplePrograms(channel.id, channel.name);
      }
      
      _currentEpgData = epgData;
      _epgDataController.add(epgData);
      _updateCurrentPrograms();
      
      _logger.log('EPG data refreshed successfully with ${channels.length} channels');
    } catch (e, stackTrace) {
      _logger.error('Failed to refresh EPG data', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Get programs for a specific channel
  List<EpgProgram>? getChannelPrograms(String channelId) {
    return _currentEpgData?[channelId];
  }

  /// Get current program for a channel
  EpgProgram? getCurrentProgram(String channelId) {
    return _currentPrograms?[channelId];
  }

  /// Get upcoming programs for a channel
  List<EpgProgram> getUpcomingPrograms(String channelId, {int limit = 5}) {
    if (_currentEpgData == null) return [];
    return _epgService.getUpcomingPrograms(channelId, _currentEpgData!, limit: limit);
  }

  /// Search programs
  List<EpgProgram> searchPrograms(String query) {
    if (_currentEpgData == null) return [];
    return _epgService.searchPrograms(_currentEpgData!, query);
  }

  /// Get programs for time range
  List<EpgProgram> getProgramsForTimeRange(DateTime startTime, DateTime endTime) {
    if (_currentEpgData == null) return [];
    return _epgService.getProgramsForTimeRange(_currentEpgData!, startTime, endTime);
  }

  /// Update current programs
  void _updateCurrentPrograms() {
    if (_currentEpgData == null) return;
    
    final currentPrograms = _epgService.getCurrentPrograms(_currentEpgData!);
    _currentPrograms = currentPrograms;
    _currentProgramsController.add(currentPrograms);
  }

  /// Process loaded EPG data
  Future<void> _processEpgData(Map<String, List<EpgProgram>> epgData) async {
    _currentEpgData = epgData;
    _epgDataController.add(epgData);
    
    // Update current programs
    _updateCurrentPrograms();
  }

  /// Cache EPG data
  Future<void> _cacheEpgData(Map<String, List<EpgProgram>> epgData) async {
    try {
      final cacheData = {
        'channels': epgData.keys.toList(),
        'programs': epgData.map((key, value) => 
          MapEntry(key, value.map((p) => p.toJson()).toList())
        ),
        'timestamp': DateTime.now().toIso8601String(),
      };
      
      await _cacheManager.setString(_epgDataCacheKey, jsonEncode(cacheData));
      _logger.log('EPG data cached successfully');
    } catch (e, stackTrace) {
      _logger.error('Failed to cache EPG data', error: e, stackTrace: stackTrace);
    }
  }

  /// Load cached EPG data
  Future<void> _loadCachedEpgData() async {
    try {
      final cachedData = await _cacheManager.getString(_epgDataCacheKey);
      if (cachedData == null) return;
      
      final decoded = jsonDecode(cachedData);
      final timestamp = DateTime.parse(decoded['timestamp']);
      
      // Check if cache is still valid
      if (DateTime.now().difference(timestamp) > _epgCacheDuration) {
        _logger.log('EPG cache expired, will refresh');
        return;
      }
      
      // Reconstruct EPG data
      final epgData = <String, List<EpgProgram>>{};
      final programsData = decoded['programs'] as Map<String, dynamic>;
      
      for (final entry in programsData.entries) {
        final channelId = entry.key;
        final programsList = entry.value as List;
        
        epgData[channelId] = programsList
            .map((p) => EpgProgram.fromJson(p as Map<String, dynamic>))
            .toList();
      }
      
      await _processEpgData(epgData);
      _logger.log('EPG data loaded from cache');
    } catch (e, stackTrace) {
      _logger.error('Failed to load cached EPG data', error: e, stackTrace: stackTrace);
    }
  }

  /// Start refresh timer
  void _startRefreshTimer() {
    // Refresh current programs every minute
    _refreshTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      _updateCurrentPrograms();
    });
  }

  /// Stop refresh timer
  void _stopRefreshTimer() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
  }

  /// Dispose resources
  void dispose() {
    _logger.log('Disposing EPG Manager');
    _stopRefreshTimer();
    _epgDataController.close();
    _currentProgramsController.close();
  }
}

// Custom exceptions
class EpgManagerException implements Exception {
  final String message;
  EpgManagerException(this.message);
  
  @override
  String toString() => 'EPG Manager Exception: $message';
}