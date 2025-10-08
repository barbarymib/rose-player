import 'package:flutter/material.dart';
import 'package:rose_player/domain/entities/playlist_entities.dart';
import 'package:rose_player/core/constants/app_constants.dart';

class EPGWidget extends StatefulWidget {
  final List<EPGProgram> programs;
  final Function(EPGProgram)? onProgramSelected;
  final bool showTimeline;
  final bool showChannelNames;
  final double rowHeight;
  final double timeSlotWidth;

  const EPGWidget({
    super.key,
    required this.programs,
    this.onProgramSelected,
    this.showTimeline = true,
    this.showChannelNames = true,
    this.rowHeight = 80,
    this.timeSlotWidth = 100,
  });

  @override
  State<EPGWidget> createState() => _EPGWidgetState();
}

class _EPGWidgetState extends State<EPGWidget> {
  late ScrollController _horizontalController;
  late ScrollController _verticalController;
  DateTime _currentTime = DateTime.now();
  late DateTime _startTime;
  late DateTime _endTime;

  @override
  void initState() {
    super.initState();
    _horizontalController = ScrollController();
    _verticalController = ScrollController();
    
    // Set time range for EPG (current time - 2 hours to current time + 6 hours)
    _startTime = _currentTime.subtract(const Duration(hours: 2));
    _endTime = _currentTime.add(const Duration(hours: 6));
    
    // Auto-scroll to current time
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToCurrentTime();
    });
  }

  @override
  void dispose() {
    _horizontalController.dispose();
    _verticalController.dispose();
    super.dispose();
  }

  void _scrollToCurrentTime() {
    final currentTimeOffset = _currentTime.difference(_startTime).inMinutes * 
                             (widget.timeSlotWidth / 60);
    
    if (_horizontalController.hasClients) {
      _horizontalController.animateTo(
        currentTimeOffset - MediaQuery.of(context).size.width / 2,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }
  }

  List<DateTime> _getTimeSlots() {
    final slots = <DateTime>[];
    DateTime current = _startTime;
    
    while (current.isBefore(_endTime)) {
      slots.add(current);
      current = current.add(const Duration(hours: 1));
    }
    
    return slots;
  }

  Map<String, List<EPGProgram>> _groupProgramsByChannel() {
    final grouped = <String, List<EPGProgram>>{};
    
    for (final program in widget.programs) {
      if (program.startTime.isBefore(_endTime) && program.endTime.isAfter(_startTime)) {
        grouped.putIfAbsent(program.channelId, () => []).add(program);
      }
    }
    
    // Sort programs within each channel
    for (final programs in grouped.values) {
      programs.sort((a, b) => a.startTime.compareTo(b.startTime));
    }
    
    return grouped;
  }

  double _getProgramLeft(EPGProgram program) {
    final totalDuration = _endTime.difference(_startTime).inMinutes;
    final startOffset = program.startTime.difference(_startTime).inMinutes;
    return (startOffset / totalDuration) * _getTotalWidth();
  }

  double _getProgramWidth(EPGProgram program) {
    final totalDuration = _endTime.difference(_startTime).inMinutes;
    final programDuration = program.endTime.difference(program.startTime).inMinutes;
    return (programDuration / totalDuration) * _getTotalWidth();
  }

  double _getTotalWidth() {
    final totalDuration = _endTime.difference(_startTime).inMinutes;
    return (totalDuration / 60) * widget.timeSlotWidth;
  }

  Color _getProgramColor(EPGProgram program) {
    if (program.isCurrentlyAiring) {
      return Theme.of(context).colorScheme.primary.withOpacity(0.8);
    } else if (program.isUpcoming) {
      return Theme.of(context).colorScheme.secondary.withOpacity(0.6);
    } else {
      return Theme.of(context).colorScheme.surface.withOpacity(0.5);
    }
  }

  @override
  Widget build(BuildContext context) {
    final timeSlots = _getTimeSlots();
    final groupedPrograms = _groupProgramsByChannel();
    final channelIds = groupedPrograms.keys.toList();

    return Column(
      children: [
        // Timeline header
        if (widget.showTimeline) ...[
          Container(
            height: 40,
            color: Theme.of(context).colorScheme.surface.withOpacity(0.8),
            child: Row(
              children: [
                if (widget.showChannelNames)
                  Container(
                    width: 120,
                    alignment: Alignment.center,
                    child: Text(
                      'Channels',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                Expanded(
                  child: ListView.builder(
                    controller: _horizontalController,
                    scrollDirection: Axis.horizontal,
                    itemCount: timeSlots.length,
                    itemBuilder: (context, index) {
                      final time = timeSlots[index];
                      return Container(
                        width: widget.timeSlotWidth,
                        alignment: Alignment.center,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${time.hour.toString().padLeft(2, '0')}:00',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              _getDayLabel(time),
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                fontSize: 10,
                                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
        ],
        
        // EPG content
        Expanded(
          child: Row(
            children: [
              // Channel names column
              if (widget.showChannelNames)
                Container(
                  width: 120,
                  color: Theme.of(context).colorScheme.surface.withOpacity(0.5),
                  child: ListView.builder(
                    itemCount: channelIds.length,
                    itemBuilder: (context, index) {
                      final channelId = channelIds[index];
                      return Container(
                        height: widget.rowHeight,
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          'Channel ${channelId.split('_').last}',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    },
                  ),
                ),
              
              // Programs grid
              Expanded(
                child: SingleChildScrollView(
                  controller: _verticalController,
                  child: SizedBox(
                    height: channelIds.length * widget.rowHeight,
                    child: Stack(
                      children: [
                        // Time grid lines
                        Positioned.fill(
                          child: Row(
                            children: timeSlots.map((time) {
                              return Container(
                                width: widget.timeSlotWidth,
                                decoration: BoxDecoration(
                                  border: Border(
                                    right: BorderSide(
                                      color: Theme.of(context).dividerColor.withOpacity(0.3),
                                      width: 1,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        
                        // Program blocks
                        ...channelIds.asMap().entries.map((entry) {
                          final channelIndex = entry.key;
                          final channelId = entry.value;
                          final programs = groupedPrograms[channelId] ?? [];
                          
                          return Positioned(
                            top: channelIndex * widget.rowHeight,
                            left: 0,
                            right: 0,
                            height: widget.rowHeight,
                            child: Stack(
                              children: programs.map((program) {
                                return Positioned(
                                  left: _getProgramLeft(program),
                                  width: _getProgramWidth(program),
                                  top: 8,
                                  bottom: 8,
                                  child: _buildProgramBlock(program),
                                );
                              }).toList(),
                            ),
                          );
                        }).toList(),
                        
                        // Current time indicator
                        Positioned(
                          top: 0,
                          bottom: 0,
                          left: _getCurrentTimePosition(),
                          child: Container(
                            width: 2,
                            color: Theme.of(context).colorScheme.error,
                            child: Column(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).colorScheme.error,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProgramBlock(EPGProgram program) {
    return GestureDetector(
      onTap: () => widget.onProgramSelected?.call(program),
      child: Container(
        decoration: BoxDecoration(
          color: _getProgramColor(program),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: program.isCurrentlyAiring
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).dividerColor,
            width: program.isCurrentlyAiring ? 2 : 1,
          ),
        ),
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              program.title,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: program.isCurrentlyAiring
                    ? Theme.of(context).colorScheme.onPrimary
                    : Theme.of(context).colorScheme.onSurface,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (program.category != null) ...[
              const SizedBox(height: 2),
              Text(
                program.category!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 10,
                  color: (program.isCurrentlyAiring
                      ? Theme.of(context).colorScheme.onPrimary
                      : Theme.of(context).colorScheme.onSurface).withOpacity(0.7),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            Text(
              '${program.startTime.hour.toString().padLeft(2, '0')}:${program.startTime.minute.toString().padLeft(2, '0')} - '
              '${program.endTime.hour.toString().padLeft(2, '0')}:${program.endTime.minute.toString().padLeft(2, '0')}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 10,
                color: (program.isCurrentlyAiring
                    ? Theme.of(context).colorScheme.onPrimary
                    : Theme.of(context).colorScheme.onSurface).withOpacity(0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }

  double _getCurrentTimePosition() {
    final totalDuration = _endTime.difference(_startTime).inMinutes;
    final currentOffset = _currentTime.difference(_startTime).inMinutes;
    return (currentOffset / totalDuration) * _getTotalWidth();
  }

  String _getDayLabel(DateTime time) {
    final now = DateTime.now();
    if (time.day == now.day && time.month == now.month && time.year == now.year) {
      return 'Today';
    } else if (time.day == now.day + 1 && time.month == now.month && time.year == now.year) {
      return 'Tomorrow';
    }
    return '${time.day}/${time.month}';
  }
}