import 'package:flutter/material.dart';
import 'package:rose_player/presentation/widgets/analytics/analytics_dashboard_widget.dart';
import 'package:rose_player/presentation/widgets/analytics/analytics_settings_widget.dart';

/// Analytics screen that provides comprehensive analytics dashboard and settings
class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({Key? key}) : super(key: key);

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> 
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _showSettings = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics & Insights'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(
              icon: Icon(Icons.dashboard),
              text: 'Dashboard',
            ),
            Tab(
              icon: Icon(Icons.settings),
              text: 'Settings',
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: _showAnalyticsInfo,
            tooltip: 'About Analytics',
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          AnalyticsDashboardWidget(
            showDetailedMetrics: true,
            showRealTimeData: true,
          ),
          AnalyticsSettingsWidget(
            showAdvancedSettings: true,
          ),
        ],
      ),
    );
  }

  void _showAnalyticsInfo() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.analytics, color: Colors.blue),
            SizedBox(width: 8),
            Text('About Analytics'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Rose Player Analytics',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'This feature provides comprehensive insights into app usage, performance, and user behavior.',
              ),
              const SizedBox(height: 16),
              Text(
                'Dashboard Features:',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              const Text('• Real-time event tracking'),
              const Text('• Event type distribution charts'),
              const Text('• Performance metrics monitoring'),
              const Text('• Usage statistics and trends'),
              const SizedBox(height: 16),
              Text(
                'Privacy:',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              const Text('• All data is collected anonymously'),
              const Text('• No personal information is tracked'),
              const Text('• You can disable analytics at any time'),
              const Text('• Data is encrypted during transmission'),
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
}

/// Analytics screen with bottom navigation
class AnalyticsScreenWithBottomNav extends StatefulWidget {
  const AnalyticsScreenWithBottomNav({Key? key}) : super(key: key);

  @override
  State<AnalyticsScreenWithBottomNav> createState() => _AnalyticsScreenWithBottomNavState();
}

class _AnalyticsScreenWithBottomNavState extends State<AnalyticsScreenWithBottomNav> {
  int _selectedIndex = 0;

  final List<Widget> _screens = const [
    AnalyticsDashboardWidget(
      showDetailedMetrics: true,
      showRealTimeData: true,
    ),
    AnalyticsSettingsWidget(
      showAdvancedSettings: true,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics & Insights'),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: _showAnalyticsInfo,
            tooltip: 'About Analytics',
          ),
        ],
      ),
      body: _screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }

  void _showAnalyticsInfo() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.analytics, color: Colors.blue),
            SizedBox(width: 8),
            Text('About Analytics'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Rose Player Analytics',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'This feature provides comprehensive insights into app usage, performance, and user behavior.',
              ),
              const SizedBox(height: 16),
              Text(
                'Dashboard Features:',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              const Text('• Real-time event tracking'),
              const Text('• Event type distribution charts'),
              const Text('• Performance metrics monitoring'),
              const Text('• Usage statistics and trends'),
              const SizedBox(height: 16),
              Text(
                'Privacy:',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              const Text('• All data is collected anonymously'),
              const Text('• No personal information is tracked'),
              const Text('• You can disable analytics at any time'),
              const Text('• Data is encrypted during transmission'),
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
}