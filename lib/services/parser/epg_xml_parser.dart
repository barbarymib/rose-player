import 'dart:convert';
import 'package:xml/xml.dart';
import 'package:rose_player/core/logging/logger.dart';
import 'package:rose_player/core/epg/models/epg_channel.dart';
import 'package:rose_player/core/epg/models/epg_program.dart';
import 'xml_parser.dart';

/// Enhanced EPG XML parser with robust error handling and validation
class EpgXmlParser {
  final XmlParser _xmlParser;
  final Logger _logger;

  EpgXmlParser({
    XmlParser? xmlParser,
    Logger? logger,
  }) : _xmlParser = xmlParser ?? XmlParser(),
       _logger = logger ?? Logger();

  /// Parse EPG data from XML string
  Future<Map<String, List<EpgProgram>>> parseEpgXml(String xmlString) async {
    try {
      _logger.log('Starting EPG XML parsing');
      
      // Parse XML document
      final document = await _xmlParser.parseFromString(xmlString);
      
      // Extract channels and programs
      final channels = <String, EpgChannel>{};
      final programs = <String, List<EpgProgram>>{};

      // Parse channels
      final channelElements = document.findAllElements('channel');
      _logger.log('Found ${channelElements.length} channels');
      
      for (final channelElement in channelElements) {
        try {
          final channel = _parseChannel(channelElement);
          channels[channel.id] = channel;
          programs[channel.id] = [];
        } catch (e) {
          _logger.error('Failed to parse channel element', error: e);
          continue; // Skip invalid channels
        }
      }

      // Parse programs
      final programmeElements = document.findAllElements('programme');
      _logger.log('Found ${programmeElements.length} programs');
      
      for (final programmeElement in programmeElements) {
        try {
          final program = _parseProgram(programmeElement);
          if (programs.containsKey(program.channelId)) {
            programs[program.channelId]!.add(program);
          } else {
            _logger.log('Program channel ID not found: ${program.channelId}');
          }
        } catch (e) {
          _logger.error('Failed to parse program element', error: e);
          continue; // Skip invalid programs
        }
      }

      // Sort programs by start time for each channel
      for (final channelPrograms in programs.values) {
        channelPrograms.sort((a, b) => a.startTime.compareTo(b.startTime));
      }

      _logger.log('EPG parsing completed: ${channels.length} channels, ${programmeElements.length} programs');
      return programs;
      
    } catch (e, stackTrace) {
      _logger.error('Failed to parse EPG XML', error: e, stackTrace: stackTrace);
      throw EpgXmlParsingException('Failed to parse EPG XML: $e');
    }
  }

  /// Parse EPG from URL with caching support
  Future<Map<String, List<EpgProgram>>> parseEpgFromUrl(
    String url, {
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 30),
    bool enableCache = true,
  }) async {
    try {
      _logger.log('Loading EPG from URL: $url');
      
      final document = await _xmlParser.parseFromUrl(
        url,
        headers: headers,
        timeout: timeout,
      );
      
      // Convert document back to string for parsing
      final xmlString = document.toXmlString();
      return await parseEpgXml(xmlString);
      
    } catch (e, stackTrace) {
      _logger.error('Failed to load EPG from URL: $url', error: e, stackTrace: stackTrace);
      throw EpgXmlLoadingException('Failed to load EPG from URL: $e');
    }
  }

  /// Parse EPG from file
  Future<Map<String, List<EpgProgram>>> parseEpgFromFile(String filePath) async {
    try {
      _logger.log('Loading EPG from file: $filePath');
      
      final document = await _xmlParser.parseFromFile(filePath);
      final xmlString = document.toXmlString();
      return await parseEpgXml(xmlString);
      
    } catch (e, stackTrace) {
      _logger.error('Failed to load EPG from file: $filePath', error: e, stackTrace: stackTrace);
      throw EpgXmlLoadingException('Failed to load EPG from file: $e');
    }
  }

  /// Validate EPG XML structure
  Future<EpgValidationResult> validateEpgXml(String xmlString) async {
    try {
      final document = await _xmlParser.parseFromString(xmlString);
      
      final channels = document.findAllElements('channel').length;
      final programmes = document.findAllElements('programme').length;
      final hasRootElement = document.rootElement != null;
      final rootElementName = document.rootElement?.name.toString();
      
      final issues = <String>[];
      
      if (!hasRootElement) {
        issues.add('No root element found');
      } else if (rootElementName != 'tv') {
        issues.add('Root element should be "tv" but found "$rootElementName"');
      }
      
      if (channels == 0) {
        issues.add('No channel elements found');
      }
      
      if (programmes == 0) {
        issues.add('No programme elements found');
      }
      
      // Validate channel elements
      for (final channelElement in document.findAllElements('channel')) {
        final id = channelElement.getAttribute('id');
        if (id == null || id.isEmpty) {
          issues.add('Channel element missing id attribute');
        }
        
        final displayName = channelElement.findElements('display-name').firstOrNull?.text;
        if (displayName == null || displayName.isEmpty) {
          issues.add('Channel $id missing display-name');
        }
      }
      
      // Validate programme elements
      for (final programmeElement in document.findAllElements('programme')) {
        final channel = programmeElement.getAttribute('channel');
        final start = programmeElement.getAttribute('start');
        final stop = programmeElement.getAttribute('stop');
        
        if (channel == null || channel.isEmpty) {
          issues.add('Programme element missing channel attribute');
        }
        
        if (start == null || start.isEmpty) {
          issues.add('Programme element missing start attribute');
        }
        
        if (stop == null || stop.isEmpty) {
          issues.add('Programme element missing stop attribute');
        }
        
        final title = programmeElement.findElements('title').firstOrNull?.text;
        if (title == null || title.isEmpty) {
          issues.add('Programme missing title');
        }
      }
      
      return EpgValidationResult(
        isValid: issues.isEmpty,
        channels: channels,
        programmes: programmes,
        issues: issues,
      );
      
    } catch (e) {
      return EpgValidationResult(
        isValid: false,
        channels: 0,
        programmes: 0,
        issues: ['XML parsing error: $e'],
      );
    }
  }

  /// Extract EPG metadata
  Future<EpgMetadata> extractMetadata(String xmlString) async {
    try {
      final document = await _xmlParser.parseFromString(xmlString);
      
      final declaration = _xmlParser.getDeclarationInfo(document);
      final namespaces = _xmlParser.extractNamespaces(document.rootElement!);
      
      // Extract source info if available
      final sourceInfo = document.findAllElements('source-info').firstOrNull?.text;
      final generator = document.findAllElements('generator-info-name').firstOrNull?.text;
      
      // Extract date ranges
      DateTime? earliestDate;
      DateTime? latestDate;
      
      for (final programme in document.findAllElements('programme')) {
        final start = programme.getAttribute('start');
        final stop = programme.getAttribute('stop');
        
        if (start != null) {
          final startDate = _parseXmlTime(start);
          if (earliestDate == null || startDate.isBefore(earliestDate)) {
            earliestDate = startDate;
          }
        }
        
        if (stop != null) {
          final stopDate = _parseXmlTime(stop);
          if (latestDate == null || stopDate.isAfter(latestDate)) {
            latestDate = stopDate;
          }
        }
      }
      
      return EpgMetadata(
        xmlVersion: declaration?['version'] ?? '1.0',
        encoding: declaration?['encoding'] ?? 'UTF-8',
        namespaces: namespaces,
        sourceInfo: sourceInfo,
        generator: generator,
        earliestProgram: earliestDate,
        latestProgram: latestDate,
        totalChannels: document.findAllElements('channel').length,
        totalPrograms: document.findAllElements('programme').length,
      );
      
    } catch (e) {
      _logger.error('Failed to extract EPG metadata', error: e);
      return EpgMetadata.empty();
    }
  }

  // Private helper methods

  EpgChannel _parseChannel(XmlElement channelElement) {
    final id = channelElement.getAttribute('id') ?? '';
    
    if (id.isEmpty) {
      throw EpgXmlParsingException('Channel element missing id attribute');
    }

    final name = channelElement.findElements('display-name').firstOrNull?.text ?? '';
    final icon = channelElement.findElements('icon').firstOrNull?.getAttribute('src');
    
    // Parse additional channel metadata
    final metadata = <String, dynamic>{};
    
    // Language
    final language = channelElement.findElements('display-name').firstOrNull?.getAttribute('lang');
    if (language != null) metadata['language'] = language;
    
    // URL
    final url = channelElement.findElements('url').firstOrNull?.text;
    if (url != null) metadata['url'] = url;

    return EpgChannel(
      id: id,
      name: name.isEmpty ? 'Channel $id' : name,
      logo: icon,
      metadata: metadata.isNotEmpty ? metadata : null,
    );
  }

  EpgProgram _parseProgram(XmlElement programmeElement) {
    final channelId = programmeElement.getAttribute('channel') ?? '';
    final startTimeStr = programmeElement.getAttribute('start') ?? '';
    final endTimeStr = programmeElement.getAttribute('stop') ?? '';

    if (channelId.isEmpty) {
      throw EpgXmlParsingException('Programme element missing channel attribute');
    }
    
    if (startTimeStr.isEmpty || endTimeStr.isEmpty) {
      throw EpgXmlParsingException('Programme element missing time attributes');
    }

    final startTime = _parseXmlTime(startTimeStr);
    final endTime = _parseXmlTime(endTimeStr);

    if (startTime.isAfter(endTime)) {
      throw EpgXmlParsingException('Programme start time is after end time');
    }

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
    
    // Credits (director, actors, etc.)
    final creditsElement = programmeElement.findElements('credits').firstOrNull;
    if (creditsElement != null) {
      final director = creditsElement.findElements('director').firstOrNull?.text;
      if (director != null) metadata['director'] = director;
      
      final actors = creditsElement.findElements('actor').map((e) => e.text).toList();
      if (actors.isNotEmpty) metadata['actors'] = actors;
      
      final writers = creditsElement.findElements('writer').map((e) => e.text).toList();
      if (writers.isNotEmpty) metadata['writers'] = writers;
      
      final producers = creditsElement.findElements('producer').map((e) => e.text).toList();
      if (producers.isNotEmpty) metadata['producers'] = producers;
    }
    
    // Icon/Poster
    final icon = programmeElement.findElements('icon').firstOrNull?.getAttribute('src');
    
    // Episode information
    final episodeNum = programmeElement.findElements('episode-num').firstOrNull?.text;
    if (episodeNum != null) metadata['episode_number'] = episodeNum;
    
    // Subtitle
    final subtitle = programmeElement.findElements('sub-title').firstOrNull?.text;
    if (subtitle != null) metadata['subtitle'] = subtitle;

    return EpgProgram(
      id: '${channelId}_${startTime.millisecondsSinceEpoch}',
      channelId: channelId,
      title: title.isEmpty ? 'Unknown Program' : title,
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
      metadata: metadata.isNotEmpty ? metadata : null,
    );
  }

  DateTime _parseXmlTime(String xmlTime) {
    // XMLTV format: YYYYMMDDHHMMSS +offset or YYYYMMDDHHMMSS timezone
    if (xmlTime.length < 14) {
      throw EpgXmlParsingException('Invalid XML time format: $xmlTime');
    }
    
    try {
      final year = int.parse(xmlTime.substring(0, 4));
      final month = int.parse(xmlTime.substring(4, 6));
      final day = int.parse(xmlTime.substring(6, 8));
      final hour = int.parse(xmlTime.substring(8, 10));
      final minute = int.parse(xmlTime.substring(10, 12));
      final second = int.parse(xmlTime.substring(12, 14));
      
      return DateTime(year, month, day, hour, minute, second);
    } catch (e) {
      throw EpgXmlParsingException('Failed to parse XML time: $xmlTime');
    }
  }
}

/// Validation result for EPG XML
class EpgValidationResult {
  final bool isValid;
  final int channels;
  final int programmes;
  final List<String> issues;

  const EpgValidationResult({
    required this.isValid,
    required this.channels,
    required this.programmes,
    required this.issues,
  });

  @override
  String toString() {
    return 'EpgValidationResult(isValid: $isValid, channels: $channels, programmes: $programmes, issues: ${issues.length})';
  }
}

/// EPG metadata information
class EpgMetadata {
  final String xmlVersion;
  final String encoding;
  final Map<String, String> namespaces;
  final String? sourceInfo;
  final String? generator;
  final DateTime? earliestProgram;
  final DateTime? latestProgram;
  final int totalChannels;
  final int totalPrograms;

  const EpgMetadata({
    required this.xmlVersion,
    required this.encoding,
    required this.namespaces,
    this.sourceInfo,
    this.generator,
    this.earliestProgram,
    this.latestProgram,
    required this.totalChannels,
    required this.totalPrograms,
  });

  factory EpgMetadata.empty() {
    return const EpgMetadata(
      xmlVersion: '1.0',
      encoding: 'UTF-8',
      namespaces: {},
      totalChannels: 0,
      totalPrograms: 0,
    );
  }

  Duration? get timeSpan {
    if (earliestProgram == null || latestProgram == null) return null;
    return latestProgram!.difference(earliestProgram!);
  }

  @override
  String toString() {
    return 'EpgMetadata(xmlVersion: $xmlVersion, encoding: $encoding, '
           'totalChannels: $totalChannels, totalPrograms: $totalPrograms, '
           'timeSpan: ${timeSpan?.inHours}h)';
  }
}

/// Custom exceptions for EPG XML parsing
class EpgXmlException implements Exception {
  final String message;
  final dynamic originalError;

  EpgXmlException(this.message, [this.originalError]);

  @override
  String toString() => 'EPG XML Exception: $message${originalError != null ? ' ($originalError)' : ''}';
}

class EpgXmlParsingException extends EpgXmlException {
  EpgXmlParsingException(String message, [dynamic error]) : super(message, error);
}

class EpgXmlLoadingException extends EpgXmlException {
  EpgXmlLoadingException(String message, [dynamic error]) : super(message, error);
}

class EpgXmlValidationException extends EpgXmlException {
  EpgXmlValidationException(String message, [dynamic error]) : super(message, error);
}