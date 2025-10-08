import 'package:flutter/material.dart';
import 'package:rose_player/core/epg/models/epg_program.dart';

class EpgTimeline extends StatelessWidget {
  final List<EpgProgram> programs;
  final DateTime currentTime;
  final Function(EpgProgram) onProgramTap;
  final double hourWidth;
  final double programHeight;

  const EpgTimeline({
    super.key,
    required this.programs,
    required this.currentTime,
    required this.onProgramTap,
    this.hourWidth = 120.0,
    this.programHeight = 60.0,
  });

  @override
  Widget build(BuildContext context) {
    if (programs.isEmpty) {
      return Center(
        child: Text(
          'No programs available',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
          ),
        ),
      );
    }

    // Calculate timeline range
    final startTime = _getTimelineStartTime();
    final endTime = _getTimelineEndTime();
    final totalHours = endTime.difference(startTime).inHours + 1;

    return Column(
      children: [
        // Time header
        _buildTimeHeader(context, startTime, endTime, totalHours),
        
        // Programs timeline
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: totalHours * hourWidth,
              child: Stack(
                children: [
                  // Grid lines
                  _buildGridLines(context, totalHours),
                  
                  // Programs
                  _buildPrograms(context, startTime),
                  
                  // Current time indicator
                  _buildCurrentTimeIndicator(context, startTime),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTimeHeader(BuildContext context, DateTime startTime, DateTime endTime, int totalHours) {
    return Container(
      height: 40,
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
          ),
        ),
      ),
      child: Row(
        children: List.generate(totalHours, (index) {
          final hour = startTime.add(Duration(hours: index));
          return Container(
            width: hourWidth,
            alignment: Alignment.center,
            child: Text(
              '${hour.hour.toString().padLeft(2, '0')}:00',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildGridLines(BuildContext context, int totalHours) {
    return Row(
      children: List.generate(totalHours, (index) {
        return Container(
          width: hourWidth,
          height: double.infinity,
          decoration: BoxDecoration(
            border: Border(
              right: BorderSide(
                color: Theme.of(context).colorScheme.outline.withOpacity(0.1),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildPrograms(BuildContext context, DateTime startTime) {
    return Column(
      children: programs.map((program) {
        final left = _calculateProgramLeft(program.startTime, startTime);
        final width = _calculateProgramWidth(program);
        
        return Container(
          height: programHeight,
          margin: const EdgeInsets.symmetric(vertical: 2),
          child: Stack(
            children: [
              Positioned(
                left: left,
                width: width,
                child: _buildProgramCard(context, program),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildProgramCard(BuildContext context, EpgProgram program) {
    final isCurrentlyAiring = program.isCurrentlyAiring;
    final progress = program.progress;
    
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onProgramTap(program),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          height: programHeight - 4,
          decoration: BoxDecoration(
            color: isCurrentlyAiring
                ? Theme.of(context).colorScheme.primaryContainer
                : Theme.of(context).colorScheme.surfaceVariant,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isCurrentlyAiring
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.outline.withOpacity(0.2),
              width: isCurrentlyAiring ? 2 : 1,
            ),
          ),
          padding: const EdgeInsets.all(8),
          child: Stack(
            children: [
              // Program info
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(
                    program.title,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: isCurrentlyAiring
                          ? Theme.of(context).colorScheme.onPrimaryContainer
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
                        color: isCurrentlyAiring
                            ? Theme.of(context).colorScheme.onPrimaryContainer.withOpacity(0.8)
                            : Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  
                  // Time info
                  const Spacer(),
                  Text(
                    _formatTimeRange(program),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: isCurrentlyAiring
                          ? Theme.of(context).colorScheme.onPrimaryContainer.withOpacity(0.8)
                          : Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                    ),
                  ),
                ],
              ),
              
              // Progress indicator for current program
              if (isCurrentlyAiring)
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      Theme.of(context).colorScheme.primary,
                    ),
                    minHeight: 2,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentTimeIndicator(BuildContext context, DateTime startTime) {
    final left = _calculateCurrentTimeLeft(startTime);
    
    return Positioned(
      left: left,
      top: 0,
      bottom: 0,
      child: Container(
        width: 2,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary,
          boxShadow: [
            BoxShadow(
              color: Theme.of(context).colorScheme.primary.withOpacity(0.5),
              blurRadius: 4,
              spreadRadius: 1,
            ),
          ],
        ),
      ),
    );
  }

  // Helper methods

  DateTime _getTimelineStartTime() {
    if (programs.isEmpty) return currentTime;
    
    final earliestProgram = programs.reduce((a, b) => 
      a.startTime.isBefore(b.startTime) ? a : b
    );
    
    // Start from the beginning of the hour
    return DateTime(
      earliestProgram.startTime.year,
      earliestProgram.startTime.month,
      earliestProgram.startTime.day,
      earliestProgram.startTime.hour,
    );
  }

  DateTime _getTimelineEndTime() {
    if (programs.isEmpty) return currentTime.add(const Duration(hours: 6));
    
    final latestProgram = programs.reduce((a, b) => 
      a.endTime.isAfter(b.endTime) ? a : b
    );
    
    // End at the next hour
    return DateTime(
      latestProgram.endTime.year,
      latestProgram.endTime.month,
      latestProgram.endTime.day,
      latestProgram.endTime.hour + 1,
    );
  }

  double _calculateProgramLeft(DateTime programStart, DateTime timelineStart) {
    final minutesFromStart = programStart.difference(timelineStart).inMinutes;
    return (minutesFromStart / 60) * hourWidth;
  }

  double _calculateProgramWidth(EpgProgram program) {
    final durationInHours = program.duration.inMinutes / 60;
    return durationInHours * hourWidth;
  }

  double _calculateCurrentTimeLeft(DateTime timelineStart) {
    final minutesFromStart = currentTime.difference(timelineStart).inMinutes;
    return (minutesFromStart / 60) * hourWidth;
  }

  String _formatTimeRange(EpgProgram program) {
    final startTime = '${program.startTime.hour.toString().padLeft(2, '0')}:${program.startTime.minute.toString().padLeft(2, '0')}';
    final endTime = '${program.endTime.hour.toString().padLeft(2, '0')}:${program.endTime.minute.toString().padLeft(2, '0')}';
    return '$startTime - $endTime';
  }
}