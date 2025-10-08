import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class MemoryOptimizer {
  static final MemoryOptimizer _instance = MemoryOptimizer._internal();
  factory MemoryOptimizer() => _instance;
  MemoryOptimizer._internal();

  final StreamController<MemoryInfo> _memoryInfoController =
      StreamController<MemoryInfo>.broadcast();
  
  Timer? _monitoringTimer;
  Timer? _gcTimer;
  final List<MemoryInfo> _memoryHistory = [];
  
  int _maxMemoryUsageMB = 150; // Default max memory usage
  double _memoryWarningThreshold = 0.8; // 80% of max
  bool _isMonitoring = false;
  bool _autoGCEnabled = true;
  Duration _gcInterval = const Duration(minutes: 5);
  Duration _monitoringInterval = const Duration(seconds: 10);

  // Memory pressure handling
  final Map<String, WeakReference<Object>> _managedObjects = {};
  final List<VoidCallback> _memoryPressureListeners = [];

  // Getters
  Stream<MemoryInfo> get memoryInfoStream => _memoryInfoController.stream;
  bool get isMonitoring => _isMonitoring;
  bool get autoGCEnabled => _autoGCEnabled;
  int get maxMemoryUsageMB => _maxMemoryUsageMB;
  double get memoryWarningThreshold => _memoryWarningThreshold;

  Future<void> initialize({
    int? maxMemoryUsageMB,
    double? memoryWarningThreshold,
    bool? autoGCEnabled,
    Duration? gcInterval,
    Duration? monitoringInterval,
  }) async {
    if (maxMemoryUsageMB != null) {
      _maxMemoryUsageMB = maxMemoryUsageMB;
    }
    if (memoryWarningThreshold != null) {
      _memoryWarningThreshold = memoryWarningThreshold;
    }
    if (autoGCEnabled != null) {
      _autoGCEnabled = autoGCEnabled;
    }
    if (gcInterval != null) {
      _gcInterval = gcInterval;
    }
    if (monitoringInterval != null) {
      _monitoringInterval = monitoringInterval;
    }

    if (kDebugMode) {
      print('MemoryOptimizer initialized with max memory: ${_maxMemoryUsageMB}MB');
    }
  }

  Future<void> startMemoryMonitoring() async {
    if (_isMonitoring) return;
    
    _isMonitoring = true;
    
    _monitoringTimer = Timer.periodic(_monitoringInterval, (timer) {
      _collectMemoryInfo();
    });

    if (_autoGCEnabled) {
      _gcTimer = Timer.periodic(_gcInterval, (timer) {
        _performGarbageCollection();
      });
    }

    if (kDebugMode) {
      print('Memory monitoring started');
    }
  }

  void stopMemoryMonitoring() {
    _isMonitoring = false;
    _monitoringTimer?.cancel();
    _gcTimer?.cancel();
    
    if (kDebugMode) {
      print('Memory monitoring stopped');
    }
  }

  void registerMemoryPressureListener(VoidCallback listener) {
    _memoryPressureListeners.add(listener);
  }

  void unregisterMemoryPressureListener(VoidCallback listener) {
    _memoryPressureListeners.remove(listener);
  }

  void registerManagedObject(String id, Object object) {
    _managedObjects[id] = WeakReference(object);
  }

  void unregisterManagedObject(String id) {
    _managedObjects.remove(id);
  }

  void _collectMemoryInfo() {
    try {
      final currentMemory = _getCurrentMemoryUsage();
      final memoryInfo = MemoryInfo(
        currentUsageMB: currentMemory,
        maxUsageMB: _maxMemoryUsageMB,
        timestamp: DateTime.now(),
        isUnderPressure: currentMemory > (_maxMemoryUsageMB * _memoryWarningThreshold),
      );

      _addToHistory(memoryInfo);
      _memoryInfoController.add(memoryInfo);

      // Check for memory pressure
      if (memoryInfo.isUnderPressure) {
        _handleMemoryPressure();
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error collecting memory info: $e');
      }
    }
  }

  int _getCurrentMemoryUsage() {
    try {
      // Get current RSS (Resident Set Size)
      final currentRss = ProcessInfo.currentRss;
      return (currentRss / (1024 * 1024)).round(); // Convert to MB
    } catch (e) {
      if (kDebugMode) {
        print('Error getting current memory usage: $e');
      }
      return 0;
    }
  }

  void _addToHistory(MemoryInfo info) {
    _memoryHistory.add(info);
    
    // Keep history manageable (last 100 entries)
    if (_memoryHistory.length > 100) {
      _memoryHistory.removeAt(0);
    }
  }

  void _handleMemoryPressure() {
    if (kDebugMode) {
      print('Memory pressure detected, triggering cleanup');
    }

    // Notify listeners
    for (final listener in _memoryPressureListeners) {
      try {
        listener();
      } catch (e) {
        if (kDebugMode) {
          print('Error in memory pressure listener: $e');
        }
      }
    }

    // Perform automatic cleanup
    _performEmergencyCleanup();
  }

  void _performEmergencyCleanup() {
    try {
      // Clear managed objects that are no longer referenced
      _cleanupManagedObjects();
      
      // Trigger garbage collection
      _performGarbageCollection();
      
      // Reduce memory usage by clearing caches
      _reduceMemoryUsage();
      
    } catch (e) {
      if (kDebugMode) {
        print('Error during emergency cleanup: $e');
      }
    }
  }

  void _cleanupManagedObjects() {
    final expiredIds = <String>[];
    
    for (final entry in _managedObjects.entries) {
      final weakRef = entry.value;
      if (weakRef.target == null) {
        expiredIds.add(entry.key);
      }
    }
    
    for (final id in expiredIds) {
      _managedObjects.remove(id);
    }
    
    if (kDebugMode && expiredIds.isNotEmpty) {
      print('Cleaned up ${expiredIds.length} expired managed objects');
    }
  }

  void _performGarbageCollection() {
    try {
      // Trigger Dart garbage collection by creating and disposing objects
      final tempList = List.generate(1000, (index) => 'temp_$index');
      tempList.clear();
      
      // Suggest garbage collection (not guaranteed)
      if (kDebugMode) {
        print('Garbage collection suggested');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error during garbage collection: $e');
      }
    }
  }

  void _reduceMemoryUsage() {
    try {
      // This would integrate with other managers to clear caches
      // For now, we'll just suggest cleanup
      if (kDebugMode) {
        print('Memory usage reduction suggested');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error reducing memory usage: $e');
      }
    }
  }

  Future<void> forceCleanup() async {
    if (kDebugMode) {
      print('Force cleanup initiated');
    }
    
    _performEmergencyCleanup();
    
    // Wait a bit for garbage collection
    await Future.delayed(const Duration(milliseconds: 100));
    
    _collectMemoryInfo();
  }

  MemoryInfo? getLatestMemoryInfo() {
    return _memoryHistory.isEmpty ? null : _memoryHistory.last;
  }

  List<MemoryInfo> getMemoryHistory() {
    return List.unmodifiable(_memoryHistory);
  }

  Map<String, dynamic> getMemoryStats() {
    if (_memoryHistory.isEmpty) {
      return {};
    }

    final recent = _memoryHistory.take(10).toList();
    final avgUsage = recent.map((m) => m.currentUsageMB).reduce((a, b) => a + b) / recent.length;
    final maxUsage = recent.map((m) => m.currentUsageMB).reduce(math.max);
    final minUsage = recent.map((m) => m.currentUsageMB).reduce(math.min);

    return {
      'averageUsageMB': avgUsage.round(),
      'maxUsageMB': maxUsage,
      'minUsageMB': minUsage,
      'currentUsageMB': _getCurrentMemoryUsage(),
      'maxAllowedMB': _maxMemoryUsageMB,
      'usagePercentage': (_getCurrentMemoryUsage() / _maxMemoryUsageMB * 100).round(),
      'isUnderPressure': _getCurrentMemoryUsage() > (_maxMemoryUsageMB * _memoryWarningThreshold),
      'managedObjects': _managedObjects.length,
      'pressureListeners': _memoryPressureListeners.length,
    };
  }

  void dispose() {
    stopMemoryMonitoring();
    _memoryInfoController.close();
    _memoryPressureListeners.clear();
    _managedObjects.clear();
  }
}

class MemoryInfo {
  final int currentUsageMB;
  final int maxUsageMB;
  final DateTime timestamp;
  final bool isUnderPressure;

  const MemoryInfo({
    required this.currentUsageMB,
    required this.maxUsageMB,
    required this.timestamp,
    required this.isUnderPressure,
  });

  double get usagePercentage => (currentUsageMB / maxUsageMB * 100);
  int get availableMemoryMB => maxUsageMB - currentUsageMB;
  bool get isWarningLevel => usagePercentage > 80;
  bool get isCriticalLevel => usagePercentage > 90;

  Map<String, dynamic> toJson() => {
    'currentUsageMB': currentUsageMB,
    'maxUsageMB': maxUsageMB,
    'timestamp': timestamp.toIso8601String(),
    'isUnderPressure': isUnderPressure,
    'usagePercentage': usagePercentage,
    'availableMemoryMB': availableMemoryMB,
    'isWarningLevel': isWarningLevel,
    'isCriticalLevel': isCriticalLevel,
  };
}