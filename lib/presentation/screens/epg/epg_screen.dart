import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rose_player/presentation/blocs/epg/epg_cubit.dart';
import 'package:rose_player/presentation/widgets/epg/epg_channel_list.dart';
import 'package:rose_player/presentation/widgets/epg/epg_timeline.dart';
import 'package:rose_player/core/epg/models/epg_channel.dart';
import 'package:rose_player/core/epg/models/epg_program.dart';
import 'package:rose_player/presentation/widgets/common/loading_widget.dart';
import 'package:rose_player/presentation/widgets/common/error_widget.dart';
import 'package:rose_player/core/localization/app_localizations.dart';

class EpgScreen extends StatefulWidget {
  const EpgScreen({super.key});

  @override
  State<EpgScreen> createState() => _EpgScreenState();
}

class _EpgScreenState extends State<EpgScreen> {
  EpgChannel? _selectedChannel;
  late EpgCubit _epgCubit;

  @override
  void initState() {
    super.initState();
    _epgCubit = context.read<EpgCubit>();
    _currentTime = DateTime.now();
    _startRefreshTimer();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  void _startRefreshTimer() {
    // Update current time every minute
    _refreshTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) {
        setState(() {
          _currentTime = DateTime.now();
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<EpgCubit, EpgState>(
      builder: (context, state) {
        if (state.isLoading && state.channels.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('TV Guide')),
            body: const LoadingWidget(message: 'Loading TV guide...'),
          );
        }

        if (state.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('TV Guide')),
            body: ErrorWidgetCustom(
              message: state.errorMessage ?? 'Failed to load TV guide',
              onRetry: () => _refreshEpgData(),
            ),
          );
        }

        if (state.channels.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('TV Guide')),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.tv_off, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  Text(
                    'No channels available',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Add EPG data to see TV guide',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () => _refreshEpgData(),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Refresh'),
                  ),
                ],
              ),
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('TV Guide'),
            actions: [
              IconButton(
                icon: const Icon(Icons.search),
                onPressed: () => _showSearchDialog(),
                tooltip: 'Search',
              ),
              IconButton(
                icon: const Icon(Icons.filter_list),
                onPressed: () => _showFilterDialog(),
                tooltip: 'Filter',
              ),
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () => _refreshEpgData(),
                tooltip: 'Refresh',
              ),
            ],
          ),
          body: _buildEpgContent(state),
        );
      },
    );
  }

  Widget _buildEpgContent(EpgState state) {
    return Row(
      children: [
        // Channel list
        SizedBox(
          width: 300,
          child: EpgChannelList(
            channels: state.channels,
            currentPrograms: state.currentPrograms,
            selectedChannel: _selectedChannel,
            onChannelTap: (channel) {
              setState(() {
                _selectedChannel = channel;
              });
            },
            isLoading: state.isLoading,
          ),
        ),
        
        // Vertical divider
n        VerticalDivider(
          width: 1,
          color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
        ),
        
        // Program timeline
        Expanded(
          child: _selectedChannel != null
              ? _buildChannelTimeline(_selectedChannel!, state)
              : _buildNoChannelSelected(),
        ),
      ],
    );
  }

  Widget _buildChannelTimeline(EpgChannel channel, EpgState state) {
    final programs = state.getChannelPrograms(channel.id) ?? [];
    
    if (programs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.event_busy,
              size: 64,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
            ),
            const SizedBox(height: 16),
            Text(
              'No programs scheduled',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
              ),
            ),
          ],
        ),
      );
    }

    return EpgTimeline(
      programs: programs,
      currentTime: _currentTime,
      onProgramTap: (program) => _showProgramDetails(program),
    );
  }

  Widget _buildNoChannelSelected() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.live_tv,
            size: 64,
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
          ),
          const SizedBox(height: 16),
          Text(
            'Select a channel to view program guide',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
            ),
          ),
        ],
      ),
    );
  }

  void _showProgramDetails(EpgProgram program) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(program.title),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (program.description != null) ...[
                Text(
                  program.description!,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
              ],
              
              _buildDetailRow(context, 'Time', _formatTimeRange(program)),
              if (program.category != null)
                _buildDetailRow(context, 'Category', program.category!),
              if (program.rating != null)
                _buildDetailRow(context, 'Rating', program.rating!),
              if (program.language != null)
                _buildDetailRow(context, 'Language', program.language!),
              if (program.director != null)
                _buildDetailRow(context, 'Director', program.director!),
              if (program.actors != null && program.actors!.isNotEmpty)
                _buildDetailRow(context, 'Actors', program.actors!.join(', ')),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(MaterialLocalizations.of(context).closeButtonLabel),
          ),
          if (program.isCurrentlyAiring)
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                _playChannel(program.channelId);
              },
              icon: const Icon(Icons.play_arrow),
              label: const Text('Watch'),
            ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }

  void _showSearchDialog() {
    final searchController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Search Programs'),
        content: TextField(
          controller: searchController,
          decoration: const InputDecoration(
            hintText: 'Enter program name...',
            prefixIcon: Icon(Icons.search),
          ),
          autofocus: true,
          onSubmitted: (query) {
            Navigator.of(context).pop();
            _searchPrograms(query);
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _searchPrograms(searchController.text);
            },
            child: const Text('Search'),
          ),
        ],
      ),
    );
  }

  void _showFilterDialog() {
    // TODO: Implement filter dialog
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Filter functionality coming soon...')),
    );
  }

  void _searchPrograms(String query) {
    if (query.trim().isEmpty) return;
    
    // TODO: Implement program search using EPG manager
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Searching for: $query')),
    );
  }

  void _refreshEpgData() {
    _epgCubit.refreshEpgData();
  }

  void _playChannel(String channelId) {
    // TODO: Implement channel playback
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Playing channel: $channelId')),
    );
  }

  String _formatTimeRange(EpgProgram program) {
    final startTime = '${program.startTime.hour.toString().padLeft(2, '0')}:${program.startTime.minute.toString().padLeft(2, '0')}';
    final endTime = '${program.endTime.hour.toString().padLeft(2, '0')}:${program.endTime.minute.toString().padLeft(2, '0')}';
    return '$startTime - $endTime';
  }
}