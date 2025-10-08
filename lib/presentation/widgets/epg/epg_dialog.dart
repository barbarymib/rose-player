import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rose_player/presentation/blocs/live_tv/live_tv_bloc.dart';
import 'package:rose_player/presentation/blocs/live_tv/live_tv_event.dart';
import 'package:rose_player/presentation/widgets/epg/epg_widget.dart';
import 'package:rose_player/domain/entities/playlist_entities.dart';

class EPGDialog extends StatefulWidget {
  final String? selectedChannelId;
  final Function(String channelId, String? programTitle)? onChannelSelected;

  const EPGDialog({
    super.key,
    this.selectedChannelId,
    this.onChannelSelected,
  });

  @override
  State<EPGDialog> createState() => _EPGDialogState();
}

class _EPGDialogState extends State<EPGDialog> {
  late LiveTvBloc _liveTvBloc;
  String? _selectedChannelId;

  @override
  void initState() {
    super.initState();
    _liveTvBloc = context.read<LiveTvBloc>();
    _selectedChannelId = widget.selectedChannelId;
    
    // Load EPG data for all channels
    _loadEPGData();
  }

  void _loadEPGData() {
    // This would typically load EPG data from your data source
    // For now, we'll use mock data or existing channel EPG data
    if (_liveTvBloc.state is LiveTvLoaded) {
      final state = _liveTvBloc.state as LiveTvLoaded;
      for (final channel in state.channels) {
        _liveTvBloc.add(LoadChannelEPG(channel.id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        height: MediaQuery.of(context).size.height * 0.8,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Theme.of(context).colorScheme.surface.withOpacity(0.95),
              Theme.of(context).colorScheme.surface.withOpacity(0.9),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
              blurRadius: 20,
              spreadRadius: 5,
            ),
          ],
        ),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Theme.of(context).colorScheme.primary,
                    Theme.of(context).colorScheme.secondary,
                  ],
                ),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.schedule,
                    color: Theme.of(context).colorScheme.onPrimary,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'TV Program Guide',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: Icon(
                      Icons.close,
                      color: Theme.of(context).colorScheme.onPrimary,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            
            // Controls
            Container(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  // Time navigation
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildTimeButton('Now', () => _goToNow()),
                          const SizedBox(width: 8),
                          _buildTimeButton('Next 2h', () => _goToNextHours(2)),
                          const SizedBox(width: 8),
                          _buildTimeButton('Next 4h', () => _goToNextHours(4)),
                          const SizedBox(width: 8),
                          _buildTimeButton('Evening', () => _goToEvening()),
                        ],
                      ),
                    ),
                  ),
                  
                  // View options
                  IconButton(
                    icon: const Icon(Icons.view_agenda),
                    onPressed: () => _toggleViewMode(),
                    tooltip: 'Change view',
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh),
                    onPressed: () => _refreshEPG(),
                    tooltip: 'Refresh EPG',
                  ),
                ],
              ),
            ),
            
            const Divider(height: 1),
            
            // EPG Content
            Expanded(
              child: BlocBuilder<LiveTvBloc, LiveTvState>(
                builder: (context, state) {
                  if (state is LiveTvLoading) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }
                  
                  if (state is LiveTvLoaded) {
                    // Collect EPG data from all channels
                    final allPrograms = <EPGProgram>[];
                    for (final channel in state.channels) {
                      if (channel.epgData != null) {
                        allPrograms.addAll(channel.epgData!);
                      }
                    }
                    
                    if (allPrograms.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.schedule,
                              size: 64,
                              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No EPG data available',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'EPG data will appear here when available',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                              ),
                            ),
                          ],
                        ),
                      );
                    }
                    
                    return EPGWidget(
                      programs: allPrograms,
                      onProgramSelected: (program) {
                        widget.onChannelSelected?.call(program.channelId, program.title);
                        Navigator.pop(context);
                      },
                      showTimeline: true,
                      showChannelNames: true,
                      rowHeight: 80,
                      timeSlotWidth: 120,
                    );
                  }
                  
                  return Center(
                    child: Text(
                      'Unable to load EPG data',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  );
                },
              ),
            ),
            
            // Footer
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: Theme.of(context).dividerColor,
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 16,
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Select a program to switch to that channel',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                      ),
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

  Widget _buildTimeButton(String label, VoidCallback onPressed) {
    return GradientButton(
      onPressed: onPressed,
      child: Text(label),
    );
  }

  void _goToNow() {
    // Implementation for going to current time
  }

  void _goToNextHours(int hours) {
    // Implementation for navigating to future time
  }

  void _goToEvening() {
    // Implementation for going to evening time
  }

  void _toggleViewMode() {
    // Implementation for changing view mode
  }

  void _refreshEPG() {
    _loadEPGData();
  }
}