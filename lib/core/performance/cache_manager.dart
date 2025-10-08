import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class CacheManager {
  static final CacheManager _instance = CacheManager._internal();
  factory CacheManager() => _instance;
  CacheManager._internal();

  final Map<String, CacheEntry> _memoryCache = {};
  final Map<String, Completer<Uint8List?>> _pendingRequests = {};
  
  Directory? _cacheDirectory;
  Timer? _cleanupTimer;
  int _maxMemoryCacheSize = 50 * 1024 * 1024; // 50MB default
  int _maxDiskCacheSize = 200 * 1024 * 1024; // 200MB default
  Duration _defaultCacheDuration = const Duration(hours: 24);
  Duration _cleanupInterval = const Duration(minutes: 30);

// Add missing CacheEntry class
class CacheEntry {
  final Uint8List data;
  final DateTime timestamp;
  final Duration duration;
  final int size;

  CacheEntry(this.data, this.timestamp, this.duration) : size = data.length;

  bool get isExpired => DateTime.now().difference(timestamp) > duration;
}

  // Getters
  int get memoryCacheSize => _memoryCache.values.fold(0, (sum, entry) => sum + entry.size);
  int get maxMemoryCacheSize => _maxMemoryCacheSize;
  int get maxDiskCacheSize => _maxDiskCacheSize;

  Future<void> initialize() async {
    try {
      _cacheDirectory = await getTemporaryDirectory();
      await _createCacheDirectory();
      _startCleanupTimer();
      
      if (kDebugMode) {
        print('CacheManager initialized with directory: ${_cacheDirectory?.path}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error initializing CacheManager: $e');
      }
    }
  }

  Future<void> _createCacheDirectory() async {
    if (_cacheDirectory != null) {
      final cacheDir = Directory('${_cacheDirectory!.path}/image_cache');
      if (!await cacheDir.exists()) {
        await cacheDir.create(recursive: true);
      }
      _cacheDirectory = cacheDir;
    }
  }

  void configure({
    int? maxMemoryCacheSize,
    int? maxDiskCacheSize,
    Duration? cacheDuration,
    Duration? cleanupInterval,
  }) {
    if (maxMemoryCacheSize != null) {
      _maxMemoryCacheSize = maxMemoryCacheSize;
    }
    if (maxDiskCacheSize != null) {
      _maxDiskCacheSize = maxDiskCacheSize;
    }
    if (cacheDuration != null) {
      _defaultCacheDuration = cacheDuration;
    }
    if (cleanupInterval != null) {
      _cleanupInterval = cleanupInterval;
    }
  }

  Future<Uint8List?> getImage(String url, {
    int? maxWidth,
    int? maxHeight,
    bool resizeToFit = true,
    Duration? cacheDuration,
    bool enableMemoryCache = true,
    bool enableDiskCache = true,
  }) async {
    try {
      final cacheKey = _generateCacheKey(url, maxWidth, maxHeight);
      
      // Check memory cache first
      if (enableMemoryCache) {
        final memoryData = await _getFromMemoryCache(cacheKey);
        if (memoryData != null) {
          if (kDebugMode) {
            print('Image loaded from memory cache: $url');
          }
          return memoryData;
        }
      }

      // Check disk cache
      if (enableDiskCache) {
        final diskData = await _getFromDiskCache(cacheKey);
        if (diskData != null) {
          if (enableMemoryCache) {
            _addToMemoryCache(cacheKey, diskData);
          }
          if (kDebugMode) {
            print('Image loaded from disk cache: $url');
          }
          return diskData;
        }
      }

      // Check if request is already pending
      if (_pendingRequests.containsKey(cacheKey)) {
        return await _pendingRequests[cacheKey]!.future;
      }

      // Create new request
      final completer = Completer<Uint8List?>();
      _pendingRequests[cacheKey] = completer;

      // Download and process image
      final imageData = await _downloadAndProcessImage(
        url,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
        resizeToFit: resizeToFit,
      );

      if (imageData != null) {
        // Cache the processed image
        if (enableMemoryCache) {
          _addToMemoryCache(cacheKey, imageData);
        }
        if (enableDiskCache) {
          await _addToDiskCache(cacheKey, imageData, cacheDuration);
        }
      }

      completer.complete(imageData);
      _pendingRequests.remove(cacheKey);

      return imageData;
    } catch (e) {
      if (kDebugMode) {
        print('Error caching image $url: $e');
      }
      _pendingRequests.remove(cacheKey);
      return null;
    }
  }

  Future<void> preloadImages(List<String> urls, {
    int? maxWidth,
    int? maxHeight,
    bool resizeToFit = true,
  }) async {
    try {
      final futures = urls.map((url) => 
        getImage(url, maxWidth: maxWidth, maxHeight: maxHeight, resizeToFit: resizeToFit)
      );
      
      await Future.wait(futures);
      
      if (kDebugMode) {
        print('Preloaded ${urls.length} images');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error preloading images: $e');
      }
    }
  }

  Future<Uint8List?> _downloadAndProcessImage(
    String url, {
    int? maxWidth,
    int? maxHeight,
    bool resizeToFit = true,
  }) async {
    try {
      // Download image
      final response = await http.get(Uri.parse(url));
      
      if (response.statusCode != 200) {
        throw Exception('Failed to download image: ${response.statusCode}');
      }

      Uint8List imageData = response.bodyBytes;

      // Process image if needed
      if (maxWidth != null || maxHeight != null) {
        imageData = await _resizeImage(imageData, maxWidth, maxHeight, resizeToFit);
      }

      return imageData;
    } catch (e) {
      if (kDebugMode) {
        print('Error downloading/processing image $url: $e');
      }
      return null;
    }
  }

  Future<Uint8List> _resizeImage(
    Uint8List imageData,
    int? maxWidth,
    int? maxHeight,
    bool resizeToFit,
  ) async {
    try {
      // Decode image
      final codec = await ui.instantiateImageCodec(imageData);
      final frame = await codec.getNextFrame();
      final image = frame.image;

      // Calculate new dimensions
      int newWidth = image.width;
      int newHeight = image.height;

      if (maxWidth != null || maxHeight != null) {
        if (resizeToFit) {
          // Maintain aspect ratio
          double aspectRatio = image.width / image.height;
          if (maxWidth != null && maxHeight != null) {
            if (image.width > image.height) {
              newWidth = maxWidth;
              newHeight = (maxWidth / aspectRatio).round();
            } else {
              newHeight = maxHeight;
              newWidth = (maxHeight * aspectRatio).round();
            }
          } else if (maxWidth != null) {
            newWidth = maxWidth;
            newHeight = (maxWidth / aspectRatio).round();
          } else if (maxHeight != null) {
            newHeight = maxHeight;
            newWidth = (maxHeight * aspectRatio).round();
          }
        } else {
          // Exact dimensions
          newWidth = maxWidth ?? image.width;
          newHeight = maxHeight ?? image.height;
        }
      }

      // Resize image
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      final paint = ui.Paint()..filterQuality = ui.FilterQuality.high;

      canvas.drawImageRect(
        image,
        ui.Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        ui.Rect.fromLTWH(0, 0, newWidth.toDouble(), newHeight.toDouble()),
        paint,
      );

      final picture = recorder.endRecording();
      final resizedImage = await picture.toImage(newWidth, newHeight);
      final byteData = await resizedImage.toByteData(format: ui.ImageByteFormat.png);

      image.dispose();
      resizedImage.dispose();
      picture.dispose();

      return byteData!.buffer.asUint8List();
    } catch (e) {
      if (kDebugMode) {
        print('Error resizing image: $e');
      }
      return imageData; // Return original if resizing fails
    }
  }

  Future<Uint8List?> _getFromMemoryCache(String key) async {
    final entry = _memoryCache[key];
    if (entry != null && !entry.isExpired) {
      entry.lastAccessed = DateTime.now();
      return entry.data;
    } else if (entry != null && entry.isExpired) {
      _memoryCache.remove(key);
    }
    return null;
  }

  Future<Uint8List?> _getFromDiskCache(String key) async {
    try {
      if (_cacheDirectory == null) return null;
      
      final cacheFile = File('${_cacheDirectory!.path}/image_cache/$key');
      final metadataFile = File('${_cacheDirectory!.path}/image_cache/${key}.meta');
      
      if (await cacheFile.exists() && await metadataFile.exists()) {
        // Check if expired
        final metadataContent = await metadataFile.readAsString();
        final metadata = jsonDecode(metadataContent) as Map<String, dynamic>;
        final timestamp = DateTime.parse(metadata['timestamp'] as String);
        final duration = Duration(milliseconds: metadata['duration'] as int);
        
        if (DateTime.now().difference(timestamp) > duration) {
          // Expired, remove files
          await cacheFile.delete();
          await metadataFile.delete();
          return null;
        }
        
        return await cacheFile.readAsBytes();
      }
      
      return null;
    } catch (e) {
      if (kDebugMode) {
        print('Error reading from disk cache: $e');
      }
      return null;
    }
  }

  void _addToMemoryCache(String key, Uint8List data) {
    try {
      // Check memory limit
      if (memoryCacheSize + data.length > _maxMemoryCacheSize) {
        _evictOldestMemoryEntries(data.length);
      }

      _memoryCache[key] = CacheEntry(
        data: data,
        size: data.length,
        created: DateTime.now(),
        lastAccessed: DateTime.now(),
        expiresAt: DateTime.now().add(_defaultCacheDuration),
      );
    } catch (e) {
      if (kDebugMode) {
        print('Error adding to memory cache: $e');
      }
    }
  }

  Future<void> _addToDiskCache(String key, Uint8List data, Duration? cacheDuration) async {
    try {
      if (_cacheDirectory == null) return;

      final cacheDir = Directory('${_cacheDirectory!.path}/image_cache');
      if (!await cacheDir.exists()) {
        await cacheDir.create(recursive: true);
      }

      final file = File('${cacheDir.path}/$key');
      await file.writeAsBytes(data);

      // Save metadata
      final metadataFile = File('${cacheDir.path}/${key}.meta');
      final metadata = {
        'timestamp': DateTime.now().toIso8601String(),
        'duration': (cacheDuration ?? _defaultCacheDuration).inMilliseconds,
        'size': data.length,
      };
      await metadataFile.writeAsString(jsonEncode(metadata));

      // Check disk cache size and cleanup if needed
      await _checkDiskCacheSize();
    } catch (e) {
      if (kDebugMode) {
        print('Error adding to disk cache: $e');
      }
    }
  }

  void _evictOldestMemoryEntries(int requiredSpace) {
    try {
      final entries = _memoryCache.entries.toList()
        ..sort((a, b) => a.value.lastAccessed.compareTo(b.value.lastAccessed));

      int freedSpace = 0;
      final entriesToRemove = <String>[];

      for (final entry in entries) {
        freedSpace += entry.value.size;
        entriesToRemove.add(entry.key);
        
        if (freedSpace >= requiredSpace) {
          break;
        }
      }

      for (final key in entriesToRemove) {
        _memoryCache.remove(key);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error evicting memory entries: $e');
      }
    }
  }

  Future<void> _checkDiskCacheSize() async {
    try {
      if (_cacheDirectory == null) return;

      final cacheDir = Directory('${_cacheDirectory!.path}/image_cache');
      if (!await cacheDir.exists()) return;

      int totalSize = 0;
      final files = <File>[];

      await for (final entity in cacheDir.list(recursive: false)) {
        if (entity is File) {
          final stat = await entity.stat();
          totalSize += stat.size;
          files.add(entity);
        }
      }

      if (totalSize > _maxDiskCacheSize) {
        // Sort by last modified and remove oldest files
        files.sort((a, b) => a.statSync().modified.compareTo(b.statSync().modified));
        
        int removedSize = 0;
        for (final file in files) {
          final stat = file.statSync();
          await file.delete();
          removedSize += stat.size;
          
          if (totalSize - removedSize <= _maxDiskCacheSize * 0.8) {
            break;
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error checking disk cache size: $e');
      }
    }
  }

  void _startCleanupTimer() {
    _cleanupTimer?.cancel();
    _cleanupTimer = Timer.periodic(_cleanupInterval, (timer) {
      cleanupExpiredEntries();
    });
  }

  Future<void> cleanupExpiredEntries() async {
    try {
      // Clean memory cache
      final now = DateTime.now();
      final expiredKeys = _memoryCache.entries
          .where((entry) => entry.value.isExpired)
          .map((entry) => entry.key)
          .toList();
      
      for (final key in expiredKeys) {
        _memoryCache.remove(key);
      }

      // Clean disk cache
      if (_cacheDirectory != null) {
        final cacheDir = Directory('${_cacheDirectory!.path}/image_cache');
        if (await cacheDir.exists()) {
          await for (final entity in cacheDir.list(recursive: false)) {
            if (entity is File) {
              final stat = entity.statSync();
              if (now.difference(stat.modified) > _defaultCacheDuration) {
                await entity.delete();
              }
            }
          }
        }
      }

      if (kDebugMode) {
        print('Cleaned up expired cache entries');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error cleaning up expired entries: $e');
      }
    }
  }

  Future<void> clearCache() async {
    try {
      // Clear memory cache
      _memoryCache.clear();
      
      // Clear disk cache
      if (_cacheDirectory != null) {
        final cacheDir = Directory('${_cacheDirectory!.path}/image_cache');
        if (await cacheDir.exists()) {
          await cacheDir.delete(recursive: true);
        }
      }

      if (kDebugMode) {
        print('Cache cleared successfully');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error clearing cache: $e');
      }
    }
  }

  String _generateCacheKey(String url, int? maxWidth, int? maxHeight) {
    final key = '${url.hashCode}_${maxWidth}_${maxHeight}';
    // Create a safe filename by hashing the key
    final bytes = utf8.encode(key);
    final digest = md5.convert(bytes);
    return digest.toString();
  }

  Map<String, dynamic> getCacheStats() {
    return {
      'memoryCacheSize': memoryCacheSize,
      'memoryCacheEntries': _memoryCache.length,
      'pendingRequests': _pendingRequests.length,
      'maxMemoryCacheSize': _maxMemoryCacheSize,
      'maxDiskCacheSize': _maxDiskCacheSize,
    };
  }

  void dispose() {
    _cleanupTimer?.cancel();
    _pendingRequests.clear();
    _memoryCache.clear();
  }
}

class CacheEntry {
  final Uint8List data;
  final int size;
  final DateTime created;
  DateTime lastAccessed;
  final DateTime expiresAt;

  CacheEntry({
    required this.data,
    required this.size,
    required this.created,
    required this.lastAccessed,
    required this.expiresAt,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);
}