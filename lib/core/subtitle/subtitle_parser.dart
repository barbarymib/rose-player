import 'dart:convert';
import 'package:rose_player/core/subtitle/subtitle_model.dart';

/// Parses various subtitle formats
class SubtitleParser {
  static const List<String> supportedFormats = [
    'srt',
    'vtt',
    'ass',
    'ssa',
    'ttml',
    'xml',
  ];

  /// Parse subtitle content based on format
  static List<SubtitleCue> parse({
    required String content,
    required String format,
    String? encoding = 'utf-8',
  }) {
    try {
      final decodedContent = _decodeContent(content, encoding);
      
      switch (format.toLowerCase()) {
        case 'srt':
          return _parseSRT(decodedContent);
        case 'vtt':
          return _parseVTT(decodedContent);
        case 'ass':
        case 'ssa':
          return _parseASS(decodedContent);
        case 'ttml':
        case 'xml':
          return _parseTTML(decodedContent);
        default:
          throw UnsupportedError('Unsupported subtitle format: $format');
      }
    } catch (e) {
      throw SubtitleParseException('Failed to parse subtitle: $e');
    }
  }

  /// Parse SRT format
  static List<SubtitleCue> _parseSRT(String content) {
    final cues = <SubtitleCue>[];
    final blocks = content.trim().split(RegExp(r'\n\s*\n'));

    for (final block in blocks) {
      final lines = block.trim().split('\n');
      if (lines.length < 3) continue;

      // Parse timing line
      final timingLine = lines[1];
      final timingMatch = RegExp(r'(\d{2}):(\d{2}):(\d{2}),(\d{3})\s*-->\s*(\d{2}):(\d{2}):(\d{2}),(\d{3})')
          .firstMatch(timingLine);

      if (timingMatch == null) continue;

      final startTime = Duration(
        hours: int.parse(timingMatch.group(1)!),
        minutes: int.parse(timingMatch.group(2)!),
        seconds: int.parse(timingMatch.group(3)!),
        milliseconds: int.parse(timingMatch.group(4)!),
      );

      final endTime = Duration(
        hours: int.parse(timingMatch.group(5)!),
        minutes: int.parse(timingMatch.group(6)!),
        seconds: int.parse(timingMatch.group(7)!),
        milliseconds: int.parse(timingMatch.group(8)!),
      );

      // Parse text lines
      final textLines = lines.sublist(2);
      final text = textLines.join('\n').replaceAll(RegExp(r'<[^>]*>'), '');

      cues.add(SubtitleCue(
        startTime: startTime,
        endTime: endTime,
        text: text.trim(),
        identifier: lines[0],
      ));
    }

    return cues;
  }

  /// Parse VTT format
  static List<SubtitleCue> _parseVTT(String content) {
    final cues = <SubtitleCue>[];
    final lines = content.trim().split('\n');
    
    // Skip WEBVTT header
    int startIndex = 0;
    if (lines.isNotEmpty && lines[0].contains('WEBVTT')) {
      startIndex = 1;
    }

    String? currentCueId;
    Duration? currentStart;
    Duration? currentEnd;
    final currentText = StringBuffer();

    for (int i = startIndex; i < lines.length; i++) {
      final line = lines[i].trim();

      if (line.isEmpty) {
        // End of current cue
        if (currentStart != null && currentEnd != null && currentText.isNotEmpty) {
          cues.add(SubtitleCue(
            startTime: currentStart!,
            endTime: currentEnd!,
            text: currentText.toString().trim(),
            identifier: currentCueId,
          ));
        }
        
        // Reset for next cue
        currentCueId = null;
        currentStart = null;
        currentEnd = null;
        currentText.clear();
        continue;
      }

      // Check if this is a timing line
      final timingMatch = RegExp(r'(\d{2}):(\d{2}):(\d{2})\.(\d{3})\s*-->\s*(\d{2}):(\d{2}):(\d{2})\.(\d{3})')
          .firstMatch(line);

      if (timingMatch != null) {
        currentStart = Duration(
          hours: int.parse(timingMatch.group(1)!),
          minutes: int.parse(timingMatch.group(2)!),
          seconds: int.parse(timingMatch.group(3)!),
          milliseconds: int.parse(timingMatch.group(4)!),
        );

        currentEnd = Duration(
          hours: int.parse(timingMatch.group(5)!),
          minutes: int.parse(timingMatch.group(6)!),
          seconds: int.parse(timingMatch.group(7)!),
          milliseconds: int.parse(timingMatch.group(8)!),
        );
        continue;
      }

      // Check if this is a cue identifier
      if (currentStart == null && RegExp(r'^\d+$').hasMatch(line)) {
        currentCueId = line;
        continue;
      }

      // This is text content
      if (currentText.isNotEmpty) currentText.write('\n');
      currentText.write(line);
    }

    // Handle last cue if exists
    if (currentStart != null && currentEnd != null && currentText.isNotEmpty) {
      cues.add(SubtitleCue(
        startTime: currentStart!,
        endTime: currentEnd!,
        text: currentText.toString().trim(),
        identifier: currentCueId,
      ));
    }

    return cues;
  }

  /// Parse ASS/SSA format
  static List<SubtitleCue> _parseASS(String content) {
    final cues = <SubtitleCue>[];
    final lines = content.trim().split('\n');
    
    bool inEvents = false;
    String? formatLine;

    for (final line in lines) {
      final trimmedLine = line.trim();

      if (trimmedLine == '[Events]') {
        inEvents = true;
        continue;
      }

      if (inEvents) {
        if (trimmedLine.startsWith('Format:')) {
          formatLine = trimmedLine;
          continue;
        }

        if (trimmedLine.startsWith('Dialogue:')) {
          final dialogue = _parseAssDialogue(trimmedLine, formatLine);
          if (dialogue != null) {
            cues.add(dialogue);
          }
        }
      }
    }

    return cues;
  }

  /// Parse TTML format
  static List<SubtitleCue> _parseTTML(String content) {
    final cues = <SubtitleCue>[];
    
    // Basic TTML parsing - this is a simplified implementation
    final cueRegex = RegExp(r'<p[^>]*begin="([^"]*)"[^>]*end="([^"]*)"[^>]*>([^<]*)</p>');
    final matches = cueRegex.allMatches(content);

    for (final match in matches) {
      final startTime = _parseTtmlTime(match.group(1)!);
      final endTime = _parseTtmlTime(match.group(2)!);
      final text = match.group(3)!.trim();

      if (startTime != null && endTime != null && text.isNotEmpty) {
        cues.add(SubtitleCue(
          startTime: startTime,
          endTime: endTime,
          text: text,
        ));
      }
    }

    return cues;
  }

  /// Parse ASS dialogue line
  static SubtitleCue? _parseAssDialogue(String line, String? formatLine) {
    if (!line.startsWith('Dialogue:')) return null;

    final parts = line.substring('Dialogue:'.length).split(',');
    if (parts.length < 3) return null;

    final startTime = _parseAssTime(parts[0].trim());
    final endTime = _parseAssTime(parts[1].trim());
    
    if (startTime == null || endTime == null) return null;

    // Extract text (everything after timing info)
    final textParts = parts.sublist(2);
    final text = textParts.join(',').trim();

    return SubtitleCue(
      startTime: startTime,
      endTime: endTime,
      text: _removeAssTags(text),
    );
  }

  /// Parse ASS time format
  static Duration? _parseAssTime(String time) {
    final match = RegExp(r'(\d+):(\d{2}):(\d{2})\.(\d{2})').firstMatch(time);
    if (match == null) return null;

    return Duration(
      hours: int.parse(match.group(1)!),
      minutes: int.parse(match.group(2)!),
      seconds: int.parse(match.group(3)!),
      milliseconds: int.parse(match.group(4)!) * 10,
    );
  }

  /// Parse TTML time format
  static Duration? _parseTtmlTime(String time) {
    // Handle different TTML time formats
    final match = RegExp(r'(\d{2}):(\d{2}):(\d{2})\.(\d{3})').firstMatch(time);
    if (match != null) {
      return Duration(
        hours: int.parse(match.group(1)!),
        minutes: int.parse(match.group(2)!),
        seconds: int.parse(match.group(3)!),
        milliseconds: int.parse(match.group(4)!),
      );
    }

    // Try hours:minutes:seconds format
    final match2 = RegExp(r'(\d{2}):(\d{2}):(\d{2})').firstMatch(time);
    if (match2 != null) {
      return Duration(
        hours: int.parse(match2.group(1)!),
        minutes: int.parse(match2.group(2)!),
        seconds: int.parse(match2.group(3)!),
      );
    }

    return null;
  }

  /// Remove ASS formatting tags
  static String _removeAssTags(String text) {
    return text.replaceAllMapped(RegExp(r'\{[^}]*\}'), (match) => '');
  }

  /// Decode content based on encoding
  static String _decodeContent(String content, String? encoding) {
    if (encoding != null && encoding.toLowerCase() != 'utf-8') {
      try {
        final bytes = base64.decode(content);
        return utf8.decode(bytes);
      } catch (e) {
        // If decoding fails, return original content
        return content;
      }
    }
    return content;
  }

  /// Convert subtitle cues to SRT format
  static String toSRT(List<SubtitleCue> cues) {
    final buffer = StringBuffer();
    
    for (int i = 0; i < cues.length; i++) {
      final cue = cues[i];
      buffer.writeln(i + 1);
      buffer.writeln('${_formatDuration(cue.startTime)} --> ${_formatDuration(cue.endTime)}');
      buffer.writeln(cue.text);
      buffer.writeln();
    }
    
    return buffer.toString();
  }

  /// Convert subtitle cues to VTT format
  static String toVTT(List<SubtitleCue> cues) {
    final buffer = StringBuffer();
    buffer.writeln('WEBVTT');
    buffer.writeln();
    
    for (int i = 0; i < cues.length; i++) {
      final cue = cues[i];
      if (cue.identifier != null) {
        buffer.writeln(cue.identifier);
      }
      buffer.writeln('${_formatDurationVTT(cue.startTime)} --> ${_formatDurationVTT(cue.endTime)}');
      buffer.writeln(cue.text);
      buffer.writeln();
    }
    
    return buffer.toString();
  }

  /// Format duration for SRT
  static String _formatDuration(Duration duration) {
    final hours = duration.inHours.toString().padLeft(2, '0');
    final minutes = (duration.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    final milliseconds = (duration.inMilliseconds % 1000).toString().padLeft(3, '0');
    
    return '$hours:$minutes:$seconds,$milliseconds';
  }

  /// Format duration for VTT
  static String _formatDurationVTT(Duration duration) {
    final hours = duration.inHours.toString().padLeft(2, '0');
    final minutes = (duration.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    final milliseconds = (duration.inMilliseconds % 1000).toString().padLeft(3, '0');
    
    return '$hours:$minutes:$seconds.$milliseconds';
  }

  /// Validate subtitle format
  static bool isValidFormat(String content, String format) {
    try {
      parse(content: content, format: format);
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Detect subtitle format from content
  static String? detectFormat(String content) {
    final trimmed = content.trim();

    if (trimmed.startsWith('WEBVTT')) {
      return 'vtt';
    }

    if (trimmed.contains('[Script Info]') || trimmed.contains('[V4+ Styles]')) {
      return 'ass';
    }

    if (trimmed.contains('<tt') || trimmed.contains('<?xml')) {
      return 'ttml';
    }

    // Check for SRT pattern
    if (RegExp(r'^\d+\s*\n\d{2}:\d{2}:\d{2},\d{3}\s*-->\s*\d{2}:\d{2}:\d{2},\d{3}').hasMatch(trimmed)) {
      return 'srt';
    }

    return null;
  }
}

/// Exception thrown when subtitle parsing fails
class SubtitleParseException implements Exception {
  final String message;
  
  SubtitleParseException(this.message);
  
  @override
  String toString() => 'SubtitleParseException: $message';
}