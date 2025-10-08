import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rose_player/core/analytics/analytics_manager.dart';
import 'package:rose_player/presentation/widgets/analytics/analytics_dashboard_widget.dart';
import 'package:rose_player/presentation/widgets/analytics/analytics_settings_widget.dart';

/// Analytics overview widget that provides a summary of analytics data
/// This widget can be embedded in other screens or used as a standalone component
class AnalyticsOverviewWidget extends StatefulWidget {
  final bool showDetailedMetrics;
  final bool showSettings;
  final bool showRealTimeData;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;

  const AnalyticsOverviewWidget({
    Key? key,
    this.showDetailedMetrics = false,
    this.showSettings = true,
    this.showRealTimeData = true,
    this.onTap,
    this.padding,
  }) : super(key: key);

  @override
  State<AnalyticsOverviewWidget> createState() => _AnalyticsOverviewWidgetState();
}

class _AnalyticsOverviewWidgetState extends State<AnalyticsOverviewWidget> {
  late final AnalyticsManager _analyticsManager;
  bool _isAnalyticsEnabled = true;
  int _totalEvents = 0;
  int _pendingEvents = 0;
  DateTime? _lastBatchSend;
  Map<String, int> _eventTypeCounts = {};

  @override
  void initState() {
    super.initState();
    _analyticsManager = AnalyticsManager();
    _loadAnalyticsData();
  }

  Future<void> _loadAnalyticsData() async {
    try {
      final summary = await _analyticsManager.getAnalyticsSummary();
      if (mounted) {
        setState(() {
          _isAnalyticsEnabled = summary['enabled'] ?? true;
          _totalEvents = summary['totalEvents'] ?? 0;
          _pendingEvents = summary['pendingEvents'] ?? 0;
          _lastBatchSend = summary['lastBatchSend'];
          _eventTypeCounts = Map<String, int>.from(summary['eventTypeCounts'] ?? {});
        });
      }
    } catch (e) {
      // Handle error silently in overview widget
      if (mounted) {
        setState(() {
          _isAnalyticsEnabled = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Card(
      elevation: 4,
      margin: widget.padding ?? const EdgeInsets.all(16),
      child: InkWell(
        onTap: widget.onTap ?? _onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.analytics,
                    color: _isAnalyticsEnabled ? theme.primaryColor : Colors.grey,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Analytics & Insights',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (!_isAnalyticsEnabled) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Analytics disabled',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (widget.showSettings)
                    IconButton(
                      icon: const Icon(Icons.settings, size: 20),
                      onPressed: _showSettings,
                      tooltip: 'Analytics Settings',
                    ),
                ],
              ),
              
              if (_isAnalyticsEnabled) ...[
                const SizedBox(height: 16),
                _buildMetricsRow(theme),
                
                if (widget.showDetailedMetrics) ...[
                  const SizedBox(height: 16),
                  _buildEventTypesChart(theme),
                ],
                
                if (widget.showRealTimeData) ...[
                  const SizedBox(height: 16),
                  _buildRealTimeStatus(theme),
                ],
              ] else ...[
                const SizedBox(height: 16),
                _buildEnableAnalyticsButton(theme),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetricsRow(ThemeData theme) {
    return Row(
      children: [
        Expanded(
          child: _MetricCard(
            title: 'Total Events',
            value: _totalEvents.toString(),
            icon: Icons.track_changes,
            color: theme.primaryColor,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _MetricCard(
            title: 'Pending',
            value: _pendingEvents.toString(),
            icon: Icons.pending,
            color: _pendingEvents > 0 ? Colors.orange : Colors.green,
          ),
        ),
      ],
    );
  }

  Widget _buildEventTypesChart(ThemeData theme) {
    if (_eventTypeCounts.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.cardColor.withOpacity(0.5),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          'No event data available',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: Colors.grey,
          ),
          textAlign: TextAlign.center,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Event Distribution',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        ..._eventTypeCounts.entries.take(5).map((entry) => 
          _EventTypeBar(
            label: entry.key,
            count: entry.value,
            total: _totalEvents,
            color: _getEventTypeColor(entry.key),
          )
        ).toList(),
      ],
    );
  }

  Widget _buildRealTimeStatus(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.cardColor.withOpacity(0.3),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: theme.dividerColor.withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: _isAnalyticsEnabled ? Colors.green : Colors.red,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isAnalyticsEnabled ? 'Active' : 'Inactive',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (_lastBatchSend != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Last batch: ${_formatTimeAgo(_lastBatchSend!)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.grey,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (_isAnalyticsEnabled)
            IconButton(
              icon: const Icon(Icons.refresh, size: 16),
              onPressed: _loadAnalyticsData,
              tooltip: 'Refresh',
            ),
        ],
      ),
    );
  }

  Widget _buildEnableAnalyticsButton(ThemeData theme) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        icon: const Icon(Icons.analytics),
        label: const Text('Enable Analytics'),
        onPressed: _enableAnalytics,
        style: ElevatedButton.styleFrom(
          backgroundColor: theme.primaryColor,
          foregroundColor: Colors.white,
        ),
      ),
    );
  }

  Color _getEventTypeColor(String eventType) {
    final colors = [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.teal,
      Colors.indigo,
      Colors.amber,
      Colors.cyan,
    ];
    return colors[eventType.hashCode % colors.length];
  }

  String _formatTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    
    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  void _onTap() {
    if (widget.onTap != null) {
      widget.onTap!();
    } else {
      Navigator.pushNamed(context, '/home/analytics');
    }
  }

  void _showSettings() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 600, maxHeight: 800),
          child: const AnalyticsSettingsWidget(
            showAdvancedSettings: false,
          ),
        ),
      ),
    );
  }

  Future<void> _enableAnalytics() async {
    try {
      await _analyticsManager.enableAnalytics();
      _loadAnalyticsData();
    } catch (e) {
      // Handle error
    }
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.cardColor.withOpacity(0.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 4),
              Text(
                title,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.grey,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _EventTypeBar extends StatelessWidget {
  final String label;
  final int count;
  final int total;
  final Color color;

  const _EventTypeBar({
    required this.label,
    required this.count,
    required this.total,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final percentage = total > 0 ? (count / total) * 100 : 0.0;
    
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: theme.textTheme.bodySmall,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              height: 8,
              decoration: BoxDecoration(
                color: theme.dividerColor.withOpacity(0.3),
                borderRadius: BorderRadius.circular(4),
              ),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: percentage / 100,
                child: Container(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${percentage.toStringAsFixed(1)}%',
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}