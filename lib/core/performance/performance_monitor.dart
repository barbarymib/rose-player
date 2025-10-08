import 'dart:async';
import 'dart:collection';
import 'package:flutter/foundation.dart';

/// Monitors app performance and provides metrics
class PerformanceMonitor {
  static final PerformanceMonitor _instance = PerformanceMonitor._internal();
  factory PerformanceMonitor() => _instance;
  PerformanceMonitor._internal();

  final Queue<PerformanceMetric> _metrics = Queue();
  final StreamController<PerformanceMetric> _metricStream = StreamController.broadcast();
  final Map<String, Stopwatch> _timers = {};
  final Map<String, int> _counters = {};
  
  static const int _maxMetrics = 1000;
  static const Duration _metricRetentionTime = Duration(minutes: 15);
  
  Timer? _cleanupTimer;
  bool _isEnabled = true;
  bool _isInitialized = false;

  /// Initialize the performance monitor
  void initialize({bool enabled = true}) {
    if (_isInitialized) return;
    
    _isEnabled = enabled;
    _cleanupTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      _cleanupOldMetrics();
    });
    
    _isInitialized = true;
    
    if (_isEnabled && kDebugMode) {
      print('PerformanceMonitor initialized');
    }
  }

  /// Dispose resources
  void dispose() {
    _cleanupTimer?.cancel();
    _metricStream.close();
    _timers.clear();
    _counters.clear();
    _metrics.clear();
    _isInitialized = false;
  }

  /// Enable/disable monitoring
  void setEnabled(bool enabled) {
    _isEnabled = enabled;
  }

  /// Record a performance metric
  void recordMetric({
    required String name,
    required double value,
    String? category,
    Map<String, dynamic>? metadata,
  }) {
    if (!_isEnabled || !_isInitialized) return;

    final metric = PerformanceMetric(
      name: name,
      value: value,
      category: category ?? 'general',
      timestamp: DateTime.now(),
      metadata: metadata ?? {},
    );

    _metrics.add(metric);
    _metricStream.add(metric);

    // Limit metrics queue size
    if (_metrics.length > _maxMetrics) {
      _metrics.removeFirst();
    }

    if (kDebugMode) {
      print('PerformanceMetric: ${metric.name} = ${metric.value.toStringAsFixed(2)}ms');
    }
  }

  /// Start timing an operation
  void startTimer(String name) {
    if (!_isEnabled || !_isInitialized) return;

    _timers[name] = Stopwatch()..start();
  }

  /// End timing an operation and record the metric
  void endTimer(String name, {String? category, Map<String, dynamic>? metadata}) {
    if (!_isEnabled || !_isInitialized) return;

    final timer = _timers[name];
    if (timer != null) {
      timer.stop();
      final duration = timer.elapsedMicroseconds / 1000.0; // Convert to milliseconds
      
      recordMetric(
        name: '${name}_duration',
        value: duration,
        category: category ?? 'timing',
        metadata: metadata,
      );

      _timers.remove(name);
    }
  }

  /// Increment a counter
  void incrementCounter(String name, {int amount = 1}) {
    if (!_isEnabled || !_isInitialized) return;

    _counters[name] = (_counters[name] ?? 0) + amount;
  }

  /// Get current counter value
  int getCounter(String name) {
    return _counters[name] ?? 0;
  }

  /// Reset a counter
  void resetCounter(String name) {
    _counters.remove(name);
  }

  /// Record memory usage
  void recordMemoryUsage() {
    if (!_isEnabled || !_isInitialized) return;

    final currentMemory = _getCurrentMemoryUsage();
    final totalMemory = _getTotalMemory();

    recordMetric(
      name: 'memory_usage',
      value: currentMemory.toDouble(),
      category: 'memory',
      metadata: {
        'total_memory': totalMemory,
        'memory_percentage': (currentMemory / totalMemory) * 100,
      },
    );
  }

  /// Record frame rate
  void recordFrameRate(double fps) {
    if (!_isEnabled || !_isInitialized) return;

    recordMetric(
      name: 'frame_rate',
      value: fps,
      category: 'performance',
      metadata: {
        'target_fps': 60.0,
        'fps_percentage': (fps / 60.0) * 100,
      },
    );
  }

  /// Record network request performance
  void recordNetworkRequest({
    required String url,
    required String method,
    required int statusCode,
    required double duration,
    required int responseSize,
  }) {
    if (!_isEnabled || !_isInitialized) return;

    recordMetric(
      name: 'network_request',
      value: duration,
      category: 'network',
      metadata: {
        'url': url,
        'method': method,
        'status_code': statusCode,
        'response_size': responseSize,
        'speed_kbps': (responseSize / duration) * 8, // kbps
      },
    );
  }

  /// Record EPG loading performance
  void recordEpgLoading({
    required int channelCount,
    required int programCount,
    required double duration,
    required String dataSource,
  }) {
    if (!_isEnabled || !_isInitialized) return;

    recordMetric(
      name: 'epg_loading',
      value: duration,
      category: 'epg',
      metadata: {
        'channel_count': channelCount,
        'program_count': programCount,
        'data_source': dataSource,
        'channels_per_second': channelCount / (duration / 1000),
        'programs_per_second': programCount / (duration / 1000),
      },
    );
  }

  /// Record player performance
  void recordPlayerPerformance({
    required String event,
    required double duration,
    String? videoUrl,
    String? quality,
    Map<String, dynamic>? additionalData,
  }) {
    if (!_isEnabled || !_isInitialized) return;

    recordMetric(
      name: 'player_$event',
      value: duration,
      category: 'player',
      metadata: {
        'video_url': videoUrl,
        'quality': quality,
        ...?additionalData,
      },
    );
  }

  /// Get performance summary
  PerformanceSummary getPerformanceSummary({
    String? category,
    Duration? timeWindow,
  }) {
    final now = DateTime.now();
    final cutoffTime = timeWindow != null ? now.subtract(timeWindow) : null;

    final filteredMetrics = _metrics.where((metric) {
      if (category != null && metric.category != category) return false;
      if (cutoffTime != null && metric.timestamp.isBefore(cutoffTime)) return false;
      return true;
    }).toList();

    if (filteredMetrics.isEmpty) {
      return PerformanceSummary.empty();
    }

    final values = filteredMetrics.map((m) => m.value).toList()..sort();
    final total = values.reduce((a, b) => a + b);
    final count = values.length;

    return PerformanceSummary(
      totalMetrics: count,
      average: total / count,
      minimum: values.first,
      maximum: values.last,
      median: count % 2 == 0
          ? (values[count ~/ 2 - 1] + values[count ~/ 2]) / 2
          : values[count ~/ 2],
      p95: values[(count * 0.95).floor()],
      p99: values[(count * 0.99).floor()],
      category: category,
      timeWindow: timeWindow,
    );
  }

  /// Get metrics stream
  Stream<PerformanceMetric> get metricStream => _metricStream.stream;

  /// Get all metrics
  List<PerformanceMetric> getAllMetrics() {
    return List.from(_metrics);
  }

  /// Get metrics by category
  List<PerformanceMetric> getMetricsByCategory(String category) {
    return _metrics.where((metric) => metric.category == category).toList();
  }

  /// Get metrics by name
  List<PerformanceMetric> getMetricsByName(String name) {
    return _metrics.where((metric) => metric.name == name).toList();
  }

  /// Export performance data
  Map<String, dynamic> exportPerformanceData() {
    return {
      'metrics': _metrics.map((m) => m.toJson()).toList(),
      'counters': Map<String, int>.from(_counters),
      'summary': getPerformanceSummary().toJson(),
      'export_time': DateTime.now().toIso8601String(),
    };
  }

  /// Cleanup old metrics
  void _cleanupOldMetrics() {
    final cutoffTime = DateTime.now().subtract(_metricRetentionTime);
    
    while (_metrics.isNotEmpty && _metrics.first.timestamp.isBefore(cutoffTime)) {
      _metrics.removeFirst();
    }
  }

  /// Get current memory usage in MB
  int _getCurrentMemoryUsage() {
    // This is a simplified implementation
    // In a real app, you might use platform-specific APIs
    return ProcessInfo.currentRss ~/ (1024 * 1024);
  }

  /// Get total available memory in MB
  int _getTotalMemory() {
    // This is a simplified implementation
    // In a real app, you might use platform-specific APIs
    return 4096; // Assume 4GB for now
  }
}

/// Performance metric data
class PerformanceMetric {
  final String name;
  final double value;
  final String category;
  final DateTime timestamp;
  final Map<String, dynamic> metadata;

  PerformanceMetric({
    required this.name,
    required this.value,
    required this.category,
    required this.timestamp,
    required this.metadata,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'value': value,
      'category': category,
      'timestamp': timestamp.toIso8601String(),
      'metadata': metadata,
    };
  }
}

/// Performance summary statistics
class PerformanceSummary {
  final int totalMetrics;
  final double average;
  final double minimum;
  final double maximum;
  final double median;
  final double p95;
  final double p99;
  final String? category;
  final Duration? timeWindow;

  PerformanceSummary({
    required this.totalMetrics,
    required this.average,
    required this.minimum,
    required this.maximum,
    required this.median,
    required this.p95,
    required this.p99,
    this.category,
    this.timeWindow,
  });

  factory PerformanceSummary.empty() {
    return PerformanceSummary(
      totalMetrics: 0,
      average: 0.0,
      minimum: 0.0,
      maximum: 0.0,
      median: 0.0,
      p95: 0.0,
      p99: 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'total_metrics': totalMetrics,
      'average': average,
      'minimum': minimum,
      'maximum': maximum,
      'median': median,
      'p95': p95,
      'p99': p99,
      'category': category,
      'time_window': timeWindow?.inMilliseconds,
    };
  }
}

/// Widget performance tracker
class WidgetPerformanceTracker {
  final PerformanceMonitor _monitor = PerformanceMonitor();
  final Map<String, Stopwatch> _widgetTimers = {};

  /// Track widget build time
  T trackWidgetBuild<T>({
    required String widgetName,
    required T Function() buildFunction,
  }) {
    _monitor.startTimer('widget_${widgetName}_build');
    
    try {
      final result = buildFunction();
      _monitor.endTimer('widget_${widgetName}_build', category: 'widget');
      return result;
    } catch (error) {
      _monitor.endTimer('widget_${widgetName}_build', category: 'widget');
      rethrow;
    }
  }

  /// Track widget update time
  T trackWidgetUpdate<T>({
    required String widgetName,
    required T Function() updateFunction,
  }) {
    _monitor.startTimer('widget_${widgetName}_update');
    
    try {
      final result = updateFunction();
      _monitor.endTimer('widget_${widgetName}_update', category: 'widget');
      return result;
    } catch (error) {
      _monitor.endTimer('widget_${widgetName}_update', category: 'widget');
      rethrow;
    }
  }
}