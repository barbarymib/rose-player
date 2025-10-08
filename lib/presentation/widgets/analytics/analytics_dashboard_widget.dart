import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rose_player/core/analytics/analytics_manager.dart';
import 'package:rose_player/core/logging/logger.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'dart:async';

/// Analytics dashboard widget for displaying usage statistics and insights
class AnalyticsDashboardWidget extends StatefulWidget {
  final bool showDetailedMetrics;
  final bool showRealTimeData;
  final Duration refreshInterval;

  const AnalyticsDashboardWidget({
    Key? key,
    this.showDetailedMetrics = true,
    this.showRealTimeData = true,
    this.refreshInterval = const Duration(minutes: 1),
  }) : super(key: key);

  @override
  State<AnalyticsDashboardWidget> createState() => _AnalyticsDashboardWidgetState();
}

class _AnalyticsDashboardWidgetState extends State<AnalyticsDashboardWidget> {
  final AnalyticsManager _analyticsManager = AnalyticsManager();
  final Logger _logger = Logger();
  
  Map<String, dynamic> _analyticsSummary = {};
  List<AnalyticsEvent> _recentEvents = [];
  Map<String, int> _eventTypeCounts = {};
  Map<String, double> _performanceMetrics = {};
  bool _isLoading = true;
  String? _error;
  
  Timer? _refreshTimer;
  StreamSubscription<AnalyticsEvent>? _eventSubscription;

  @override
  void initState() {
    super.initState();
    _initializeAnalytics();
    _setupRealTimeUpdates();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _eventSubscription?.cancel();
    super.dispose();
  }

  Future<void> _initializeAnalytics() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final summary = await _analyticsManager.getAnalyticsSummary();
      final events = _analyticsManager.pendingEvents;
      
      // Process recent events
      final recentEvents = events.take(50).toList();
      final eventTypeCounts = <String, int>{};
      
      for (final event in events) {
        final typeName = event.type.name;
        eventTypeCounts[typeName] = (eventTypeCounts[typeName] ?? 0) + 1;
      }

      setState(() {
        _analyticsSummary = summary;
        _recentEvents = recentEvents;
        _eventTypeCounts = eventTypeCounts;
        _isLoading = false;
      });

      // Start refresh timer
      if (widget.showRealTimeData) {
        _startRefreshTimer();
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to initialize analytics dashboard', error: e, stackTrace: stackTrace);
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _setupRealTimeUpdates() {
    if (widget.showRealTimeData) {
      _eventSubscription = _analyticsManager.eventStream.listen((event) {
        if (mounted) {
          setState(() {
            _recentEvents.insert(0, event);
            if (_recentEvents.length > 50) {
              _recentEvents.removeLast();
            }
            
            final typeName = event.type.name;
            _eventTypeCounts[typeName] = (_eventTypeCounts[typeName] ?? 0) + 1;
          });
        }
      });
    }
  }

  void _startRefreshTimer() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(widget.refreshInterval, (_) {
      if (mounted) {
        _refreshAnalytics();
      }
    });
  }

  Future<void> _refreshAnalytics() async {
    try {
      final summary = await _analyticsManager.getAnalyticsSummary();
      setState(() {
        _analyticsSummary = summary;
      });
    } catch (e) {
      _logger.error('Failed to refresh analytics', error: e);
    }
  }

  Future<void> _clearAnalyticsData() async {
    try {
      await _analyticsManager.clearAnalyticsData();
      await _initializeAnalytics();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Analytics data cleared successfully')),
        );
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to clear analytics data', error: e, stackTrace: stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to clear analytics data: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text('Error loading analytics', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(_error!, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _initializeAnalytics,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _initializeAnalytics,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeaderSection(),
            const SizedBox(height: 24),
            _buildOverviewSection(),
            const SizedBox(height: 24),
            if (widget.showDetailedMetrics) ...[
              _buildEventTypesChart(),
              const SizedBox(height: 24),
              _buildRecentEventsSection(),
              const SizedBox(height: 24),
              _buildPerformanceMetricsSection(),
            ],
            const SizedBox(height: 32),
            _buildActionsSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderSection() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.analytics, size: 32, color: Colors.blue),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Analytics Dashboard',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Real-time usage statistics and insights',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            if (widget.showRealTimeData)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.green[100],
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Colors.green,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Live',
                      style: TextStyle(
                        color: Colors.green[800],
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewSection() {
    final isEnabled = _analyticsSummary['is_enabled'] as bool? ?? false;
    final totalEvents = _analyticsSummary['total_events_tracked'] as int? ?? 0;
    final pendingEvents = _analyticsSummary['pending_events'] as int? ?? 0;
    final lastBatchSend = _analyticsSummary['last_batch_send'] as String?;

    return Row(
      children: [
        Expanded(
          child: _buildMetricCard(
            title: 'Analytics Status',
            value: isEnabled ? 'Enabled' : 'Disabled',
            icon: isEnabled ? Icons.check_circle : Icons.cancel,
            color: isEnabled ? Colors.green : Colors.red,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildMetricCard(
            title: 'Total Events',
            value: totalEvents.toString(),
            icon: Icons.event,
            color: Colors.blue,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildMetricCard(
            title: 'Pending Events',
            value: pendingEvents.toString(),
            icon: Icons.pending,
            color: Colors.orange,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildMetricCard(
            title: 'Last Batch',
            value: lastBatchSend != null 
                ? _formatTimeAgo(DateTime.parse(lastBatchSend))
                : 'Never',
            icon: Icons.schedule,
            color: Colors.purple,
          ),
        ),
      ],
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: color),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEventTypesChart() {
    if (_eventTypeCounts.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Event Types Distribution',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  'No events to display',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey[600],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final chartData = _eventTypeCounts.entries
        .map((entry) => ChartData(entry.key, entry.value))
        .toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Event Types Distribution',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 300,
              child: SfCircularChart(
                title: ChartTitle(text: 'Event Types'),
                legend: Legend(isVisible: true),
                series: <CircularSeries>[
                  PieSeries<ChartData, String>(
                    dataSource: chartData,
                    xValueMapper: (ChartData data, _) => data.category,
                    yValueMapper: (ChartData data, _) => data.value,
                    dataLabelSettings: const DataLabelSettings(isVisible: true),
                    enableTooltip: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentEventsSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Events',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${_recentEvents.length} events',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_recentEvents.isEmpty)
              Center(
                child: Text(
                  'No recent events',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey[600],
                  ),
                ),
              )
            else
              SizedBox(
                height: 200,
                child: ListView.builder(
                  itemCount: _recentEvents.length,
                  itemBuilder: (context, index) {
                    final event = _recentEvents[index];
                    return _buildEventItem(event);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEventItem(AnalyticsEvent event) {
    final timeAgo = _formatTimeAgo(event.timestamp);
    
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _getEventTypeColor(event.type),
          child: Icon(
            _getEventTypeIcon(event.type),
            color: Colors.white,
            size: 16,
          ),
        ),
        title: Text(
          event.type.name.replaceAll('_', ' ').toUpperCase(),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          timeAgo,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Colors.grey[600],
          ),
        ),
        trailing: IconButton(
          icon: const Icon(Icons.info_outline, size: 16),
          onPressed: () => _showEventDetails(event),
        ),
      ),
    );
  }

  Widget _buildPerformanceMetricsSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Performance Metrics',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            if (_performanceMetrics.isEmpty)
              Center(
                child: Text(
                  'No performance metrics available',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey[600],
                  ),
                ),
              )
            else
              Column(
                children: _performanceMetrics.entries.map((entry) {
                  return _buildMetricRow(entry.key, entry.value);
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricRow(String metric, double value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            metric.replaceAll('_', ' ').toUpperCase(),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          Text(
            value.toStringAsFixed(2),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionsSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Actions',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _clearAnalyticsData,
                    icon: const Icon(Icons.clear),
                    label: const Text('Clear Data'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _initializeAnalytics,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Refresh'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showEventDetails(AnalyticsEvent event) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(event.type.name.replaceAll('_', ' ').toUpperCase()),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow('Event ID', event.eventId),
              _buildDetailRow('Timestamp', event.timestamp.toString()),
              _buildDetailRow('Session ID', event.sessionId),
              if (event.userId != null) _buildDetailRow('User ID', event.userId!),
              _buildDetailRow('Device ID', event.deviceId),
              if (event.properties.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  'Properties:',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                ...event.properties.entries.map((entry) {
                  return _buildDetailRow(entry.key, entry.value.toString());
                }).toList(),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Color _getEventTypeColor(AnalyticsEventType type) {
    switch (type) {
      case AnalyticsEventType.appLaunch:
      case AnalyticsEventType.appInitialized:
        return Colors.green;
      case AnalyticsEventType.contentPlayback:
        return Colors.blue;
      case AnalyticsEventType.contentDownload:
        return Colors.orange;
      case AnalyticsEventType.error:
        return Colors.red;
      case AnalyticsEventType.search:
        return Colors.purple;
      case AnalyticsEventType.userInteraction:
        return Colors.teal;
      case AnalyticsEventType.performance:
        return Colors.indigo;
      default:
        return Colors.grey;
    }
  }

  IconData _getEventTypeIcon(AnalyticsEventType type) {
    switch (type) {
      case AnalyticsEventType.appLaunch:
      case AnalyticsEventType.appInitialized:
        return Icons.play_arrow;
      case AnalyticsEventType.contentPlayback:
        return Icons.play_circle;
      case AnalyticsEventType.contentDownload:
        return Icons.download;
      case AnalyticsEventType.error:
        return Icons.error;
      case AnalyticsEventType.search:
        return Icons.search;
      case AnalyticsEventType.userInteraction:
        return Icons.touch_app;
      case AnalyticsEventType.performance:
        return Icons.speed;
      default:
        return Icons.info;
    }
  }

  String _formatTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    
    if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays == 1 ? '' : 's'} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hour${difference.inHours == 1 ? '' : 's'} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minute${difference.inMinutes == 1 ? '' : 's'} ago';
    } else {
      return 'Just now';
    }
  }
}

/// Chart data model
class ChartData {
  final String category;
  final int value;

  ChartData(this.category, this.value);
}