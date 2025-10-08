import 'dart:convert';

/// Download status enum
enum DownloadStatus {
  pending,
  downloading,
  paused,
  completed,
  failed,
  cancelled,
}

/// Download type enum
enum DownloadType {
  video,
  audio,
  subtitle,
  thumbnail,
  metadata,
}

/// Download model for managing downloads
class DownloadModel {
  final String id;
  final String url;
  final String fileName;
  final String? title;
  final String? description;
  final DownloadType type;
  final DownloadStatus status;
  final double progress;
  final int totalSize;
  final int downloadedSize;
  final String? filePath;
  final String? thumbnailPath;
  final DateTime createdAt;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final String? error;
  final Map<String, dynamic>? metadata;
  final int retryCount;
  final int maxRetries;

  DownloadModel({
    required this.id,
    required this.url,
    required this.fileName,
    this.title,
    this.description,
    required this.type,
    this.status = DownloadStatus.pending,
    this.progress = 0.0,
    this.totalSize = 0,
    this.downloadedSize = 0,
    this.filePath,
    this.thumbnailPath,
    required this.createdAt,
    this.startedAt,
    this.completedAt,
    this.error,
    this.metadata,
    this.retryCount = 0,
    this.maxRetries = 3,
  });

  /// Create a copy with updated fields
  DownloadModel copyWith({
    String? id,
    String? url,
    String? fileName,
    String? title,
    String? description,
    DownloadType? type,
    DownloadStatus? status,
    double? progress,
    int? totalSize,
    int? downloadedSize,
    String? filePath,
    String? thumbnailPath,
    DateTime? createdAt,
    DateTime? startedAt,
    DateTime? completedAt,
    String? error,
    Map<String, dynamic>? metadata,
    int? retryCount,
    int? maxRetries,
  }) {
    return DownloadModel(
      id: id ?? this.id,
      url: url ?? this.url,
      fileName: fileName ?? this.fileName,
      title: title ?? this.title,
      description: description ?? this.description,
      type: type ?? this.type,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      totalSize: totalSize ?? this.totalSize,
      downloadedSize: downloadedSize ?? this.downloadedSize,
      filePath: filePath ?? this.filePath,
      thumbnailPath: thumbnailPath ?? this.thumbnailPath,
      createdAt: createdAt ?? this.createdAt,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      error: error ?? this.error,
      metadata: metadata ?? this.metadata,
      retryCount: retryCount ?? this.retryCount,
      maxRetries: maxRetries ?? this.maxRetries,
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'url': url,
      'fileName': fileName,
      'title': title,
      'description': description,
      'type': type.name,
      'status': status.name,
      'progress': progress,
      'totalSize': totalSize,
      'downloadedSize': downloadedSize,
      'filePath': filePath,
      'thumbnailPath': thumbnailPath,
      'createdAt': createdAt.toIso8601String(),
      'startedAt': startedAt?.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
      'error': error,
      'metadata': metadata,
      'retryCount': retryCount,
      'maxRetries': maxRetries,
    };
  }

  /// Create from JSON
  factory DownloadModel.fromJson(Map<String, dynamic> json) {
    return DownloadModel(
      id: json['id'],
      url: json['url'],
      fileName: json['fileName'],
      title: json['title'],
      description: json['description'],
      type: DownloadType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => DownloadType.video,
      ),
      status: DownloadStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => DownloadStatus.pending,
      ),
      progress: json['progress']?.toDouble() ?? 0.0,
      totalSize: json['totalSize'] ?? 0,
      downloadedSize: json['downloadedSize'] ?? 0,
      filePath: json['filePath'],
      thumbnailPath: json['thumbnailPath'],
      createdAt: DateTime.parse(json['createdAt']),
      startedAt: json['startedAt'] != null 
          ? DateTime.parse(json['startedAt']) 
          : null,
      completedAt: json['completedAt'] != null 
          ? DateTime.parse(json['completedAt']) 
          : null,
      error: json['error'],
      metadata: json['metadata'],
      retryCount: json['retryCount'] ?? 0,
      maxRetries: json['maxRetries'] ?? 3,
    );
  }

  /// Get formatted file size
  String get formattedTotalSize {
    return _formatFileSize(totalSize);
  }

  /// Get formatted downloaded size
  String get formattedDownloadedSize {
    return _formatFileSize(downloadedSize);
  }

  /// Get formatted progress
  String get formattedProgress {
    return '${(progress * 100).toStringAsFixed(1)}%';
  }

  /// Get estimated time remaining
  String? get estimatedTimeRemaining {
    if (status != DownloadStatus.downloading || downloadedSize == 0) {
      return null;
    }

    final remainingBytes = totalSize - downloadedSize;
    final bytesPerSecond = downloadedSize / 
        (DateTime.now().difference(startedAt!).inSeconds + 1);
    final remainingSeconds = remainingBytes / bytesPerSecond;

    if (remainingSeconds < 60) {
      return '${remainingSeconds.toStringAsFixed(0)}s';
    } else if (remainingSeconds < 3600) {
      return '${(remainingSeconds / 60).toStringAsFixed(0)}m';
    } else {
      return '${(remainingSeconds / 3600).toStringAsFixed(1)}h';
    }
  }

  /// Check if download can be retried
  bool get canRetry {
    return retryCount < maxRetries && 
           (status == DownloadStatus.failed || status == DownloadStatus.cancelled);
  }

  /// Check if download is in progress
  bool get isInProgress {
    return status == DownloadStatus.downloading || status == DownloadStatus.pending;
  }

  /// Check if download is completed
  bool get isCompleted {
    return status == DownloadStatus.completed;
  }

  /// Check if download can be paused
  bool get canBePaused {
    return status == DownloadStatus.downloading;
  }

  /// Check if download can be resumed
  bool get canBeResumed {
    return status == DownloadStatus.paused;
  }

  /// Check if download can be cancelled
  bool get canBeCancelled {
    return status == DownloadStatus.downloading || status == DownloadStatus.pending;
  }

  /// Format file size
  String _formatFileSize(int bytes) {
    if (bytes == 0) return '0 B';
    
    const suffixes = ['B', 'KB', 'MB', 'GB', 'TB'];
    final i = (bytes / 1024).floor();
    
    if (i == 0) return '${bytes} B';
    
    return '${(bytes / 1024).toStringAsFixed(1)} ${suffixes[i]}';
  }

  @override
  String toString() {
    return 'DownloadModel(id: $id, fileName: $fileName, status: $status, progress: ${formattedProgress})';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    
    return other is DownloadModel &&
           other.id == id &&
           other.url == url &&
           other.fileName == fileName;
  }

  @override
  int get hashCode {
    return id.hashCode ^ url.hashCode ^ fileName.hashCode;
  }
}

/// Download configuration
class DownloadConfig {
  final int maxConcurrentDownloads;
  final int maxRetries;
  final Duration retryDelay;
  final int chunkSize;
  final String downloadDirectory;
  final bool autoRetry;
  final bool wifiOnly;
  final int maxStorageGB;
  final Duration cleanupInterval;

  const DownloadConfig({
    this.maxConcurrentDownloads = 3,
    this.maxRetries = 3,
    this.retryDelay = const Duration(seconds: 5),
    this.chunkSize = 1024 * 1024, // 1MB
    this.downloadDirectory = '/downloads',
    this.autoRetry = true,
    this.wifiOnly = false,
    this.maxStorageGB = 10,
    this.cleanupInterval = const Duration(days: 7),
  });

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'maxConcurrentDownloads': maxConcurrentDownloads,
      'maxRetries': maxRetries,
      'retryDelay': retryDelay.inMilliseconds,
      'chunkSize': chunkSize,
      'downloadDirectory': downloadDirectory,
      'autoRetry': autoRetry,
      'wifiOnly': wifiOnly,
      'maxStorageGB': maxStorageGB,
      'cleanupInterval': cleanupInterval.inMilliseconds,
    };
  }

  /// Create from JSON
  factory DownloadConfig.fromJson(Map<String, dynamic> json) {
    return DownloadConfig(
      maxConcurrentDownloads: json['maxConcurrentDownloads'] ?? 3,
      maxRetries: json['maxRetries'] ?? 3,
      retryDelay: Duration(milliseconds: json['retryDelay'] ?? 5000),
      chunkSize: json['chunkSize'] ?? 1024 * 1024,
      downloadDirectory: json['downloadDirectory'] ?? '/downloads',
      autoRetry: json['autoRetry'] ?? true,
      wifiOnly: json['wifiOnly'] ?? false,
      maxStorageGB: json['maxStorageGB'] ?? 10,
      cleanupInterval: Duration(milliseconds: json['cleanupInterval'] ?? 604800000),
    );
  }
}

/// Download statistics
class DownloadStats {
  final int totalDownloads;
  final int completedDownloads;
  final int failedDownloads;
  final int activeDownloads;
  final int totalSize;
  final int downloadedSize;
  final double averageSpeed;
  final Duration totalTime;

  const DownloadStats({
    this.totalDownloads = 0,
    this.completedDownloads = 0,
    this.failedDownloads = 0,
    this.activeDownloads = 0,
    this.totalSize = 0,
    this.downloadedSize = 0,
    this.averageSpeed = 0.0,
    this.totalTime = Duration.zero,
  });

  /// Get success rate
  double get successRate {
    if (totalDownloads == 0) return 0.0;
    return completedDownloads / totalDownloads;
  }

  /// Get failure rate
  double get failureRate {
    if (totalDownloads == 0) return 0.0;
    return failedDownloads / totalDownloads;
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'totalDownloads': totalDownloads,
      'completedDownloads': completedDownloads,
      'failedDownloads': failedDownloads,
      'activeDownloads': activeDownloads,
      'totalSize': totalSize,
      'downloadedSize': downloadedSize,
      'averageSpeed': averageSpeed,
      'totalTime': totalTime.inMilliseconds,
    };
  }

  /// Create from JSON
  factory DownloadStats.fromJson(Map<String, dynamic> json) {
    return DownloadStats(
      totalDownloads: json['totalDownloads'] ?? 0,
      completedDownloads: json['completedDownloads'] ?? 0,
      failedDownloads: json['failedDownloads'] ?? 0,
      activeDownloads: json['activeDownloads'] ?? 0,
      totalSize: json['totalSize'] ?? 0,
      downloadedSize: json['downloadedSize'] ?? 0,
      averageSpeed: json['averageSpeed']?.toDouble() ?? 0.0,
      totalTime: Duration(milliseconds: json['totalTime'] ?? 0),
    );
  }
}