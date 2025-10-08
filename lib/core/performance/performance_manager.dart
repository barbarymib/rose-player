import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum PerformanceMetric {
  memoryUsage,
  cpuUsage,
  networkLatency,
  renderingTime,
  appStartupTime,
  pageLoadTime,
  videoBufferingTime,
}

enum OptimizationLevel {
  minimal,
  moderate,
  aggressive,
  custom,
}

class PerformanceMetrics {
  final double memoryUsageMB;
  final double cpuUsage;
  final int networkLatencyMs;
  final double renderingTimeMs;
  final double appStartupTimeMs;
  final double pageLoadTimeMs;
  final double videoBufferingTimeMs;
  final DateTime timestamp;

  const PerformanceMetrics({
    required this.memoryUsageMB,
    required this.cpuUsage,
    required this.networkLatencyMs,
    required this.renderingTimeMs,
    required this.appStartupTimeMs,
    required this.pageLoadTimeMs,
    required this.videoBufferingTimeMs,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
    'memoryUsageMB': memoryUsageMB,
    'cpuUsage': cpuUsage,
    'networkLatencyMs': networkLatencyMs,
    'renderingTimeMs': renderingTimeMs,
    'appStartupTimeMs': appStartupTimeMs,
    'pageLoadTimeMs': pageLoadTimeMs,
    'videoBufferingTimeMs': videoBufferingTimeMs,
    'timestamp': timestamp.toIso8601String(),
  };
}

class PerformanceOptimization {
  final bool enableImageCaching;
  final bool enableVideoPreloading;
  final bool enableNetworkCompression;
  final bool enableMemoryOptimization;
  final bool enableLazyLoading;
  final bool enableCodeSplitting;
  final int maxImageCacheSize;
  final int maxVideoCacheSize;
  final int maxMemoryCacheSize;
  final int imageQuality;
  final int videoBufferSize;
  final OptimizationLevel optimizationLevel;

  const PerformanceOptimization({
    this.enableImageCaching = true,
    this.enableVideoPreloading = true,
    this.enableNetworkCompression = true,
    this.enableMemoryOptimization = true,
    this.enableLazyLoading = true,
    this.enableCodeSplitting = true,
    this.maxImageCacheSize = 100, // MB
    this.maxVideoCacheSize = 500, // MB
    this.maxMemoryCacheSize = 200, // MB
    this.imageQuality = 80, // percentage
    this.videoBufferSize = 1024 * 1024 * 10, // 10MB
    this.optimizationLevel = OptimizationLevel.moderate,
  });

  PerformanceOptimization copyWith({
    bool? enableImageCaching,
    bool? enableVideoPreloading,
    bool? enableNetworkCompression,
    bool? enableMemoryOptimization,
    bool? enableLazyLoading,
    bool? enableCodeSplitting,
    int? maxImageCacheSize,
    int? maxVideoCacheSize,
    int? maxMemoryCacheSize,
    int? imageQuality,
    int? videoBufferSize,
    OptimizationLevel? optimizationLevel,
  }) =>
      PerformanceOptimization(
        enableImageCaching: enableImageCaching ?? this.enableImageCaching,
        enableVideoPreloading: enableVideoPreloading ?? this.enableVideoPreloading,
        enableNetworkCompression: enableNetworkCompression ?? this.enableNetworkCompression,
        enableMemoryOptimization: enableMemoryOptimization ?? this.enableMemoryOptimization,
        enableLazyLoading: enableLazyLoading ?? this.enableLazyLoading,
        enableCodeSplitting: enableCodeSplitting ?? this.enableCodeSplitting,
        maxImageCacheSize: maxImageCacheSize ?? this.maxImageCacheSize,
        maxVideoCacheSize: maxVideoCacheSize ?? this.maxVideoCacheSize,
        maxMemoryCacheSize: maxMemoryCacheSize ?? this.maxMemoryCacheSize,
        imageQuality: imageQuality ?? this.imageQuality,
        videoBufferSize: videoBufferSize ?? this.videoBufferSize,
        optimizationLevel: optimizationLevel ?? this.optimizationLevel,
      );
}

class PerformanceManager {
  static final PerformanceManager _instance = PerformanceManager._internal();
  factory PerformanceManager() => _instance;
  PerformanceManager._internal();

  final StreamController<PerformanceMetrics> _metricsController =
      StreamController<PerformanceMetrics>.broadcast();
  final StreamController<PerformanceOptimization> _optimizationController =
      StreamController<PerformanceOptimization>.broadcast();

  Timer? _monitoringTimer;
  final List<PerformanceMetrics> _metricsHistory = [];
  PerformanceOptimization _currentOptimization = const PerformanceOptimization();
  bool _isMonitoring = false;
  int _maxHistorySize = 1000;

  // Getters
  Stream<PerformanceMetrics> get metricsStream => _metricsController.stream;
  Stream<PerformanceOptimization> get optimizationStream =>
      _optimizationController.stream;
  PerformanceOptimization get currentOptimization => _currentOptimization;
  List<PerformanceMetrics> get metricsHistory => List.unmodifiable(_metricsHistory);
  bool get isMonitoring => _isMonitoring;

  Future<void> initialize() async {
    await _loadOptimizationSettings();
    _startMemoryMonitoring();
  }

  Future<void> startPerformanceMonitoring() async {
    if (_isMonitoring) return;
    
    _isMonitoring = true;
    _monitoringTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      _collectMetrics();
    });
  }

  void stopPerformanceMonitoring() {
    _isMonitoring = false;
    _monitoringTimer?.cancel();
    _monitoringTimer = null;
  }

  Future<void> updateOptimization(PerformanceOptimization optimization) async {
    _currentOptimization = optimization;
    _optimizationController.add(optimization);
    await _saveOptimizationSettings();
    _applyOptimizations();
  }

  Future<void> collectMetrics() async {
    if (!_isMonitoring) return;
    await _collectMetrics();
  }

  Future<void> _collectMetrics() async {
    try {
      final memoryUsage = await _getMemoryUsage();
      final cpuUsage = await _getCpuUsage();
      final networkLatency = await _getNetworkLatency();
      final renderingTime = _getRenderingTime();
      
      final metrics = PerformanceMetrics(
        memoryUsageMB: memoryUsage,
        cpuUsage: cpuUsage,
        networkLatencyMs: networkLatency,
        renderingTimeMs: renderingTime,
        appStartupTimeMs: 0, // Will be set during app startup
        pageLoadTimeMs: 0, // Will be set during page navigation
        videoBufferingTimeMs: 0, // Will be set during video playback
        timestamp: DateTime.now(),
      );

      _addMetricsToHistory(metrics);
      _metricsController.add(metrics);
      
      // Check if optimization is needed
      _checkPerformanceThresholds(metrics);
    } catch (e) {
      if (kDebugMode) {
        print('Error collecting metrics: $e');
      }
    }
  }

  void _addMetricsToHistory(PerformanceMetrics metrics) {
    _metricsHistory.add(metrics);
    
    // Keep history manageable
    if (_metricsHistory.length > _maxHistorySize) {
      _metricsHistory.removeAt(0);
    }
  }

  void _checkPerformanceThresholds(PerformanceMetrics metrics) {
    // Check memory usage
    if (metrics.memoryUsageMB > _currentOptimization.maxMemoryCacheSize * 0.9) {
      _triggerMemoryOptimization();
    }
    
    // Check CPU usage
    if (metrics.cpuUsage > 80) {
      _triggerCpuOptimization();
    }
    
    // Check network latency
    if (metrics.networkLatencyMs > 1000) {
      _triggerNetworkOptimization();
    }
    
    // Check rendering time
    if (metrics.renderingTimeMs > 16.67) { // More than 60 FPS threshold
      _triggerRenderingOptimization();
    }
  }

  void _triggerMemoryOptimization() {
    if (kDebugMode) {
      print('Triggering memory optimization');
    }
    
    // This would integrate with MemoryOptimizer
    // For now, we'll just suggest cleanup
  }

  void _triggerCpuOptimization() {
    if (kDebugMode) {
      print('Triggering CPU optimization');
    }
    
    // Reduce processing load
    // Optimize algorithms
  }

  void _triggerNetworkOptimization() {
    if (kDebugMode) {
      print('Triggering network optimization');
    }
    
    // Enable compression
    // Reduce request frequency
  }

  void _triggerRenderingOptimization() {
    if (kDebugMode) {
      print('Triggering rendering optimization');
    }
    
    // Reduce animation quality
    // Disable visual effects
  }

  Future<double> _getMemoryUsage() async {
    try {
      if (Platform.isAndroid || Platform.isIOS) {
        // Use Flutter's memory info if available
        final binding = WidgetsBinding.instance;
        if (binding != null) {
          // Estimate memory usage based on image cache and other factors
          final imageCache = PaintingBinding.instance.imageCache;
          final cacheSize = imageCache?.currentSizeBytes ?? 0;
          return cacheSize / (1024 * 1024); // Convert to MB
        }
      }
      
      // Fallback: return estimated memory usage
      return 50.0; // Default 50MB estimate
    } catch (e) {
      if (kDebugMode) {
        print('Error getting memory usage: $e');
      }
      return 0.0;
    }
  }

  Future<double> _getCpuUsage() async {
    try {
      // CPU usage is difficult to measure accurately in Flutter
      // This is a simplified estimation based on frame timing
      if (WidgetsBinding.instance != null) {
        final frameTime = _getRenderingTime();
        // Rough estimation: high rendering time suggests high CPU usage
        return (frameTime / 16.67).clamp(0.0, 1.0); // 16.67ms = 60fps
      }
      return 0.0;
    } catch (e) {
      if (kDebugMode) {
        print('Error getting CPU usage: $e');
      }
      return 0.0;
    }
  }

  Future<int> _getNetworkLatency() async {
    try {
      // Simple network latency measurement
      final stopwatch = Stopwatch()..start();
      
      // Try to connect to a reliable endpoint (Google DNS)
      try {
        final socket = await Socket.connect('8.8.8.8', 53, timeout: const Duration(seconds: 3));
        await socket.close();
        stopwatch.stop();
        return stopwatch.elapsedMilliseconds;
      } catch (e) {
        // If connection fails, return a high latency value
        return 1000; // 1 second as indication of poor connectivity
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error measuring network latency: $e');
      }
      return 0;
    }
  }

  double _getRenderingTime() {
    // This would need integration with Flutter's frame timing
    return 0;
  }

  Future<void> _loadOptimizationSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      final enableImageCaching = prefs.getBool('enableImageCaching') ?? true;
      final enableVideoPreloading = prefs.getBool('enableVideoPreloading') ?? true;
      final enableNetworkCompression = prefs.getBool('enableNetworkCompression') ?? true;
      final enableMemoryOptimization = prefs.getBool('enableMemoryOptimization') ?? true;
      final enableLazyLoading = prefs.getBool('enableLazyLoading') ?? true;
      final enableCodeSplitting = prefs.getBool('enableCodeSplitting') ?? true;
      final maxImageCacheSize = prefs.getInt('maxImageCacheSize') ?? 100;
      final maxVideoCacheSize = prefs.getInt('maxVideoCacheSize') ?? 500;
      final maxMemoryCacheSize = prefs.getInt('maxMemoryCacheSize') ?? 200;
      final imageQuality = prefs.getInt('imageQuality') ?? 80;
      final videoBufferSize = prefs.getInt('videoBufferSize') ?? (1024 * 1024 * 10);
      
      _currentOptimization = PerformanceOptimization(
        enableImageCaching: enableImageCaching,
        enableVideoPreloading: enableVideoPreloading,
        enableNetworkCompression: enableNetworkCompression,
        enableMemoryOptimization: enableMemoryOptimization,
        enableLazyLoading: enableLazyLoading,
        enableCodeSplitting: enableCodeSplitting,
        maxImageCacheSize: maxImageCacheSize,
        maxVideoCacheSize: maxVideoCacheSize,
        maxMemoryCacheSize: maxMemoryCacheSize,
        imageQuality: imageQuality,
        videoBufferSize: videoBufferSize,
      );
    } catch (e) {
      if (kDebugMode) {
        print('Error loading optimization settings: $e');
      }
    }
  }

  Future<void> _saveOptimizationSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      await prefs.setBool('enableImageCaching', _currentOptimization.enableImageCaching);
      await prefs.setBool('enableVideoPreloading', _currentOptimization.enableVideoPreloading);
      await prefs.setBool('enableNetworkCompression', _currentOptimization.enableNetworkCompression);
      await prefs.setBool('enableMemoryOptimization', _currentOptimization.enableMemoryOptimization);
      await prefs.setBool('enableLazyLoading', _currentOptimization.enableLazyLoading);
      await prefs.setBool('enableCodeSplitting', _currentOptimization.enableCodeSplitting);
      await prefs.setInt('maxImageCacheSize', _currentOptimization.maxImageCacheSize);
      await prefs.setInt('maxVideoCacheSize', _currentOptimization.maxVideoCacheSize);
      await prefs.setInt('maxMemoryCacheSize', _currentOptimization.maxMemoryCacheSize);
      await prefs.setInt('imageQuality', _currentOptimization.imageQuality);
      await prefs.setInt('videoBufferSize', _currentOptimization.videoBufferSize);
    } catch (e) {
      if (kDebugMode) {
        print('Error saving optimization settings: $e');
      }
    }
  }

  void _applyOptimizations() {
    // Apply the current optimization settings
    // This would integrate with other parts of the app
  }

  void _startMemoryMonitoring() {
    // Monitor memory usage and trigger cleanup when needed
    Timer.periodic(const Duration(seconds: 30), (timer) async {
      if (!_isMonitoring) return;
      
      try {
        final memoryUsage = await _getMemoryUsage();
        
        // Trigger emergency cleanup if memory usage is high
        if (memoryUsage > (_currentOptimization.maxMemoryCacheSize * 0.8)) {
          await performEmergencyCleanup();
        }
      } catch (e) {
        if (kDebugMode) {
          print('Error in memory monitoring: $e');
        }
      }
    });
  }

  Map<String, dynamic> getPerformanceReport() {
    return {
      'current_metrics': _metricsHistory.isNotEmpty ? _metricsHistory.last.toJson() : null,
      'optimization': {
        'level': _currentOptimization.optimizationLevel.name,
        'settings': {
          'image_caching': _currentOptimization.enableImageCaching,
          'video_preloading': _currentOptimization.enableVideoPreloading,
          'memory_optimization': _currentOptimization.enableMemoryOptimization,
          'lazy_loading': _currentOptimization.enableLazyLoading,
        },
      },
      'monitoring': {
        'is_active': _isMonitoring,
        'history_size': _metricsHistory.length,
      },
    };
  }

  void dispose() {
    stopPerformanceMonitoring();
    _metricsController.close();
    _optimizationController.close();
  }
}