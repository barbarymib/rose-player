import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'performance_manager.dart';

/// Widget that displays real-time performance metrics
class PerformanceMonitorWidget extends StatefulWidget {
  final bool showDetailedMetrics;
  final bool showGraph;
  final Color primaryColor;
  final Color backgroundColor;

  const PerformanceMonitorWidget({
    Key? key,
    this.showDetailedMetrics = false,
    this.showGraph = false,
    this.primaryColor = Colors.blue,
    this.backgroundColor = Colors.black87,
  }) : super(key: key);

  @override
  State<PerformanceMonitorWidget> createState() => _PerformanceMonitorWidgetState();
}

class _PerformanceMonitorWidgetState extends State<PerformanceMonitorWidget> {
  final PerformanceManager _performanceManager = PerformanceManager();
  PerformanceMetrics? _currentMetrics;
  StreamSubscription<PerformanceMetrics>? _metricsSubscription;
  final List<PerformanceMetrics> _metricsHistory = [];
  final int _maxHistoryLength = 50;

  @override
  void initState() {
    super.initState();
    _initializePerformanceMonitoring();
  }

  void _initializePerformanceMonitoring() async {
    await _performanceManager.initialize();
    _performanceManager.startPerformanceMonitoring();
    
    _metricsSubscription = _performanceManager.metricsStream.listen((metrics) {
      if (mounted) {
        setState(() {
          _currentMetrics = metrics;
          _metricsHistory.add(metrics);
          if (_metricsHistory.length > _maxHistoryLength) {
            _metricsHistory.removeAt(0);
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _metricsSubscription?.cancel();
    _performanceManager.stopPerformanceMonitoring();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_currentMetrics == null) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(8.0),
      decoration: BoxDecoration(
        color: widget.backgroundColor,
        borderRadius: BorderRadius.circular(8.0),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildBasicMetrics(),
          if (widget.showDetailedMetrics) _buildDetailedMetrics(),
          if (widget.showGraph) _buildPerformanceGraph(),
        ],
      ),
    );
  }

  Widget _buildBasicMetrics() {
    final metrics = _currentMetrics!;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildMetricChip(
          'Memory',
          '${metrics.memoryUsageMB.toStringAsFixed(1)} MB',
          _getMemoryColor(metrics.memoryUsageMB),
        ),
        const SizedBox(width: 8),
        _buildMetricChip(
          'CPU',
          '${(metrics.cpuUsage * 100).toStringAsFixed(0)}%',
          _getCpuColor(metrics.cpuUsage),
        ),
        const SizedBox(width: 8),
        _buildMetricChip(
          'Network',
          '${metrics.networkLatencyMs}ms',
          _getNetworkColor(metrics.networkLatencyMs),
        ),
      ],
    );
  }

  Widget _buildDetailedMetrics() {
    final metrics = _currentMetrics!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        _buildMetricRow('Rendering Time', '${metrics.renderingTimeMs.toStringAsFixed(1)}ms'),
        _buildMetricRow('App Startup', '${metrics.appStartupTimeMs.toStringAsFixed(0)}ms'),
        _buildMetricRow('Page Load', '${metrics.pageLoadTimeMs.toStringAsFixed(0)}ms'),
        _buildMetricRow('Video Buffering', '${metrics.videoBufferingTimeMs.toStringAsFixed(0)}ms'),
      ],
    );
  }

  Widget _buildMetricRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricChip(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 10,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPerformanceGraph() {
    if (_metricsHistory.isEmpty) return const SizedBox.shrink();

    return Container(
      height: 60,
      margin: const EdgeInsets.only(top: 8),
      child: CustomPaint(
        painter: PerformanceGraphPainter(
          metricsHistory: _metricsHistory,
          primaryColor: widget.primaryColor,
        ),
      ),
    );
  }

  Color _getMemoryColor(double memoryUsage) {
    if (memoryUsage < 100) return Colors.green;
    if (memoryUsage < 200) return Colors.orange;
    return Colors.red;
  }

  Color _getCpuColor(double cpuUsage) {
    if (cpuUsage < 0.3) return Colors.green;
    if (cpuUsage < 0.7) return Colors.orange;
    return Colors.red;
  }

  Color _getNetworkColor(int latency) {
    if (latency < 100) return Colors.green;
    if (latency < 300) return Colors.orange;
    return Colors.red;
  }
}

/// Custom painter for performance graph
class PerformanceGraphPainter extends CustomPainter {
  final List<PerformanceMetrics> metricsHistory;
  final Color primaryColor;

  PerformanceGraphPainter({
    required this.metricsHistory,
    required this.primaryColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (metricsHistory.isEmpty) return;

    final paint = Paint()
      ..color = primaryColor
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final path = Path();
    
    // Draw memory usage graph
    final maxMemory = 300.0; // Max memory in MB
    final width = size.width;
    final height = size.height;

    for (int i = 0; i < metricsHistory.length; i++) {
      final x = (i / (metricsHistory.length - 1)) * width;
      final normalizedMemory = (metricsHistory[i].memoryUsageMB / maxMemory).clamp(0.0, 1.0);
      final y = height - (normalizedMemory * height);

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(path, paint);

    // Draw grid lines
    final gridPaint = Paint()
      ..color = Colors.white24
      ..strokeWidth = 0.5;

    // Horizontal grid lines
    for (int i = 0; i <= 4; i++) {
      final y = (i / 4) * height;
      canvas.drawLine(Offset(0, y), Offset(width, y), gridPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return true; // Always repaint for real-time updates
  }
}

/// Widget that optimizes its child's performance
class PerformanceOptimizedWidget extends StatefulWidget {
  final Widget child;
  final bool enableLazyLoading;
  final bool enableMemoryOptimization;
  final VoidCallback? onPerformanceOptimized;

  const PerformanceOptimizedWidget({
    Key? key,
    required this.child,
    this.enableLazyLoading = true,
    this.enableMemoryOptimization = true,
    this.onPerformanceOptimized,
  }) : super(key: key);

  @override
  State<PerformanceOptimizedWidget> createState() => _PerformanceOptimizedWidgetState();
}

class _PerformanceOptimizedWidgetState extends State<PerformanceOptimizedWidget> {
  final PerformanceManager _performanceManager = PerformanceManager();
  bool _isOptimized = false;

  @override
  void initState() {
    super.initState();
    _applyPerformanceOptimizations();
  }

  void _applyPerformanceOptimizations() async {
    await _performanceManager.initialize();
    
    if (widget.enableMemoryOptimization) {
      await _performanceManager.collectMetrics();
    }

    setState(() {
      _isOptimized = true;
    });

    widget.onPerformanceOptimized?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isOptimized) {
      return const Center(child: CircularProgressIndicator());
    }

    return widget.child;
  }
}

/// Mixin for performance-aware state management
mixin PerformanceAwareState<T extends StatefulWidget> on State<T> {
  final PerformanceManager _performanceManager = PerformanceManager();
  Timer? _performanceTimer;

  @override
  void initState() {
    super.initState();
    _startPerformanceMonitoring();
  }

  void _startPerformanceMonitoring() {
    // Monitor performance periodically
    _performanceTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      if (mounted) {
        _performanceManager.collectMetrics();
      }
    });
  }

  @override
  void dispose() {
    _performanceTimer?.cancel();
    super.dispose();
  }

  /// Call this when starting an expensive operation
  void startPerformanceOperation(String operationName) {
    if (kDebugMode) {
      print('Starting performance operation: $operationName');
    }
  }

  /// Call this when completing an expensive operation
  void endPerformanceOperation(String operationName) {
    if (kDebugMode) {
      print('Completed performance operation: $operationName');
    }
  }
}