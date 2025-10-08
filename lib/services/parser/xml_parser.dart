import 'dart:convert';
import 'dart:io';
import 'package:xml/xml.dart';
import 'package:dio/dio.dart';
import 'package:rose_player/core/logging/logger.dart';

/// Comprehensive XML parser utility for handling various XML formats
/// including EPG data, M3U playlists, and other XML-based content
class XmlParser {
  final Logger _logger;
  final Dio _dio;

  XmlParser({
    Logger? logger,
    Dio? dio,
  }) : _logger = logger ?? Logger(),
       _dio = dio ?? Dio();

  /// Parse XML from string content
  Future<XmlDocument> parseFromString(String xmlString) async {
    try {
      // Validate XML structure before parsing
      if (xmlString.trim().isEmpty) {
        throw XmlParsingException('XML content is empty');
      }

      // Remove BOM if present
      final cleanXml = xmlString.replaceAll('\uFEFF', '');
      
      // Parse the XML document
      final document = XmlDocument.parse(cleanXml);
      
      // Validate document structure
      _validateDocument(document);
      
      _logger.log('Successfully parsed XML document');
      return document;
    } catch (e) {
      _logger.error('Failed to parse XML from string', error: e);
      throw XmlParsingException('Failed to parse XML from string: $e');
    }
  }

  /// Parse XML from URL
  Future<XmlDocument> parseFromUrl(String url, {
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    try {
      _logger.log('Fetching XML from URL: $url');
      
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
        throw XmlLoadingException(
          'Failed to load XML from URL: HTTP ${response.statusCode}'
        );
      }

      return await parseFromString(response.data);
    } catch (e) {
      _logger.error('Failed to load XML from URL: $url', error: e);
      throw XmlLoadingException('Failed to load XML from URL: $e');
    }
  }

  /// Parse XML from file
  Future<XmlDocument> parseFromFile(String filePath) async {
    try {
      _logger.log('Loading XML from file: $filePath');
      
      final file = File(filePath);
      if (!await file.exists()) {
        throw XmlLoadingException('XML file not found: $filePath');
      }

      final content = await file.readAsString();
      return await parseFromString(content);
    } catch (e) {
      _logger.error('Failed to load XML from file: $filePath', error: e);
      throw XmlLoadingException('Failed to load XML from file: $e');
    }
  }

  /// Parse XML from bytes
  Future<XmlDocument> parseFromBytes(List<int> bytes) async {
    try {
      final content = utf8.decode(bytes);
      return await parseFromString(content);
    } catch (e) {
      _logger.error('Failed to parse XML from bytes', error: e);
      throw XmlParsingException('Failed to parse XML from bytes: $e');
    }
  }

  /// Extract text content from XML element
  String? extractText(XmlElement element, String tagName) {
    try {
      final elements = element.findElements(tagName);
      return elements.isNotEmpty ? elements.first.text : null;
    } catch (e) {
      _logger.error('Failed to extract text for tag: $tagName', error: e);
      return null;
    }
  }

  /// Extract attribute value from XML element
  String? extractAttribute(XmlElement element, String attributeName) {
    try {
      return element.getAttribute(attributeName);
    } catch (e) {
      _logger.error('Failed to extract attribute: $attributeName', error: e);
      return null;
    }
  }

  /// Extract multiple elements with the same tag name
  List<XmlElement> extractElements(XmlElement parent, String tagName) {
    try {
      return parent.findElements(tagName).toList();
    } catch (e) {
      _logger.error('Failed to extract elements for tag: $tagName', error: e);
      return [];
    }
  }

  /// Extract all elements recursively (including nested)
  List<XmlElement> extractAllElements(XmlElement parent, String tagName) {
    try {
      return parent.findAllElements(tagName).toList();
    } catch (e) {
      _logger.error('Failed to extract all elements for tag: $tagName', error: e);
      return [];
    }
  }

  /// Convert XML element to JSON-compatible Map
  Map<String, dynamic> elementToJson(XmlElement element) {
    final result = <String, dynamic>{};
    
    try {
      // Add attributes
      for (final attribute in element.attributes) {
        result['@${attribute.name}'] = attribute.value;
      }

      // Add text content if present
      if (element.text.trim().isNotEmpty) {
        result['#text'] = element.text.trim();
      }

      // Add child elements
      final childrenByName = <String, List<XmlElement>>{};
      for (final child in element.children.whereType<XmlElement>()) {
        final name = child.name.toString();
        childrenByName.putIfAbsent(name, () => []).add(child);
      }

      for (final entry in childrenByName.entries) {
        final name = entry.key;
        final elements = entry.value;
        
        if (elements.length == 1) {
          result[name] = elementToJson(elements.first);
        } else {
          result[name] = elements.map((e) => elementToJson(e)).toList();
        }
      }
    } catch (e) {
      _logger.error('Failed to convert element to JSON', error: e);
    }

    return result;
  }

  /// Validate XML document structure
  void _validateDocument(XmlDocument document) {
    try {
      if (document.rootElement == null) {
        throw XmlValidationException('XML document has no root element');
      }

      // Check for common XML issues
      final rootElement = document.rootElement;
      
      // Log document info
      _logger.log('XML Document validated successfully');
      _logger.log('Root element: ${rootElement.name}');
      _logger.log('Total elements: ${document.findAllElements('*').length}');
      
    } catch (e) {
      _logger.error('XML document validation failed', error: e);
      throw XmlValidationException('XML document validation failed: $e');
    }
  }

  /// Check if XML is well-formed
  bool isWellFormed(String xmlString) {
    try {
      XmlDocument.parse(xmlString);
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Get XML declaration info
  Map<String, String>? getDeclarationInfo(XmlDocument document) {
    try {
      final declaration = document.xmlDeclaration;
      if (declaration == null) return null;

      return {
        'version': declaration.version ?? '',
        'encoding': declaration.encoding ?? '',
        'standalone': declaration.standalone ?? '',
      };
    } catch (e) {
      _logger.error('Failed to get declaration info', error: e);
      return null;
    }
  }

  /// Format XML string with proper indentation
  String formatXml(String xmlString) {
    try {
      final document = XmlDocument.parse(xmlString);
      return document.toXmlString(pretty: true, indent: '  ');
    } catch (e) {
      _logger.error('Failed to format XML', error: e);
      return xmlString;
    }
  }

  /// Extract namespace information
  Map<String, String> extractNamespaces(XmlElement element) {
    final namespaces = <String, String>{};
    
    try {
      for (final attribute in element.attributes) {
        if (attribute.name.prefix == 'xmlns') {
          namespaces[attribute.name.local] = attribute.value;
        } else if (attribute.name.toString() == 'xmlns') {
          namespaces[''] = attribute.value;
        }
      }
    } catch (e) {
      _logger.error('Failed to extract namespaces', error: e);
    }

    return namespaces;
  }

  /// Perform XPath-like query (simplified)
  List<XmlElement> queryElements(XmlElement root, String path) {
    try {
      final parts = path.split('/');
      var currentElements = [root];
      
      for (final part in parts) {
        if (part.isEmpty) continue;
        
        final nextElements = <XmlElement>[];
        for (final element in currentElements) {
          nextElements.addAll(element.findElements(part));
        }
        currentElements = nextElements;
        
        if (currentElements.isEmpty) break;
      }
      
      return currentElements;
    } catch (e) {
      _logger.error('Failed to query elements with path: $path', error: e);
      return [];
    }
  }
}

/// Custom exceptions for XML parsing
class XmlException implements Exception {
  final String message;
  final dynamic originalError;

  XmlException(this.message, [this.originalError]);

  @override
  String toString() => 'XML Exception: $message${originalError != null ? ' ($originalError)' : ''}';
}

class XmlParsingException extends XmlException {
  XmlParsingException(String message, [dynamic error]) : super(message, error);
}

class XmlLoadingException extends XmlException {
  XmlLoadingException(String message, [dynamic error]) : super(message, error);
}

class XmlValidationException extends XmlException {
  XmlValidationException(String message, [dynamic error]) : super(message, error);
}