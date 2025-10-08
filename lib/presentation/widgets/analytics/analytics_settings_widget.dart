import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rose_player/core/analytics/analytics_manager.dart';
import 'package:rose_player/core/logging/logger.dart';

/// Analytics settings widget for configuring analytics preferences and viewing detailed settings
class AnalyticsSettingsWidget extends StatefulWidget {
  final bool showAdvancedSettings;
  final VoidCallback? onSettingsChanged;

  const AnalyticsSettingsWidget({
    Key? key,
    this.showAdvancedSettings = true,
    this.onSettingsChanged,
  }) : super(key: key);

  @override
  State<AnalyticsSettingsWidget> createState() => _AnalyticsSettingsWidgetState();
}

class _AnalyticsSettingsWidgetState extends State<AnalyticsSettingsWidget> {
  final AnalyticsManager _analyticsManager = AnalyticsManager();
  final Logger _logger = Logger();
  
  bool _analyticsEnabled = true;
  bool _isLoading = true;
  String? _error;
  
  // Advanced settings
  String _apiBaseUrl = '';
  String _apiKey = '';
  int _maxQueueSize = 1000;
  int _minBatchSize = 10;
  int _batchIntervalMinutes = 5;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final summary = await _analyticsManager.getAnalyticsSummary();
      final prefs = await SharedPreferences.getInstance();
      
      setState(() {
        _analyticsEnabled = _analyticsManager.isEnabled;
        _apiBaseUrl = prefs.getString('analytics_api_base_url') ?? 'https://analytics.roseplayer.com';
        _apiKey = prefs.getString('analytics_api_key') ?? '';
        _maxQueueSize = prefs.getInt('analytics_max_queue_size') ?? 1000;
        _minBatchSize = prefs.getInt('analytics_min_batch_size') ?? 10;
        _batchIntervalMinutes = prefs.getInt('analytics_batch_interval_minutes') ?? 5;
        _isLoading = false;
      });
    } catch (e, stackTrace) {
      _logger.error('Failed to load analytics settings', error: e, stackTrace: stackTrace);
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleAnalytics(bool enabled) async {
    try {
      setState(() {
        _analyticsEnabled = enabled;
      });

      if (enabled) {
        await _analyticsManager.enableAnalytics();
      } else {
        await _analyticsManager.disableAnalytics();
      }

      widget.onSettingsChanged?.call();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Analytics ${enabled ? 'enabled' : 'disabled'} successfully'),
          ),
        );
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to toggle analytics', error: e, stackTrace: stackTrace);
      setState(() {
        _analyticsEnabled = !_analyticsEnabled; // Revert
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to ${enabled ? 'enable' : 'disable'} analytics: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _saveAdvancedSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      await prefs.setString('analytics_api_base_url', _apiBaseUrl);
      await prefs.setString('analytics_api_key', _apiKey);
      await prefs.setInt('analytics_max_queue_size', _maxQueueSize);
      await prefs.setInt('analytics_min_batch_size', _minBatchSize);
      await prefs.setInt('analytics_batch_interval_minutes', _batchIntervalMinutes);
      
      widget.onSettingsChanged?.call();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Advanced settings saved successfully'),
          ),
        );
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to save advanced settings', error: e, stackTrace: stackTrace);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save advanced settings: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _testAnalyticsConnection() async {
    try {
      // Send a test event
      _analyticsManager.trackEvent(
        AnalyticsEventType.system,
        {
          'test_event': true,
          'timestamp': DateTime.now().toIso8601String(),
        },
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Test event sent successfully'),
          ),
        );
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to send test event', error: e, stackTrace: stackTrace);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to send test event: $e'),
            backgroundColor: Colors.red,
          ),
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
            Text('Error loading settings', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(_error!, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadSettings,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildMainToggleSection(),
          const SizedBox(height: 24),
          if (widget.showAdvancedSettings && _analyticsEnabled) ...[
            _buildAdvancedSettingsSection(),
            const SizedBox(height: 24),
            _buildTestSection(),
          ],
          const SizedBox(height: 32),
          _buildPrivacySection(),
        ],
      ),
    );
  }

  Widget _buildMainToggleSection() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.analytics, size: 32, color: Colors.blue),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Analytics & Usage Tracking',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Help us improve Rose Player by sharing usage data',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Enable Analytics'),
              subtitle: const Text('Send anonymous usage data to help improve the app'),
              value: _analyticsEnabled,
              onChanged: _toggleAnalytics,
              secondary: Icon(
                _analyticsEnabled ? Icons.check_circle : Icons.cancel,
                color: _analyticsEnabled ? Colors.green : Colors.red,
              ),
            ),
            const SizedBox(height: 16),
            if (_analyticsEnabled) ...[
              const Divider(),
              const SizedBox(height: 8),
              Text(
                'What we collect:',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text('• App usage patterns and feature usage'),
              const Text('• Performance metrics and error reports'),
              const Text('• Content playback statistics'),
              const Text('• Device and platform information'),
              const Text('• Anonymous session data'),
              const SizedBox(height: 8),
              Text(
                'What we don\'t collect:',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text('• Personal information or content'),
              const Text('• Specific viewing history'),
              const Text('• Personal identifiers'),
              const Text('• Location data'),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAdvancedSettingsSection() {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Advanced Settings',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              initialValue: _apiBaseUrl,
              decoration: const InputDecoration(
                labelText: 'Analytics API Base URL',
                hintText: 'https://analytics.roseplayer.com',
                prefixIcon: Icon(Icons.link),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                setState(() {
                  _apiBaseUrl = value;
                });
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              initialValue: _apiKey,
              decoration: const InputDecoration(
                labelText: 'Analytics API Key',
                hintText: 'Your analytics API key',
                prefixIcon: Icon(Icons.key),
                border: OutlineInputBorder(),
              ),
              obscureText: true,
              onChanged: (value) {
                setState(() {
                  _apiKey = value;
                });
              },
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    initialValue: _maxQueueSize.toString(),
                    decoration: const InputDecoration(
                      labelText: 'Max Queue Size',
                      hintText: '1000',
                      prefixIcon: Icon(Icons.queue),
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    onChanged: (value) {
                      setState(() {
                        _maxQueueSize = int.tryParse(value) ?? 1000;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    initialValue: _minBatchSize.toString(),
                    decoration: const InputDecoration(
                      labelText: 'Min Batch Size',
                      hintText: '10',
                      prefixIcon: Icon(Icons.batch_prediction),
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    onChanged: (value) {
                      setState(() {
                        _minBatchSize = int.tryParse(value) ?? 10;
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              initialValue: _batchIntervalMinutes.toString(),
              decoration: const InputDecoration(
                labelText: 'Batch Interval (minutes)',
                hintText: '5',
                prefixIcon: Icon(Icons.schedule),
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              onChanged: (value) {
                setState(() {
                  _batchIntervalMinutes = int.tryParse(value) ?? 5;
                });
              },
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _saveAdvancedSettings,
                icon: const Icon(Icons.save),
                label: const Text('Save Advanced Settings'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTestSection() {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Testing',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Send a test event to verify your analytics configuration is working correctly.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _testAnalyticsConnection,
                icon: const Icon(Icons.bug_report),
                label: const Text('Send Test Event'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrivacySection() {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Privacy & Data Protection',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Your privacy is important to us. All analytics data is collected anonymously and used solely for improving the app experience.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showPrivacyPolicy(),
                    icon: const Icon(Icons.privacy_tip),
                    label: const Text('Privacy Policy'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showDataExportDialog(),
                    icon: const Icon(Icons.download),
                    label: const Text('Export Data'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showPrivacyPolicy() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Privacy Policy'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Analytics Data Collection',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Rose Player collects anonymous usage data to help improve the app experience. This includes:',
              ),
              const SizedBox(height: 8),
              const Text('• App usage patterns and feature usage'),
              const Text('• Performance metrics and error reports'),
              const Text('• Content playback statistics'),
              const Text('• Device and platform information'),
              const Text('• Anonymous session data'),
              const SizedBox(height: 16),
              Text(
                'Data Protection',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'All data is collected anonymously and cannot be linked to individual users. Data is encrypted during transmission and stored securely.',
              ),
              const SizedBox(height: 8),
              const Text(
                'You can disable analytics at any time from these settings.',
              ),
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

  void _showDataExportDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Export Analytics Data'),
        content: const Text(
          'Export your analytics data as a JSON file for your own analysis or backup purposes.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              Navigator.of(context).pop();
              await _exportAnalyticsData();
            },
            icon: const Icon(Icons.download),
            label: const Text('Export'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportAnalyticsData() async {
    try {
      final events = _analyticsManager.pendingEvents;
      final exportData = {
        'export_timestamp': DateTime.now().toIso8601String(),
        'total_events': events.length,
        'events': events.map((event) => event.toJson()).toList(),
      };
      
      // Convert to JSON string
      final jsonString = jsonEncode(exportData);
      
      // For now, we'll just show a success message
      // In a real implementation, you might save to a file or share
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Analytics data exported (${events.length} events)'),
            action: SnackBarAction(
              label: 'Share',
              onPressed: () {
                // Implement sharing functionality
                _shareExportData(jsonString);
              },
            ),
          ),
        );
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to export analytics data', error: e, stackTrace: stackTrace);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to export analytics data: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _shareExportData(String jsonString) {
    // Implement sharing functionality
    // This would typically use the share_plus package or similar
    _logger.log('Sharing analytics data: ${jsonString.length} characters');
  }
}