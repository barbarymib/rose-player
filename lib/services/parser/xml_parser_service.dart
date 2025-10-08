import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:rose_player/core/logging/logger.dart';
import 'package:rose_player/core/epg/models/epg_channel.dart';
import 'package:rose_player/core/epg/models/epg_program.dart';
import 'xml_parser.dart';
import 'epg_xml_parser.dart';

/// Comprehensive XML parser service for handling various XML formats
/// including EPG data, M3U playlists, and other XML-based content
class XmlParserService {
  final XmlParser _xmlParser;
  final EpgXmlParser _epgXmlParser;
  final Logger _logger;
  final Dio _dio;

  XmlParserService({
    XmlParser? xmlParser,
    EpgXmlParser? epgXmlParser,
    Logger? logger,
    Dio? dio,
  }) : _xmlParser = xmlParser ?? XmlParser(),
       _epgXmlParser = epgXmlParser ?? EpgXmlParser(),
       _logger = logger ?? Logger(),
       _dio = dio ?? Dio();

  /// Parse EPG data from various sources
  Future<Map<String, List<EpgProgram>>> parseEpgData({
    String? xmlString,
    String? url,
    String? filePath,
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 30),
    bool validate = true,
  }) async {
    try {
      if (xmlString != null) {
        return await _parseEpgFromString(xmlString, validate: validate);
      } else if (url != null) {
        return await _parseEpgFromUrl(url, headers: headers, timeout: timeout, validate: validate);
      } else if (filePath != null) {
        return await _parseEpgFromFile(filePath, validate: validate);
      } else {
        throw XmlParserException('No EPG data source provided');
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to parse EPG data', error: e, stackTrace: stackTrace);
      throw XmlParserException('Failed to parse EPG data: $e');
    }
  }

  /// Parse EPG from XML string
  Future<Map<String, List<EpgProgram>>> _parseEpgFromString(
    String xmlString, {
    bool validate = true,
  }) async {
    if (validate) {
      final validationResult = await _epgXmlParser.validateEpgXml(xmlString);
      if (!validationResult.isValid) {
        _logger.log('EPG XML validation failed with ${validationResult.issues.length} issues');
        for (final issue in validationResult.issues) {
          _logger.log('EPG validation issue: $issue');
        }
      }
    }

    return await _epgXmlParser.parseEpgXml(xmlString);
  }

  /// Parse EPG from URL
  Future<Map<String, List<EpgProgram>>> _parseEpgFromUrl(
    String url, {
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 30),
    bool validate = true,
  }) async {
    _logger.log('Fetching EPG from URL: $url');
    
    final response = await _dio.get(
      url,
      options: Options(
        headers: headers,
        responseType: ResponseType.plain,
        sendTimeout: timeout,
        receiveTimeout: timeout,
      ),
    );

    if (response.statusCode != 200) {
      throw XmlLoadingException('Failed to load EPG: HTTP ${response.statusCode}');
    }

    return await _parseEpgFromString(response.data, validate: validate);
  }

  /// Parse EPG from file
  Future<Map<String, List<EpgProgram>>> _parseEpgFromFile(
    String filePath, {
    bool validate = true,
  }) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw XmlLoadingException('EPG file not found: $filePath');
    }

    final content = await file.readAsString();
    return await _parseEpgFromString(content, validate: validate);
  }

  /// Validate EPG XML structure
  Future<EpgValidationResult> validateEpgXml(String xmlString) async {
    return await _epgXmlParser.validateEpgXml(xmlString);
  }

  /// Extract EPG metadata
  Future<EpgMetadata> extractEpgMetadata(String xmlString) async {
    return await _epgXmlParser.extractMetadata(xmlString);
  }

  /// Parse generic XML document
  Future<XmlDocument> parseXmlDocument({
    String? xmlString,
    String? url,
    String? filePath,
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    try {
      if (xmlString != null) {
        return await _xmlParser.parseFromString(xmlString);
      } else if (url != null) {
        return await _xmlParser.parseFromUrl(url, headers: headers, timeout: timeout);
      } else if (filePath != null) {
        return await _xmlParser.parseFromFile(filePath);
      } else {
        throw XmlParserException('No XML data source provided');
      }
    } catch (e, stackTrace) {
      _logger.error('Failed to parse XML document', error: e, stackTrace: stackTrace);
      throw XmlParserException('Failed to parse XML document: $e');
    }
  }

  /// Convert XML to JSON
  Future<Map<String, dynamic>> xmlToJson({
    String? xmlString,
    String? url,
    String? filePath,
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    try {
      final document = await parseXmlDocument(
        xmlString: xmlString,
        url: url,
        filePath: filePath,
        headers: headers,
        timeout: timeout,
      );

      return _xmlParser.elementToJson(document.rootElement);
    } catch (e, stackTrace) {
      _logger.error('Failed to convert XML to JSON', error: e, stackTrace: stackTrace);
      throw XmlParserException('Failed to convert XML to JSON: $e');
    }
  }

  /// Validate XML structure
  Future<XmlValidationResult> validateXml(String xmlString) async {
    try {
      final document = await _xmlParser.parseFromString(xmlString);
      
      final isWellFormed = true;
      final hasRootElement = document.rootElement != null;
      final rootElementName = document.rootElement?.name.toString();
      final totalElements = document.findAllElements('*').length;
      
      final declaration = _xmlParser.getDeclarationInfo(document);
      final namespaces = _xmlParser.extractNamespaces(document.rootElement!);
      
      return XmlValidationResult(
        isValid: isWellFormed && hasRootElement,
        isWellFormed: isWellFormed,
        hasRootElement: hasRootElement,
        rootElementName: rootElementName,
        totalElements: totalElements,
        xmlVersion: declaration?['version'],
        encoding: declaration?['encoding'],
        namespaces: namespaces,
      );
      
    } catch (e) {
      return XmlValidationResult(
        isValid: false,
        isWellFormed: false,
        hasRootElement: false,
        totalElements: 0,
        errorMessage: e.toString(),
      );
    }
  }

  /// Format XML with proper indentation
  Future<String> formatXml(String xmlString) async {
    return _xmlParser.formatXml(xmlString);
  }

  /// Extract specific elements using XPath-like queries
  Future<List<XmlElement>> queryElements({
    required String path,
    String? xmlString,
    String? url,
    String? filePath,
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    try {
      final document = await parseXmlDocument(
        xmlString: xmlString,
        url: url,
        filePath: filePath,
        headers: headers,
        timeout: timeout,
      );

      return _xmlParser.queryElements(document.rootElement, path);
    } catch (e, stackTrace) {
      _logger.error('Failed to query XML elements', error: e, stackTrace: stackTrace);
      throw XmlParserException('Failed to query XML elements: $e');
    }
  }

  /// Batch process multiple XML files
  Future<Map<String, dynamic>> batchProcessEpgFiles(List<String> filePaths) async {
    final results = <String, List<EpgProgram>>{};
    final errors = <String, String>{};
    int totalChannels = 0;
    int totalPrograms = 0;

    for (final filePath in filePaths) {
      try {
        final epgData = await _parseEpgFromFile(filePath);
        
        for (final entry in epgData.entries) {
          final channelId = entry.key;
          final programs = entry.value;
          
          if (results.containsKey(channelId)) {
            // Merge programs for existing channels
            results[channelId]!.addAll(programs);
            // Remove duplicates and sort
            final uniquePrograms = <EpgProgram>{};
            uniquePrograms.addAll(results[channelId]!);
            results[channelId] = uniquePrograms.toList()
              ..sort((a, b) => a.startTime.compareTo(b.startTime));
          } else {
            results[channelId] = programs;
          }
          
          totalChannels++;
          totalPrograms += programs.length;
        }
        
        _logger.log('Successfully processed EPG file: $filePath');
      } catch (e) {
        errors[filePath] = e.toString();
        _logger.error('Failed to process EPG file: $filePath', error: e);
      }
    }

    return {
      'epgData': results,
      'errors': errors,
      'totalChannels': totalChannels,
      'totalPrograms': totalPrograms,
      'processedFiles': filePaths.length - errors.length,
      'failedFiles': errors.length,
    };
  }

  /// Get EPG statistics
  Future<Map<String, dynamic>> getEpgStatistics(String xmlString) async {
    try {
      final metadata = await extractEpgMetadata(xmlString);
      final validation = await validateEpgXml(xmlString);
      
      return {
        'channels': metadata.totalChannels,
        'programs': metadata.totalPrograms,
        'timeSpanHours': metadata.timeSpan?.inHours,
        'earliestProgram': metadata.earliestProgram?.toIso8601String(),
        'latestProgram': metadata.latestProgram?.toIso8601String(),
        'validationIssues': validation.issues.length,
        'isValid': validation.isValid,
        'xmlVersion': metadata.xmlVersion,
        'encoding': metadata.encoding,
      };
    } catch (e) {
      return {'error': e.toString()};
    }
  }
}

/// Validation result for generic XML
class XmlValidationResult {
  final bool isValid;
  final bool isWellFormed;
  final bool hasRootElement;
  final String? rootElementName;
  final int totalElements;
  final String? xmlVersion;
  final String? encoding;
  final Map<String, String> namespaces;
  final String? errorMessage;

  const XmlValidationResult({
    required this.isValid,
    required this.isWellFormed,
    required this.hasRootElement,
    this.rootElementName,
    required this.totalElements,
    this.xmlVersion,
    this.encoding,
    this.namespaces = const {},
    this.errorMessage,
  });
}

/// Custom exceptions for XML parser service
class XmlParserException implements Exception {
  final String message;
  final dynamic originalError;

  XmlParserException(this.message, [this.originalError]);

  @override
  String toString() => 'XML Parser Exception: $message${originalError != null ? ' ($originalError)' : ''}';
}

class XmlLoadingException extends XmlParserException {
  XmlLoadingException(String message, [dynamic error]) : super(message, error);
}

class XmlConversionException extends XmlParserException {
  XmlConversionException(String message, [dynamic error]) : super(message, error);
}