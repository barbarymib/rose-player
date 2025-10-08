import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'download_model.dart';

/// Download controller for managing downloads
class DownloadController extends ChangeNotifier {
  final DownloadConfig _config;
  final Map<String, DownloadModel> _downloads = {};
  final Map<String, StreamSubscription> _subscriptions = {};
  final StreamController<DownloadModel> _downloadStreamController = 
      StreamController<DownloadModel>.broadcast();
  
  Timer? _cleanupTimer;
  Timer? _statsTimer;
  DownloadStats _stats = const DownloadStats();

  DownloadController({
    DownloadConfig? config,
  }) : _config = config ?? const DownloadConfig() {
    _initialize();
  }

  /// Stream of download updates
  Stream<DownloadModel> get downloadStream => _downloadStreamController.stream;

  /// Current downloads
  List<DownloadModel> get downloads => _downloads.values.toList();

  /// Active downloads
  List<DownloadModel> get activeDownloads {
    return _downloads.values
        .where((download) => download.isInProgress)
        .toList();
  }

  /// Completed downloads
  List<DownloadModel> get completedDownloads {
    return _downloads.values
        .where((download) => download.isCompleted)
        .toList();
  }

  /// Download statistics
  DownloadStats get stats => _stats;

  /// Configuration
  DownloadConfig get config => _config;

  void _initialize() async {
    await _loadDownloads();
    _startCleanupTimer();
    _startStatsTimer();
    
    // Listen for connectivity changes
    Connectivity().onConnectivityChanged.listen(_onConnectivityChanged);
  }

  void _startCleanupTimer() {
    _cleanupTimer = Timer.periodic(_config.cleanupInterval, (_) {
      _cleanupOldDownloads();
    });
  }

  void _startStatsTimer() {
    _statsTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      _updateStats();
    });
  }

  Future<void> _loadDownloads() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final downloadsFile = File('${directory.path}/downloads.json');
      
      if (await downloadsFile.exists()) {
        final content = await downloadsFile.readAsString();
        final List<dynamic> downloadsJson = json.decode(content);
        
        for (final downloadJson in downloadsJson) {
          final download = DownloadModel.fromJson(downloadJson);
          _downloads[download.id] = download;
        }
        
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error loading downloads: $e');
    }
  }

  Future<void> _saveDownloads() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final downloadsFile = File('${directory.path}/downloads.json');
      
      final downloadsJson = _downloads.values.map((d) => d.toJson()).toList();
      await downloadsFile.writeAsString(json.encode(downloadsJson));
    } catch (e) {
      debugPrint('Error saving downloads: $e');
    }
  }

  void _updateStats() {
    final total = _downloads.length;
    final completed = completedDownloads.length;
    final failed = _downloads.values.where((d) => d.status == DownloadStatus.failed).length;
    final active = activeDownloads.length;
    final totalSize = _downloads.values.fold(0, (sum, d) => sum + d.totalSize);
    final downloadedSize = _downloads.values.fold(0, (sum, d) => sum + d.downloadedSize);
    
    _stats = DownloadStats(
      totalDownloads: total,
      completedDownloads: completed,
      failedDownloads: failed,
      activeDownloads: active,
      totalSize: totalSize,
      downloadedSize: downloadedSize,
    );
    
    notifyListeners();
  }

  /// Add a new download
  Future<String> addDownload({
    required String url,
    required String fileName,
    String? title,
    String? description,
    DownloadType type = DownloadType.video,
    Map<String, dynamic>? metadata,
  }) async {
    // Check connectivity
    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity == ConnectivityResult.none) {
      throw Exception('No internet connection');
    }

    // Check WiFi-only setting
    if (_config.wifiOnly && connectivity != ConnectivityResult.wifi) {
      throw Exception('Downloads are restricted to WiFi only');
    }

    // Check storage space
    if (!await _hasEnoughStorage()) {
      throw Exception('Insufficient storage space');
    }

    // Check max concurrent downloads
    if (activeDownloads.length >= _config.maxConcurrentDownloads) {
      throw Exception('Maximum concurrent downloads reached');
    }

    final id = _generateDownloadId();
    final download = DownloadModel(
      id: id,
      url: url,
      fileName: fileName,
      title: title,
      description: description,
      type: type,
      status: DownloadStatus.pending,
      createdAt: DateTime.now(),
      metadata: metadata,
      maxRetries: _config.maxRetries,
    );

    _downloads[id] = download;
    await _saveDownloads();
    notifyListeners();

    // Start download
    _startDownload(id);

    return id;
  }

  /// Start a download
  Future<void> _startDownload(String downloadId) async {
    final download = _downloads[downloadId];
    if (download == null) return;

    try {
      // Update status
      _downloads[downloadId] = download.copyWith(
        status: DownloadStatus.downloading,
        startedAt: DateTime.now(),
      );
      notifyListeners();
      _downloadStreamController.add(_downloads[downloadId]!);

      // Get download directory
      final directory = await getApplicationDocumentsDirectory();
      final downloadDir = Directory('${directory.path}/downloads');
      if (!await downloadDir.exists()) {
        await downloadDir.create(recursive: true);
      }

      final filePath = '${downloadDir.path}/${download.fileName}';
      
      // Download file
      await _downloadFile(download.url, filePath, downloadId);

      // Update completion status
      _downloads[downloadId] = _downloads[downloadId]!.copyWith(
        status: DownloadStatus.completed,
        completedAt: DateTime.now(),
        progress: 1.0,
        filePath: filePath,
      );
      
      notifyListeners();
      _downloadStreamController.add(_downloads[downloadId]!);
      await _saveDownloads();

    } catch (e) {
      _handleDownloadError(downloadId, e.toString());
    }
  }

  Future<void> _downloadFile(String url, String filePath, String downloadId) async {
    final request = http.Request('GET', Uri.parse(url));
    final response = await http.Client().send(request);

    if (response.statusCode != 200) {
      throw Exception('HTTP ${response.statusCode}: ${response.reasonPhrase}');
    }

    final totalSize = response.contentLength ?? 0;
    final file = File(filePath);
    final sink = file.openWrite();
    
    int downloadedSize = 0;
    final completer = Completer<void>();

    response.stream.listen(
      (chunk) {
        sink.add(chunk);
        downloadedSize += chunk.length;
        
        if (totalSize > 0) {
          final progress = downloadedSize / totalSize;
          _updateDownloadProgress(downloadId, progress, downloadedSize, totalSize);
        }
      },
      onDone: () async {
        await sink.close();
        completer.complete();
      },
      onError: (error) async {
        await sink.close();
        completer.completeError(error);
      },
      cancelOnError: true,
    );

    return completer.future;
  }

  void _updateDownloadProgress(String downloadId, double progress, int downloadedSize, int totalSize) {
    if (_downloads.containsKey(downloadId)) {
      _downloads[downloadId] = _downloads[downloadId]!.copyWith(
        progress: progress,
        downloadedSize: downloadedSize,
        totalSize: totalSize,
      );
      
      notifyListeners();
      _downloadStreamController.add(_downloads[downloadId]!);
    }
  }

  void _handleDownloadError(String downloadId, String error) {
    final download = _downloads[downloadId];
    if (download == null) return;

    final retryCount = download.retryCount + 1;
    
    if (retryCount < download.maxRetries && _config.autoRetry) {
      // Retry download
      _downloads[downloadId] = download.copyWith(
        status: DownloadStatus.pending,
        error: error,
        retryCount: retryCount,
      );
      
      // Schedule retry
      Timer(_config.retryDelay, () => _startDownload(downloadId));
    } else {
      // Mark as failed
      _downloads[downloadId] = download.copyWith(
        status: DownloadStatus.failed,
        error: error,
        retryCount: retryCount,
      );
    }
    
    notifyListeners();
    _downloadStreamController.add(_downloads[downloadId]!);
    _saveDownloads();
  }

  /// Pause a download
  Future<void> pauseDownload(String downloadId) async {
    final download = _downloads[downloadId];
    if (download?.canBePaused == true) {
      _downloads[downloadId] = download!.copyWith(
        status: DownloadStatus.paused,
      );
      
      notifyListeners();
      _downloadStreamController.add(_downloads[downloadId]!);
      await _saveDownloads();
    }
  }

  /// Resume a download
  Future<void> resumeDownload(String downloadId) async {
    final download = _downloads[downloadId];
    if (download?.canBeResumed == true) {
      _downloads[downloadId] = download!.copyWith(
        status: DownloadStatus.downloading,
      );
      
      notifyListeners();
      _downloadStreamController.add(_downloads[downloadId]!);
      await _saveDownloads();
      
      // Resume download from where it left off
      _startDownload(downloadId);
    }
  }

  /// Cancel a download
  Future<void> cancelDownload(String downloadId) async {
    final download = _downloads[downloadId];
    if (download?.canBeCancelled == true) {
      _downloads[downloadId] = download!.copyWith(
        status: DownloadStatus.cancelled,
      );
      
      notifyListeners();
      _downloadStreamController.add(_downloads[downloadId]!);
      await _saveDownloads();
    }
  }

  /// Retry a failed download
  Future<void> retryDownload(String downloadId) async {
    final download = _downloads[downloadId];
    if (download?.canRetry == true) {
      _downloads[downloadId] = download!.copyWith(
        status: DownloadStatus.pending,
        error: null,
      );
      
      notifyListeners();
      _downloadStreamController.add(_downloads[downloadId]!);
      await _saveDownloads();
      
      _startDownload(downloadId);
    }
  }

  /// Delete a download
  Future<void> deleteDownload(String downloadId) async {
    final download = _downloads[downloadId];
    if (download != null) {
      // Delete file if it exists
      if (download.filePath != null) {
        try {
          final file = File(download.filePath!);
          if (await file.exists()) {
            await file.delete();
          }
        } catch (e) {
          debugPrint('Error deleting file: $e');
        }
      }
      
      _downloads.remove(downloadId);
      notifyListeners();
      await _saveDownloads();
    }
  }

  /// Get a download by ID
  DownloadModel? getDownload(String downloadId) {
    return _downloads[downloadId];
  }

  /// Get downloads by status
  List<DownloadModel> getDownloadsByStatus(DownloadStatus status) {
    return _downloads.values.where((d) => d.status == status).toList();
  }

  /// Get downloads by type
  List<DownloadModel> getDownloadsByType(DownloadType type) {
    return _downloads.values.where((d) => d.type == type).toList();
  }

  /// Check if file exists
  Future<bool> fileExists(String filePath) async {
    final file = File(filePath);
    return await file.exists();
  }

  /// Get available storage space
  Future<int> getAvailableStorage() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final stat = await directory.stat();
      return stat.size;
    } catch (e) {
      return 0;
    }
  }

  /// Cleanup old downloads
  Future<void> _cleanupOldDownloads() async {
    final cutoffDate = DateTime.now().subtract(_config.cleanupInterval);
    
    final downloadsToDelete = _downloads.values
        .where((d) => d.status == DownloadStatus.completed && 
                     d.completedAt != null && 
                     d.completedAt!.isBefore(cutoffDate))
        .toList();
    
    for (final download in downloadsToDelete) {
      await deleteDownload(download.id);
    }
  }

  /// Check if there's enough storage
  Future<bool> _hasEnoughStorage() async {
    final availableStorage = await getAvailableStorage();
    return availableStorage > 100 * 1024 * 1024; // 100MB minimum
  }

  /// Handle connectivity changes
  void _onConnectivityChanged(ConnectivityResult result) {
    if (result == ConnectivityResult.none) {
      // Pause all downloads when offline
      for (final download in activeDownloads) {
        pauseDownload(download.id);
      }
    } else if (result == ConnectivityResult.wifi || !_config.wifiOnly) {
      // Resume downloads when back online
      for (final download in _downloads.values.where((d) => d.status == DownloadStatus.paused)) {
        resumeDownload(download.id);
      }
    }
  }

  /// Generate unique download ID
  String _generateDownloadId() {
    return 'download_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(10000)}';
  }

  /// Dispose controller
  @override
  void dispose() {
    _cleanupTimer?.cancel();
    _statsTimer?.cancel();
    _downloadStreamController.close();
    
    for (final subscription in _subscriptions.values) {
      subscription.cancel();
    }
    
    super.dispose();
  }
}