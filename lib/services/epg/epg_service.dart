import 'dart:convert';
import 'package:xml/xml.dart';
import 'package:rose_player/domain/entities/playlist_entities.dart';

class EPGService {
  List<EPGProgram> parseEPG(String xmlContent) {
    final programs = <EPGProgram>[];
    
    try {
      final document = XmlDocument.parse(xmlContent);
      final tvElement = document.findElements('tv').first;
      
      // Parse channel information first
      final channels = <String, String>{};
      for (final channel in tvElement.findElements('channel')) {
        final id = channel.getAttribute('id');
        final displayName = channel.findElements('display-name').firstOrNull?.text;
        if (id != null && displayName != null) {
          channels[id] = displayName;
        }
      }
      
      // Parse programs
      for (final programme in tvElement.findElements('programme')) {
        try {
          final channelId = programme.getAttribute('channel');
          final start = programme.getAttribute('start');
          final stop = programme.getAttribute('stop');
          
          if (channelId != null && start != null && stop != null) {
            final title = programme.findElements('title').firstOrNull?.text ?? 'Unknown Program';
            final description = programme.findElements('desc').firstOrNull?.text;
            final category = programme.findElements('category').firstOrNull?.text;
            final icon = programme.findElements('icon').firstOrNull?.getAttribute('src');
            
            final program = EPGProgram(
              id: '${channelId}_${start}_$stop',
              channelId: channelId,
              title: title,
              description: description,
              startTime: _parseEPGTime(start),
              endTime: _parseEPGTime(stop),
              category: category,
              icon: icon,
            );
            
            programs.add(program);
          }
        } catch (e) {
          print('Error parsing EPG program: $e');
        }
      }
    } catch (e) {
      print('Error parsing EPG XML: $e');
    }
    
    return programs;
  }
  
  DateTime _parseEPGTime(String timeString) {
    // Parse EPG time format (YYYYMMDDHHMMSS +0000)
    try {
      final regex = RegExp(r'(\d{4})(\d{2})(\d{2})(\d{2})(\d{2})(\d{2})\s*([+-]\d{4})?');
      final match = regex.firstMatch(timeString);
      
      if (match != null) {
        final year = int.parse(match.group(1)!);
        final month = int.parse(match.group(2)!);
        final day = int.parse(match.group(3)!);
        final hour = int.parse(match.group(4)!);
        final minute = int.parse(match.group(5)!);
        final second = int.parse(match.group(6)!);
        
        return DateTime(year, month, day, hour, minute, second);
      }
    } catch (e) {
      print('Error parsing EPG time: $e');
    }
    
    return DateTime.now();
  }
  
  List<EPGProgram> getProgramsForChannel(List<EPGProgram> programs, String channelId) {
    return programs.where((program) => program.channelId == channelId).toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
  }
  
  List<EPGProgram> getCurrentPrograms(List<EPGProgram> programs) {
    final now = DateTime.now();
    return programs.where((program) => 
      now.isAfter(program.startTime) && now.isBefore(program.endTime)).toList();
  }
  
  List<EPGProgram> getUpcomingPrograms(List<EPGProgram> programs, {int limit = 10}) {
    final now = DateTime.now();
    final upcoming = programs.where((program) => program.startTime.isAfter(now)).toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
    
    return upcoming.take(limit).toList();
  }
  
  List<EPGProgram> getProgramsForTimeRange(List<EPGProgram> programs, DateTime start, DateTime end) {
    return programs.where((program) => 
      program.startTime.isBefore(end) && program.endTime.isAfter(start)).toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
  }
  
  Map<String, List<EPGProgram>> groupProgramsByChannel(List<EPGProgram> programs) {
    final grouped = <String, List<EPGProgram>>{};
    
    for (final program in programs) {
      grouped.putIfAbsent(program.channelId, () => []).add(program);
    }
    
    // Sort programs within each channel
    for (final channelPrograms in grouped.values) {
      channelPrograms.sort((a, b) => a.startTime.compareTo(b.startTime));
    }
    
    return grouped;
  }
  
  List<EPGProgram> searchPrograms(List<EPGProgram> programs, String query) {
    final lowerQuery = query.toLowerCase();
    return programs.where((program) => 
      program.title.toLowerCase().contains(lowerQuery) ||
      (program.description?.toLowerCase().contains(lowerQuery) ?? false) ||
      (program.category?.toLowerCase().contains(lowerQuery) ?? false)).toList();
  }
  
  // Generate EPG XML for testing
  String generateTestEPG() {
    final now = DateTime.now();
    final programs = <String>[];
    
    for (int i = 0; i < 24; i++) {
      final startTime = now.add(Duration(hours: i));
      final endTime = startTime.add(const Duration(hours: 1));
      
      programs.add('''
    <programme start="${_formatEPGTime(startTime)}" stop="${_formatEPGTime(endTime)}" channel="channel_$i">
      <title lang="en">Test Program $i</title>
      <desc lang="en">This is a test program description for program $i.</desc>
      <category lang="en">Test Category</category>
      <icon src="https://example.com/icon$i.jpg"/>
    </programme>''');
    }
    
    return '''<?xml version="1.0" encoding="UTF-8"?>
<tv generator-info-name="Rose Technology EPG Generator">
  <channel id="channel_1">
    <display-name lang="en">Test Channel 1</display-name>
    <icon src="https://example.com/logo1.png"/>
  </channel>
  ${programs.join('\n')}
</tv>''';  }
  
  String _formatEPGTime(DateTime time) {
    return '${time.year.toString().padLeft(4, '0')}${time.month.toString().padLeft(2, '0')}${time.day.toString().padLeft(2, '0')}${time.hour.toString().padLeft(2, '0')}${time.minute.toString().padLeft(2, '0')}${time.second.toString().padLeft(2, '0')} +0000';
  }
}