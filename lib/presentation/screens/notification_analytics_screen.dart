import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rose_player/core/analytics/analytics_manager.dart';
import 'package:rose_player/core/notifications/notification_service.dart';
import 'package:rose_player/core/logging/logger.dart';
import 'package:rose_player/injection_container.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';

/// Model for notification analytics data
class NotificationAnalyticsData {
  final int totalNotifications;
  final int unreadNotifications;
  final int readNotifications;
  final Map<NotificationType, int> notificationsByType;
  final Map<NotificationPriority, int> notificationsByPriority;
  final Map<DateTime, int> notificationsByDate;
  final double averageOpenRate;
  final Map<String, int> hourlyDistribution;
  final Map<String, double> engagementMetrics;
  final DateTime lastUpdated;

  const NotificationAnalyticsData({
    required this.totalNotifications,
    required this.unreadNotifications,
    required this.readNotifications,
    required this.notificationsByType,
    required this.notificationsByPriority,
    required this.notificationsByDate,
    required this.averageOpenRate,
    required this.hourlyDistribution,
    required this.engagementMetrics,
    required this.lastUpdated,
  });

  /// Calculate open rate percentage
  double get openRatePercentage => 
      totalNotifications > 0 ? (readNotifications / totalNotifications) * 100 : 0.0;

  /// Get most active notification type
  NotificationType? get mostActiveType {
    if (notificationsByType.isEmpty) return null;
    return notificationsByType.entries.reduce((a, b) => 
        a.value > b.value ? a : b).key;
  }

  /// Get peak hour
  String? get peakHour {
    if (hourlyDistribution.isEmpty) return null;
    return hourlyDistribution.entries.reduce((a, b) => 
        a.value > b.value ? a : b).key;
  }
}

/// Cubit for managing notification analytics
class NotificationAnalyticsCubit extends Cubit<NotificationAnalyticsState> {
  final NotificationService _notificationService;
  final AnalyticsManager _analyticsManager;
  final Logger _logger;

  NotificationAnalyticsCubit({
    required NotificationService notificationService,
    required AnalyticsManager analyticsManager,
    required Logger logger,
  }) : _notificationService = notificationService,
       _analyticsManager = analyticsManager,
       _logger = logger,
       super(const NotificationAnalyticsLoading()) {
    _loadAnalytics();
  }

  /// Load notification analytics
  Future<void> _loadAnalytics() async {
    try {
      emit(const NotificationAnalyticsLoading());
      
      final notifications = await _notificationService.getNotificationHistory();
      final analyticsData = await _calculateAnalytics(notifications);
      
      emit(NotificationAnalyticsLoaded(analyticsData));
      
      _analyticsManager.trackEvent('notification_analytics_loaded', parameters: {
        'total_notifications': analyticsData.totalNotifications,
        'open_rate': analyticsData.openRatePercentage,
        'most_active_type': analyticsData.mostActiveType?.name ?? 'none',
      });
    } catch (e) {
      _logger.e('Failed to load notification analytics', error: e);
      emit(NotificationAnalyticsError('Failed to load analytics: $e'));
    }
  }

  /// Calculate analytics from notification history
  Future<NotificationAnalyticsData> _calculateAnalytics(
      List<NotificationData> notifications) async {
    
    final totalNotifications = notifications.length;
    final readNotifications = notifications.where((n) => n.isRead).length;
    final unreadNotifications = totalNotifications - readNotifications;
    
    // Group by type
    final notificationsByType = <NotificationType, int>{};
    for (final notification in notifications) {
      notificationsByType.update(
        notification.type,
        (value) => value + 1,
        ifAbsent: () => 1,
      );
    }
    
    // Group by priority
    final notificationsByPriority = <NotificationPriority, int>{};
    for (final notification in notifications) {
      notificationsByPriority.update(
        notification.priority,
        (value) => value + 1,
        ifAbsent: () => 1,
      );
    }
    
    // Group by date (last 30 days)
    final notificationsByDate = <DateTime, int>{};
    final now = DateTime.now();
    for (int i = 0; i < 30; i++) {
      final date = now.subtract(Duration(days: i));
      final dateOnly = DateTime(date.year, date.month, date.day);
      notificationsByDate[dateOnly] = 0;
    }
    
    for (final notification in notifications) {
      final dateOnly = DateTime(
        notification.timestamp.year,
        notification.timestamp.month,
        notification.timestamp.day,
      );
      if (notificationsByDate.containsKey(dateOnly)) {
        notificationsByDate[dateOnly] = notificationsByDate[dateOnly]! + 1;
      }
    }
    
    // Calculate hourly distribution
    final hourlyDistribution = <String, int>{};
    for (int hour = 0; hour < 24; hour++) {
      hourlyDistribution['$hour:00'] = 0;
    }
    
    for (final notification in notifications) {
      final hour = notification.timestamp.hour;
      final hourKey = '$hour:00';
      hourlyDistribution[hourKey] = hourlyDistribution[hourKey]! + 1;
    }
    
    // Calculate engagement metrics
    final engagementMetrics = <String, double>{};
    if (totalNotifications > 0) {
      engagementMetrics['open_rate'] = (readNotifications / totalNotifications) * 100;
      engagementMetrics['daily_average'] = totalNotifications / 30;
      engagementMetrics['peak_hour_rate'] = hourlyDistribution.values.isNotEmpty
          ? (hourlyDistribution.values.reduce((a, b) => a > b ? a : b) / totalNotifications) * 100
          : 0.0;
    }
    
    return NotificationAnalyticsData(
      totalNotifications: totalNotifications,
      unreadNotifications: unreadNotifications,
      readNotifications: readNotifications,
      notificationsByType: notificationsByType,
      notificationsByPriority: notificationsByPriority,
      notificationsByDate: notificationsByDate,
      averageOpenRate: totalNotifications > 0 ? (readNotifications / totalNotifications) * 100 : 0.0,
      hourlyDistribution: hourlyDistribution,
      engagementMetrics: engagementMetrics,
      lastUpdated: DateTime.now(),
    );
  }

  /// Refresh analytics
  Future<void> refresh() async {
    await _loadAnalytics();
  }

  /// Export analytics data
  Future<void> exportAnalytics() async {
    try {
      if (state is NotificationAnalyticsLoaded) {
        final data = (state as NotificationAnalyticsLoaded).data;
        
        // Generate CSV report
        final csvData = _generateCSVReport(data);
        
        // Save to file or share
        // This would be implemented with file sharing functionality
        
        _analyticsManager.trackEvent('notification_analytics_exported');
      }
    } catch (e) {
      _logger.e('Failed to export analytics', error: e);
    }
  }

  /// Generate CSV report
  String _generateCSVReport(NotificationAnalyticsData data) {
    final buffer = StringBuffer();
    
    // Header
    buffer.writeln('Notification Analytics Report');
    buffer.writeln('Generated: ${DateFormat('yyyy-MM-dd HH:mm').format(data.lastUpdated)}');
    buffer.writeln();
    
    // Summary
    buffer.writeln('Summary');
    buffer.writeln('Total Notifications,${data.totalNotifications}');
    buffer.writeln('Read Notifications,${data.readNotifications}');
    buffer.writeln('Unread Notifications,${data.unreadNotifications}');
    buffer.writeln('Open Rate,${data.openRatePercentage.toStringAsFixed(1)}%');
    buffer.writeln();
    
    // By Type
    buffer.writeln('Notifications by Type');
    for (final entry in data.notificationsByType.entries) {
      buffer.writeln('${entry.key.name},${entry.value}');
    }
    buffer.writeln();
    
    // By Priority
    buffer.writeln('Notifications by Priority');
    for (final entry in data.notificationsByPriority.entries) {
      buffer.writeln('${entry.key.name},${entry.value}');
    }
    
    return buffer.toString();
  }
}

/// State classes for notification analytics
abstract class NotificationAnalyticsState {
  const NotificationAnalyticsState();
}

class NotificationAnalyticsLoading extends NotificationAnalyticsState {
  const NotificationAnalyticsLoading();
}

class NotificationAnalyticsLoaded extends NotificationAnalyticsState {
  final NotificationAnalyticsData data;

  const NotificationAnalyticsLoaded(this.data);
}

class NotificationAnalyticsError extends NotificationAnalyticsState {
  final String message;

  const NotificationAnalyticsError(this.message);
}

/// Notification analytics screen
class NotificationAnalyticsScreen extends StatelessWidget {
  const NotificationAnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => NotificationAnalyticsCubit(
        notificationService: sl<NotificationService>(),
        analyticsManager: sl<AnalyticsManager>(),
        logger: sl<Logger>(),
      ),
      child: const _NotificationAnalyticsView(),
    );
  }
}

class _NotificationAnalyticsView extends StatelessWidget {
  const _NotificationAnalyticsView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Analytics'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => context.read<NotificationAnalyticsCubit>().refresh(),
            tooltip: 'Refresh Analytics',
          ),
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () => context.read<NotificationAnalyticsCubit>().exportAnalytics(),
            tooltip: 'Export Report',
          ),
        ],
      ),
      body: BlocBuilder<NotificationAnalyticsCubit, NotificationAnalyticsState>(
        builder: (context, state) {
          if (state is NotificationAnalyticsLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is NotificationAnalyticsError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(
                    state.message,
                    style: Theme.of(context).textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () => context.read<NotificationAnalyticsCubit>().refresh(),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (state is NotificationAnalyticsLoaded) {
            return RefreshIndicator(
              onRefresh: () => context.read<NotificationAnalyticsCubit>().refresh(),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSummaryCards(context, state.data),
                    const SizedBox(height: 24),
                    _buildTypeDistributionChart(context, state.data),
                    const SizedBox(height: 24),
                    _buildPriorityDistributionChart(context, state.data),
                    const SizedBox(height: 24),
                    _buildTimeSeriesChart(context, state.data),
                    const SizedBox(height: 24),
                    _buildHourlyDistributionChart(context, state.data),
                    const SizedBox(height: 24),
                    _buildEngagementMetrics(context, state.data),
                    const SizedBox(height: 24),
                    _lastUpdatedInfo(context, state.data),
                  ],
                ),
              ),
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildSummaryCards(BuildContext context, NotificationAnalyticsData data) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      childAspectRatio: 1.5,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      children: [
        _buildSummaryCard(
          context,
          'Total Notifications',
          data.totalNotifications.toString(),
          Icons.notifications,
          Colors.blue,
        ),
        _buildSummaryCard(
          context,
          'Open Rate',
          '${data.openRatePercentage.toStringAsFixed(1)}%',
          Icons.open_in_browser,
          Colors.green,
        ),
        _buildSummaryCard(
          context,
          'Unread',
          data.unreadNotifications.toString(),
          Icons.mark_email_unread,
          Colors.orange,
        ),
        _buildSummaryCard(
          context,
          'Most Active',
          data.mostActiveType?.name ?? 'None',
          Icons.trending_up,
          Colors.purple,
        ),
      ],
    );
  }

  Widget _buildSummaryCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeDistributionChart(BuildContext context, NotificationAnalyticsData data) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Notifications by Type',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: PieChart(
                PieChartData(
                  sections: data.notificationsByType.entries.map((entry) {
                    final percentage = (entry.value / data.totalNotifications) * 100;
                    return PieChartSectionData(
                      color: _getTypeColor(entry.key),
                      value: entry.value.toDouble(),
                      title: '${entry.key.name}\n${percentage.toStringAsFixed(1)}%',
                      radius: 80,
                      titleStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    );
                  }).toList(),
                  sectionsSpace: 2,
                  centerSpaceRadius: 40,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriorityDistributionChart(BuildContext context, NotificationAnalyticsData data) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Notifications by Priority',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            Column(
              children: data.notificationsByPriority.entries.map((entry) {
                final percentage = (entry.value / data.totalNotifications) * 100;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Container(
                        width: 16,
                        height: 16,
                        color: _getPriorityColor(entry.key),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(entry.key.name),
                      ),
                      Text('${entry.value} (${percentage.toStringAsFixed(1)}%)'),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeSeriesChart(BuildContext context, NotificationAnalyticsData data) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Notifications Over Time (Last 30 Days)',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: LineChart(
                LineChartData(
                  gridData: const FlGridData(show: true),
                  titlesData: FlTitlesData(
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 22,
                        interval: 5,
                        getTitlesWidget: (value, meta) {
                          final date = DateTime.fromMillisecondsSinceEpoch(value.toInt());
                          return Text(DateFormat('MM/dd').format(date));
                        },
                      ),
                    ),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: true, reservedSize: 28),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  borderData: FlBorderData(show: true),
                  lineBarsData: [
                    LineChartBarData(
                      spots: data.notificationsByDate.entries.map((entry) {
                        return FlSpot(
                          entry.key.millisecondsSinceEpoch.toDouble(),
                          entry.value.toDouble(),
                        );
                      }).toList(),
                      isCurved: true,
                      color: Theme.of(context).colorScheme.primary,
                      barWidth: 2,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHourlyDistributionChart(BuildContext context, NotificationAnalyticsData data) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Hourly Distribution',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: data.hourlyDistribution.values.isNotEmpty
                      ? data.hourlyDistribution.values.reduce((a, b) => a > b ? a : b).toDouble()
                      : 10,
                  barTouchData: BarTouchData(enabled: true),
                  titlesData: FlTitlesData(
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final hour = value.toInt() * 4; // Show every 4 hours
                          return hour < 24 ? Text('${hour}:00') : const Text('');
                        },
                        reservedSize: 22,
                      ),
                    ),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: true, reservedSize: 28),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  borderData: FlBorderData(show: true),
                  barGroups: data.hourlyDistribution.entries
                      .where((entry) {
                        final hour = int.parse(entry.key.split(':')[0]);
                        return hour % 4 == 0; // Show every 4 hours
                      })
                      .map((entry) {
                        final hour = int.parse(entry.key.split(':')[0]);
                        return BarChartGroupData(
                          x: hour ~/ 4,
                          barRods: [
                            BarChartRodData(
                              toY: entry.value.toDouble(),
                              color: Theme.of(context).colorScheme.secondary,
                              width: 16,
                            ),
                          ],
                        );
                      })
                      .toList(),
                ),
              ),
            ),
            if (data.peakHour != null) ...[
              const SizedBox(height: 8),
              Text(
                'Peak Activity: ${data.peakHour}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEngagementMetrics(BuildContext context, NotificationAnalyticsData data) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Engagement Metrics',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            _buildMetricRow(
              context,
              'Average Open Rate',
              '${data.engagementMetrics['open_rate']?.toStringAsFixed(1) ?? '0.0'}%',
              Icons.open_in_browser,
              Colors.green,
            ),
            _buildMetricRow(
              context,
              'Daily Average',
              '${data.engagementMetrics['daily_average']?.toStringAsFixed(1) ?? '0.0'} notifications',
              Icons.calendar_today,
              Colors.blue,
            ),
            _buildMetricRow(
              context,
              'Peak Hour Rate',
              '${data.engagementMetrics['peak_hour_rate']?.toStringAsFixed(1) ?? '0.0'}%',
              Icons.trending_up,
              Colors.orange,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricRow(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(child: Text(label)),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _lastUpdatedInfo(BuildContext context, NotificationAnalyticsData data) {
    return Center(
      child: Text(
        'Last updated: ${DateFormat('MMM d, y - h:mm a').format(data.lastUpdated)}',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
            ),
      ),
    );
  }

  Color _getTypeColor(NotificationType type) {
    switch (type) {
      case NotificationType.general:
        return Colors.blue;
      case NotificationType.download:
        return Colors.green;
      case NotificationType.sync:
        return Colors.orange;
      case NotificationType.recommendation:
        return Colors.purple;
      case NotificationType.watchParty:
        return Colors.teal;
      case NotificationType.system:
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Color _getPriorityColor(NotificationPriority priority) {
    switch (priority) {
      case NotificationPriority.low:
        return Colors.grey;
      case NotificationPriority.normal:
        return Colors.blue;
      case NotificationPriority.high:
        return Colors.orange;
      case NotificationPriority.critical:
        return Colors.red;
    }
  }
}