import 'dart:async';
import 'dart:collection';
import 'package:rose_player/data/models/epg_channel.dart';
import 'package:rose_player/data/models/epg_program.dart';

/// Optimizes EPG data loading and rendering for large datasets
class EpgPerformanceOptimizer {
  static const int _maxVisibleChannels = 50;
  static const int _maxVisiblePrograms = 100;
  static const Duration _cacheExpirationTime = Duration(minutes: 5);
  static const int _maxCacheSize = 1000;

  final LinkedHashMap<String, CachedEpgData> _cache = LinkedHashMap();
  Timer? _cleanupTimer;
  bool _isInitialized = false;

  /// Initialize the optimizer
  void initialize() {
    if (_isInitialized) return;
    
    _cleanupTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      _cleanupExpiredCache();
    });
    _isInitialized = true;
  }

  /// Dispose resources
  void dispose() {
    _cleanupTimer?.cancel();
    _cache.clear();
    _isInitialized = false;
  }

  /// Optimize channel list for current viewport
  List<EpgChannel> optimizeChannelList({
    required List<EpgChannel> allChannels,
    required int startIndex,
    required int viewportHeight,
    required double channelHeight,
  }) {
    if (allChannels.isEmpty) return [];

    final visibleChannels = (viewportHeight / channelHeight).ceil();
    final bufferSize = 10; // Buffer channels above and below viewport
    
    final startBuffer = (startIndex - bufferSize).clamp(0, allChannels.length - 1);
    final endBuffer = (startIndex + visibleChannels + bufferSize).clamp(0, allChannels.length);
    
    return allChannels.sublist(startBuffer, endBuffer);
  }

  /// Optimize program list for current time window
  List<EpgProgram> optimizeProgramList({
    required List<EpgProgram> allPrograms,
    required DateTime currentTime,
    required Duration timeWindow,
    required double pixelsPerHour,
    required double viewportWidth,
  }) {
    if (allPrograms.isEmpty) return [];

    final startTime = currentTime.subtract(const Duration(hours: 2));
    final endTime = currentTime.add(timeWindow).add(const Duration(hours: 2));
    
    // Filter programs within time window
    final relevantPrograms = allPrograms.where((program) {
      return program.endTime.isAfter(startTime) && program.startTime.isBefore(endTime);
    }).toList();

    return relevantPrograms;
  }

  /// Create virtualized view of EPG data
  VirtualizedEpgData createVirtualizedView({
    required List<EpgChannel> allChannels,
    required DateTime currentTime,
    required double viewportHeight,
    required double viewportWidth,
    required double channelHeight,
    required double pixelsPerHour,
    required int startChannelIndex,
    required double scrollOffset,
  }) {
    final cacheKey = _generateCacheKey(
      startChannelIndex: startChannelIndex,
      scrollOffset: scrollOffset,
      viewportHeight: viewportHeight,
      viewportWidth: viewportWidth,
    );

    // Check cache first
    if (_cache.containsKey(cacheKey) && !_isCacheExpired(_cache[cacheKey]!)) {
      return _cache[cacheKey]!.data;
    }

    // Optimize channel list
    final optimizedChannels = optimizeChannelList(
      allChannels: allChannels,
      startIndex: startChannelIndex,
      viewportHeight: viewportHeight,
      channelHeight: channelHeight,
    );

    // Optimize program lists for each channel
    final Map<String, List<EpgProgram>> optimizedPrograms = {};
    for (final channel in optimizedChannels) {
      optimizedPrograms[channel.id] = optimizeProgramList(
        allPrograms: channel.programs,
        currentTime: currentTime,
        timeWindow: const Duration(hours: 6),
        pixelsPerHour: pixelsPerHour,
        viewportWidth: viewportWidth,
      );
    }

    final virtualizedData = VirtualizedEpgData(
      channels: optimizedChannels,
      programs: optimizedPrograms,
      startChannelIndex: startChannelIndex,
      visibleChannelCount: optimizedChannels.length,
      timeWindowStart: currentTime.subtract(const Duration(hours: 2)),
      timeWindowEnd: currentTime.add(const Duration(hours: 6)),
    );

    // Cache the result
    _addToCache(cacheKey, virtualizedData);

    return virtualizedData;
  }

  /// Preload upcoming EPG data
  Future<void> preloadEpgData({
    required List<EpgChannel> channels,
    required DateTime currentTime,
    required int preloadHours,
  }) async {
    final preloadStart = currentTime;
    final preloadEnd = currentTime.add(Duration(hours: preloadHours));

    // Simulate async data loading
    await Future.delayed(const Duration(milliseconds: 100));

    // In a real implementation, this would load data from your data source
    // For now, we'll just prepare the cache structure
    for (int i = 0; i < channels.length; i += 10) {
      final cacheKey = _generatePreloadCacheKey(
        channelIndex: i,
        timeStart: preloadStart,
      );
      
      // Create placeholder cached data
      _cache[cacheKey] = CachedEpgData(
        data: VirtualizedEpgData(
          channels: channels.sublist(i, (i + 10).clamp(0, channels.length)),
          programs: {},
          startChannelIndex: i,
          visibleChannelCount: 10,
          timeWindowStart: preloadStart,
          timeWindowEnd: preloadEnd,
        ),
        timestamp: DateTime.now(),
      );
    }
  }

  /// Clear all cached data
  void clearCache() {
    _cache.clear();
  }

  /// Get cache statistics
  Map<String, dynamic> getCacheStats() {
    return {
      'cacheSize': _cache.length,
      'maxCacheSize': _maxCacheSize,
      'isInitialized': _isInitialized,
    };
  }

  String _generateCacheKey({
    required int startChannelIndex,
    required double scrollOffset,
    required double viewportHeight,
    required double viewportWidth,
  }) {
    return '${startChannelIndex}_${scrollOffset.round()}_${viewportHeight.round()}_${viewportWidth.round()}';
  }

  String _generatePreloadCacheKey({
    required int channelIndex,
    required DateTime timeStart,
  }) {
    return 'preload_${channelIndex}_${timeStart.millisecondsSinceEpoch}';
  }

  void _addToCache(String key, VirtualizedEpgData data) {
    // Implement LRU cache eviction
    if (_cache.length >= _maxCacheSize) {
      _cache.remove(_cache.keys.first);
    }

    _cache[key] = CachedEpgData(
      data: data,
      timestamp: DateTime.now(),
    );
  }

  bool _isCacheExpired(CachedEpgData cachedData) {
    return DateTime.now().difference(cachedData.timestamp) > _cacheExpirationTime;
  }

  void _cleanupExpiredCache() {
    final keysToRemove = <String>[];
    
    for (final entry in _cache.entries) {
      if (_isCacheExpired(entry.value)) {
        keysToRemove.add(entry.key);
      }
    }

    for (final key in keysToRemove) {
      _cache.remove(key);
    }
  }
}

/// Virtualized EPG data for efficient rendering
class VirtualizedEpgData {
  final List<EpgChannel> channels;
  final Map<String, List<EpgProgram>> programs; // channelId -> programs
  final int startChannelIndex;
  final int visibleChannelCount;
  final DateTime timeWindowStart;
  final DateTime timeWindowEnd;

  VirtualizedEpgData({
    required this.channels,
    required this.programs,
    required this.startChannelIndex,
    required this.visibleChannelCount,
    required this.timeWindowStart,
    required this.timeWindowEnd,
  });

  /// Get programs for a specific channel
  List<EpgProgram> getProgramsForChannel(String channelId) {
    return programs[channelId] ?? [];
  }

  /// Check if channel is visible in current viewport
  bool isChannelVisible(int channelIndex) {
    return channelIndex >= startChannelIndex && 
           channelIndex < startChannelIndex + visibleChannelCount;
  }

  /// Check if time is within current window
  bool isTimeInWindow(DateTime time) {
    return time.isAfter(timeWindowStart) && time.isBefore(timeWindowEnd);
  }
}

/// Cached EPG data with timestamp
class CachedEpgData {
  final VirtualizedEpgData data;
  final DateTime timestamp;

  CachedEpgData({
    required this.data,
    required this.timestamp,
  });
}

/// EPG data loading progress
class EpgLoadingProgress {
  final int totalChannels;
  final int loadedChannels;
  final int totalPrograms;
  final int loadedPrograms;
  final bool isComplete;
  final String? error;

  EpgLoadingProgress({
    required this.totalChannels,
    required this.loadedChannels,
    required this.totalPrograms,
    required this.loadedPrograms,
    required this.isComplete,
    this.error,
  });

  double get progress {
    if (totalChannels == 0) return 0.0;
    return (loadedChannels / totalChannels) * 100.0;
  }

  String get statusText {
    if (error != null) return 'Error: $error';
    if (isComplete) return 'Complete';
    return 'Loading: ${loadedChannels}/$totalChannels channels';
  }
}