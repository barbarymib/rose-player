import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Comprehensive logging system for the Rose Player app
class Logger {
  static final Logger _instance = Logger._internal();
  factory Logger() => _instance;
  Logger._internal();

  bool _isInitialized = false;
  bool _enableFileLogging = true;
  bool _enableConsoleLogging = true;
  bool _enableDebugLogging = true;
  LogLevel _minLogLevel = LogLevel.info;
  String _logFileName = 'rose_player.log';
  File? _logFile;
  IOSink? _logSink;
  final List<LogEntry> _recentLogs = [];
  final int _maxRecentLogs = 1000;
  final StreamController<LogEntry> _logStreamController = StreamController<LogEntry>.broadcast();

  Stream<LogEntry> get logStream => _logStreamController.stream;
  List<LogEntry> get recentLogs => List.unmodifiable(_recentLogs);

  /// Initialize the logging system
  Future<void> initialize({
    bool enableFileLogging = true,
    bool enableConsoleLogging = true,
    bool enableDebugLogging = true,
    LogLevel minLogLevel = LogLevel.info,
    String logFileName = 'rose_player.log',
  }) async {
    if (_isInitialized) return;

    _enableFileLogging = enableFileLogging;
    _enableConsoleLogging = enableConsoleLogging;
    _enableDebugLogging = enableDebugLogging;
    _minLogLevel = minLogLevel;
    _logFileName = logFileName;

    try {
      if (_enableFileLogging) {
        await _initializeLogFile();
      }
      
      _isInitialized = true;
      info('Logger initialized successfully');
    } catch (e) {
      print('Failed to initialize logger: $e');
    }
  }

  /// Initialize log file
  Future<void> _initializeLogFile() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final logDirectory = Directory('${directory.path}/logs');
      
      if (!await logDirectory.exists()) {
        await logDirectory.create(recursive: true);
      }

      _logFile = File('${logDirectory.path}/$_logFileName');
      _logSink = _logFile!.openWrite(mode: FileMode.append);
      
      // Clean up old log files
      await _cleanupOldLogs(logDirectory);
    } catch (e) {
      print('Failed to initialize log file: $e');
      _enableFileLogging = false;
    }
  }

  /// Clean up old log files (keep last 7 days)
  Future<void> _cleanupOldLogs(Directory logDirectory) async {
    try {
      final entities = await logDirectory.list().toList();
      final logFiles = entities.whereType<File>()
          .where((file) => file.path.endsWith('.log'))
          .toList();

      if (logFiles.length > 7) {
        logFiles.sort((a, b) => a.lastModifiedSync().compareTo(b.lastModifiedSync()));
        
        for (int i = 0; i < logFiles.length - 7; i++) {
          try {
            await logFiles[i].delete();
          } catch (e) {
            print('Failed to delete old log file: $e');
          }
        }
      }
    } catch (e) {
      print('Failed to cleanup old logs: $e');
    }
  }

  /// Log debug message
  void debug(String message, {Object? error, StackTrace? stackTrace, Map<String, dynamic>? context}) {
    _log(LogLevel.debug, message, error, stackTrace, context);
  }

  /// Log info message
  void info(String message, {Object? error, StackTrace? stackTrace, Map<String, dynamic>? context}) {
    _log(LogLevel.info, message, error, stackTrace, context);
  }

  /// Log warning message
  void warning(String message, {Object? error, StackTrace? stackTrace, Map<String, dynamic>? context}) {
    _log(LogLevel.warning, message, error, stackTrace, context);
  }

  /// Log error message
  void error(String message, {Object? error, StackTrace? stackTrace, Map<String, dynamic>? context}) {
    _log(LogLevel.error, message, error, stackTrace, context);
  }

  /// Log critical message
  void critical(String message, {Object? error, StackTrace? stackTrace, Map<String, dynamic>? context}) {
    _log(LogLevel.critical, message, error, stackTrace, context);
  }

  /// Internal logging method
  void _log(LogLevel level, String message, Object? error, StackTrace? stackTrace, Map<String, dynamic>? context) {
    if (!_isInitialized || level.index < _minLogLevel.index) return;

    final logEntry = LogEntry(
      level: level,
      message: message,
      timestamp: DateTime.now(),
      error: error,
      stackTrace: stackTrace,
      context: context,
    );

    // Add to recent logs
    _recentLogs.add(logEntry);
    if (_recentLogs.length > _maxRecentLogs) {
      _recentLogs.removeAt(0);
    }

    // Stream the log entry
    if (!_logStreamController.isClosed) {
      _logStreamController.add(logEntry);
    }

    // Console logging
    if (_enableConsoleLogging) {
      _logToConsole(logEntry);
    }

    // File logging
    if (_enableFileLogging && _logSink != null) {
      _logToFile(logEntry);
    }
  }

  /// Log to console
  void _logToConsole(LogEntry entry) {
    final color = _getLogColor(entry.level);
    final resetColor = '\x1B[0m';
    
    final logMessage = '${entry.timestamp.toIso8601String()} [${entry.level.name.toUpperCase()}] ${entry.message}';
    
    if (color != null) {
      print('$color$logMessage$resetColor');
    } else {
      print(logMessage);
    }

    if (entry.error != null) {
      print('Error: ${entry.error}');
    }
    if (entry.stackTrace != null) {
      print('StackTrace: ${entry.stackTrace}');
    }
  }

  /// Log to file
  void _logToFile(LogEntry entry) {
    try {
      final logLine = jsonEncode({
        'timestamp': entry.timestamp.toIso8601String(),
        'level': entry.level.name,
        'message': entry.message,
        'error': entry.error?.toString(),
        'stackTrace': entry.stackTrace?.toString(),
        'context': entry.context,
      });

      _logSink?.writeln(logLine);
      _logSink?.flush();
    } catch (e) {
      print('Failed to write to log file: $e');
    }
  }

  /// Get console color for log level
  String? _getLogColor(LogLevel level) {
    if (!kDebugMode) return null;
    
    switch (level) {
      case LogLevel.debug:
        return '\x1B[36m'; // Cyan
      case LogLevel.info:
        return '\x1B[32m'; // Green
      case LogLevel.warning:
        return '\x1B[33m'; // Yellow
      case LogLevel.error:
        return '\x1B[31m'; // Red
      case LogLevel.critical:
        return '\x1B[35m'; // Magenta
    }
  }

  /// Export logs to string
  Future<String> exportLogs() async {
    final buffer = StringBuffer();
    
    for (final entry in _recentLogs) {
      buffer.writeln('${entry.timestamp.toIso8601String()} [${entry.level.name.toUpperCase()}] ${entry.message}');
      if (entry.error != null) {
        buffer.writeln('Error: ${entry.error}');
      }
      if (entry.stackTrace != null) {
        buffer.writeln('StackTrace: ${entry.stackTrace}');
      }
      buffer.writeln();
    }
    
    return buffer.toString();
  }

  /// Clear recent logs
  void clearRecentLogs() {
    _recentLogs.clear();
  }

  /// Dispose the logger
  Future<void> dispose() async {
    await _logSink?.flush();
    await _logSink?.close();
    await _logStreamController.close();
    _recentLogs.clear();
  }
}

/// Log level enum
enum LogLevel {
  debug,
  info,
  warning,
  error,
  critical,
}

/// Log entry class
class LogEntry {
  final LogLevel level;
  final String message;
  final DateTime timestamp;
  final Object? error;
  final StackTrace? stackTrace;
  final Map<String, dynamic>? context;

  LogEntry({
    required this.level,
    required this.message,
    required this.timestamp,
    this.error,
    this.stackTrace,
    this.context,
  });

  @override
  String toString() {
    return '${timestamp.toIso8601String()} [${level.name.toUpperCase()}] $message';
  }
}

/// Performance logging mixin
mixin PerformanceLogging {
  final Logger _logger = Logger();

  void logPerformance(String operation, Duration duration, {Map<String, dynamic>? context}) {
    _logger.info(
      'Performance: $operation completed in ${duration.inMilliseconds}ms',
      context: context,
    );
  }

  void logMemoryUsage(String operation, double memoryUsageMB) {
    _logger.info(
      'Memory Usage: $operation using ${memoryUsageMB.toStringAsFixed(1)} MB',
      context: {'memoryUsageMB': memoryUsageMB, 'operation': operation},
    );
  }

  void logError(String operation, Object error, StackTrace stackTrace) {
    _logger.error(
      'Error in $operation',
      error: error,
      stackTrace: stackTrace,
      context: {'operation': operation},
    );
  }
}