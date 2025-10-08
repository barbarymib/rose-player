import 'dart:convert';
import 'dart:io';
import 'package:xml/xml.dart';
import 'package:dio/dio.dart';
import 'package:rose_player/core/logging/logger.dart';
import 'package:rose_player/services/parser/epg_xml_parser.dart';
import 'package:rose_player/services/parser/xml_parser.dart';
import 'models/epg_channel.dart';
import 'models/epg_program.dart';

class EpgService {
  final Dio _dio;
  final Logger _logger;
  final EpgXmlParser _epgXmlParser;

  EpgService({
    Dio? dio,
    Logger? logger,
    EpgXmlParser? epgXmlParser,
  }) : _dio = dio ?? Dio(),
       _logger = logger ?? Logger(),
       _epgXmlParser = epgXmlParser ?? EpgXmlParser();

  /// Parse EPG data from XML string using enhanced XML parser
  Future<Map<String, List<EpgProgram>>> parseEpgXml(String xmlString) async {
    try {
      _logger.log('Parsing EPG XML using enhanced parser');
      return await _epgXmlParser.parseEpgXml(xmlString);
    } catch (e, stackTrace) {
      _logger.error('Failed to parse EPG XML with enhanced parser, falling back to legacy parser', error: e, stackTrace: stackTrace);
      // Fallback to legacy parser for backward compatibility
      return await _parseEpgXmlLegacy(xmlString);
    }
  }

  /// Legacy EPG XML parser for backward compatibility
  Future<Map<String, List<EpgProgram>>> _parseEpgXmlLegacy(String xmlString) async {
    try {
      final document = XmlDocument.parse(xmlString);
      final channels = <String, EpgChannel>{};
      final programs = <String, List<EpgProgram>>{};

      // Parse channels
      final channelElements = document.findAllElements('channel');
      for (final channelElement in channelElements) {
        final channel = _parseChannel(channelElement);
        channels[channel.id] = channel;
        programs[channel.id] = [];
      }

      // Parse programs
      final programmeElements = document.findAllElements('programme');
      for (final programmeElement in programmeElements) {
        final program = _parseProgram(programmeElement);
        if (programs.containsKey(program.channelId)) {
          programs[program.channelId]!.add(program);
        }
      }

      // Sort programs by start time
      for (final channelId in programs.keys) {
        programs[channelId]!.sort((a, b) => a.startTime.compareTo(b.startTime));
      }

      _logger.log('Parsed EPG data (legacy): ${channels.length} channels, ${programmeElements.length} programs');
      return programs;
    } catch (e, stackTrace) {
      _logger.error('Failed to parse EPG XML with legacy parser', error: e, stackTrace: stackTrace);
      throw EpgParsingException('Failed to parse EPG XML: $e');
    }
  }

  /// Load EPG data from URL
  Future<Map<String, List<EpgProgram>>> loadEpgFromUrl(String url) async {
    try {
      _logger.log('Loading EPG from URL: $url');
      final response = await _dio.get(url);
      
      if (response.statusCode == 200) {
        return await parseEpgXml(response.data);
      } else {
        throw EpgLoadingException('Failed to load EPG: HTTP ${response.statusCode}');
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to load EPG from URL', error: e, stackTrace: stackTrace);
      throw EpgLoadingException('Failed to load EPG from URL: $e');
    }
  }

  /// Load EPG data from file
  Future<Map<String, List<EpgProgram>>> loadEpgFromFile(String filePath) async {
    try {
      _logger.log('Loading EPG from file: $filePath');
      final file = File(filePath);
      final content = await file.readAsString();
      return await parseEpgXml(content);
    } catch (e, stackTrace) {
      _logger.error('Failed to load EPG from file', error: e, stackTrace: stackTrace);
      throw EpgLoadingException('Failed to load EPG from file: $e');
    }
  }

  /// Get current programs for all channels
  Map<String, EpgProgram?> getCurrentPrograms(Map<String, List<EpgProgram>> epgData) {
    final now = DateTime.now();
    final currentPrograms = <String, EpgProgram?>{};

    for (final entry in epgData.entries) {
      final channelId = entry.key;
      final programs = entry.value;
      
      // Find program that is currently airing
      EpgProgram? currentProgram;
      for (final program in programs) {
        if (program.startTime.isBefore(now) && program.endTime.isAfter(now)) {
          currentProgram = program;
          break;
        }
      }
      
      currentPrograms[channelId] = currentProgram;
    }

    return currentPrograms;
  }

  /// Get upcoming programs for a channel
  List<EpgProgram> getUpcomingPrograms(String channelId, Map<String, List<EpgProgram>> epgData, {int limit = 5}) {
    final now = DateTime.now();
    final programs = epgData[channelId] ?? [];
    
    return programs
        .where((program) => program.startTime.isAfter(now))
        .take(limit)
        .toList();
  }

  /// Search programs by title or description
  List<EpgProgram> searchPrograms(Map<String, List<EpgProgram>> epgData, String query) {
    final results = <EpgProgram>[];
    final lowerQuery = query.toLowerCase();

    for (final programs in epgData.values) {
      for (final program in programs) {
        if (program.title.toLowerCase().contains(lowerQuery) ||
            (program.description?.toLowerCase().contains(lowerQuery) ?? false)) {
          results.add(program);
        }
      }
    }

    return results;
  }

  /// Get programs for a specific time range
  List<EpgProgram> getProgramsForTimeRange(
    Map<String, List<EpgProgram>> epgData,
    DateTime startTime,
    DateTime endTime,
  ) {
    final results = <EpgProgram>[];

    for (final programs in epgData.values) {
      for (final program in programs) {
        if (program.startTime.isBefore(endTime) && program.endTime.isAfter(startTime)) {
          results.add(program);
        }
      }
    }

    return results;
  }

  /// Validate EPG XML structure
  Future<EpgValidationResult> validateEpgXml(String xmlString) async {
    return await _epgXmlParser.validateEpgXml(xmlString);
  }

  /// Extract EPG metadata
  Future<EpgMetadata> extractEpgMetadata(String xmlString) async {
    return await _epgXmlParser.extractMetadata(xmlString);
  }

  /// Parse EPG with validation and error reporting
  Future<Map<String, List<EpgProgram>>> parseEpgXmlWithValidation(String xmlString) async {
    try {
      _logger.log('Validating EPG XML before parsing');
      
      // Validate first
      final validation = await validateEpgXml(xmlString);
      
      if (!validation.isValid) {
        _logger.log('EPG XML validation failed with ${validation.issues.length} issues');
        for (final issue in validation.issues) {
          _logger.log('Validation issue: $issue');
        }
        
        // You can choose to throw an exception or continue with parsing
        // For now, let's continue but log the issues
      }
      
      // Parse the XML
      return await parseEpgXml(xmlString);
      
    } catch (e, stackTrace) {
      _logger.error('Failed to parse EPG XML with validation', error: e, stackTrace: stackTrace);
      throw EpgParsingException('Failed to parse EPG XML with validation: $e');
    }
  }

  /// Load and validate EPG from URL
  Future<Map<String, List<EpgProgram>>> loadEpgFromUrlWithValidation(
    String url, {
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    try {
      _logger.log('Loading EPG from URL with validation: $url');
      
      final response = await _dio.get(
        url,
        options: Options(
          headers: headers,
          sendTimeout: timeout,
          receiveTimeout: timeout,
        ),
      );
      
      if (response.statusCode == 200) {
        return await parseEpgXmlWithValidation(response.data);
      } else {
        throw EpgLoadingException('Failed to load EPG: HTTP ${response.statusCode}');
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to load EPG from URL with validation', error: e, stackTrace: stackTrace);
      throw EpgLoadingException('Failed to load EPG from URL with validation: $e');
    }
  }

  // Private helper methods

  EpgChannel _parseChannel(XmlElement channelElement) {
    final id = channelElement.getAttribute('id') ?? '';
    final name = channelElement.findElements('display-name').firstOrNull?.text ?? '';
    final icon = channelElement.findElements('icon').firstOrNull?.getAttribute('src');
    
    return EpgChannel(
      id: id,
      name: name,
      logo: icon,
    );
  }

  EpgProgram _parseProgram(XmlElement programmeElement) {
    final channelId = programmeElement.getAttribute('channel') ?? '';
    final startTime = _parseXmlTime(programmeElement.getAttribute('start') ?? '');
    final endTime = _parseXmlTime(programmeElement.getAttribute('stop') ?? '');
    
    final title = programmeElement.findElements('title').firstOrNull?.text ?? '';
    final description = programmeElement.findElements('desc').firstOrNull?.text;
    final category = programmeElement.findElements('category').firstOrNull?.text;
    final rating = programmeElement.findElements('rating').firstOrNull?.text;
    
    // Parse additional metadata
    final metadata = <String, dynamic>{};
    
    // Language
    final language = programmeElement.findElements('title').firstOrNull?.getAttribute('lang');
    if (language != null) metadata['language'] = language;
    
    // Country
    final country = programmeElement.findElements('country').firstOrNull?.text;
    if (country != null) metadata['country'] = country;
    
    // Year
    final year = programmeElement.findElements('date').firstOrNull?.text;
    if (year != null) metadata['year'] = year;
    
    // Credits (director, actors)
    final creditsElement = programmeElement.findElements('credits').firstOrNull;
    if (creditsElement != null) {
      final director = creditsElement.findElements('director').firstOrNull?.text;
      if (director != null) metadata['director'] = director;
      
      final actors = creditsElement.findElements('actor').map((e) => e.text).toList();
      if (actors.isNotEmpty) metadata['actors'] = actors;
    }
    
    // Icon
    final iconElement = programmeElement.findElements('icon').firstOrNull;
    final icon = iconElement?.getAttribute('src');

    return EpgProgram(
      id: '${channelId}_${startTime.millisecondsSinceEpoch}',
      channelId: channelId,
      title: title,
      description: description,
      startTime: startTime,
      endTime: endTime,
      category: category,
      rating: rating,
      language: language,
      country: country,
      year: year,
      director: metadata['director'],
      actors: metadata['actors']?.cast<String>(),
      icon: icon,
      metadata: metadata,
    );
  }

  DateTime _parseXmlTime(String xmlTime) {
    // XMLTV format: YYYYMMDDHHMMSS +offset
    if (xmlTime.length < 14) return DateTime.now();
    
    try {
      final year = int.parse(xmlTime.substring(0, 4));
      final month = int.parse(xmlTime.substring(4, 6));
      final day = int.parse(xmlTime.substring(6, 8));
      final hour = int.parse(xmlTime.substring(8, 10));
      final minute = int.parse(xmlTime.substring(10, 12));
      final second = int.parse(xmlTime.substring(12, 14));
      
      return DateTime(year, month, day, hour, minute, second);
    } catch (e) {
      _logger.error('Failed to parse XML time: $xmlTime', error: e);
      return DateTime.now();
    }
  }
}

// Custom exceptions
class EpgException implements Exception {
  final String message;
  EpgException(this.message);
  
  @override
  String toString() => 'EPG Exception: $message';
}

class EpgParsingException extends EpgException {
  EpgParsingException(String message) : super(message);
}

class EpgLoadingException extends EpgException {
  EpgLoadingException(String message) : super(message);
}