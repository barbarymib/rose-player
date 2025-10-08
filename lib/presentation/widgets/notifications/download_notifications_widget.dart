import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rose_player/core/notifications/notification_service.dart';
import 'package:rose_player/core/background/background_processing_service.dart';
import 'package:rose_player/core/download/download_manager.dart';
import 'package:rose_player/core/localization/app_localizations.dart';
import 'package:rose_player/core/analytics/analytics_manager.dart';
import 'package:rose_player/presentation/widgets/common/loading_widget.dart';
import 'package:rose_player/presentation/widgets/common/error_widget.dart';

/// Model for download progress information
class DownloadProgress {
  final String downloadId;
  final String contentId;
  final String contentTitle;
  final String contentType;
  final double progress;
  final int bytesDownloaded;
  final int totalBytes;
  final DownloadStatus status;
  final DateTime startTime;
  final String? error;
  final double speed; // bytes per second
  final Duration? estimatedTimeRemaining;

  DownloadProgress({
    required this.downloadId,
    required this.contentId,
    required this.contentTitle,
    required this.contentType,
    this.progress = 0.0,
    this.bytesDownloaded = 0,
    this.totalBytes = 0,
    this.status = DownloadStatus.pending,
    DateTime? startTime,
    this.error,
    this.speed = 0.0,
    this.estimatedTimeRemaining,
  }) : startTime = startTime ?? DateTime.now();

  String get formattedSpeed {
    if (speed < 1024) return '${speed.toStringAsFixed(1)} B/s';
    if (speed < 1024 * 1024) return '${(speed / 1024).toStringAsFixed(1)} KB/s';
    return '${(speed / (1024 * 1024)).toStringAsFixed(1)} MB/s';
  }

  String get formattedBytesDownloaded {
    if (totalBytes == 0) return '0 B';
    return '${_formatBytes(bytesDownloaded)} / ${_formatBytes(totalBytes)}';
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '${bytes} B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
}

/// Status of downloads
enum DownloadStatus {
  pending,
  downloading,
  paused,
  completed,
  failed,
  cancelled,
}

/// Widget for displaying and managing active downloads
class DownloadNotificationsWidget extends StatefulWidget {
  final bool showOnlyActive;
  final bool showControls;
  final VoidCallback? onDownloadSelected;
  final EdgeInsetsGeometry padding;

  const DownloadNotificationsWidget({
    super.key,
    this.showOnlyActive = false,
    this.showControls = true,
    this.onDownloadSelected,
    this.padding = const EdgeInsets.all(16.0),
  });

  @override
  State<DownloadNotificationsWidget> createState() => _DownloadNotificationsWidgetState();
}

class _DownloadNotificationsWidgetState extends State<DownloadNotificationsWidget> {
  final DownloadManager _downloadManager = DownloadManager();
  final NotificationService _notificationService = NotificationService();
  final BackgroundProcessingService _backgroundService = BackgroundProcessingService();
  final AnalyticsManager _analyticsManager = AnalyticsManager();
  
  List<DownloadProgress> _downloads = [];
  bool _isLoading = true;
  String? _error;
  StreamSubscription? _downloadSubscription;
  StreamSubscription? _notificationSubscription;

  @override
  void initState() {
    super.initState();
    _initializeDownloads();
  }

  @override
  void dispose() {
    _downloadSubscription?.cancel();
    _notificationSubscription?.cancel();
    super.dispose();
  }

  /// Initialize downloads monitoring
  Future<void> _initializeDownloads() async {
    try {
      // Subscribe to download progress updates
      _downloadSubscription = _downloadManager.downloadProgressStream.listen(_onDownloadProgress);
      
      // Subscribe to download notifications
      _notificationSubscription = _notificationService.notificationStream
          .where((notification) => notification.type == NotificationType.downloadProgress ||
                                notification.type == NotificationType.downloadComplete ||
                                notification.type == NotificationType.downloadFailed)
          .listen(_onDownloadNotification);

      // Load current downloads
      await _loadDownloads();
      
      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to initialize downloads: $e';
        _isLoading = false;
      });
    }
  }

  /// Load current downloads
  Future<void> _loadDownloads() async {
    try {
      final downloads = await _downloadManager.getActiveDownloads();
      setState(() {
        _downloads = downloads.map((download) => DownloadProgress(
          downloadId: download.id,
          contentId: download.contentId,
          contentTitle: download.contentTitle,
          contentType: download.contentType,
          progress: download.progress,
          bytesDownloaded: download.bytesDownloaded,
          totalBytes: download.totalBytes,
          status: _mapDownloadStatus(download.status),
          startTime: download.startTime,
          error: download.error,
          speed: download.speed,
          estimatedTimeRemaining: download.estimatedTimeRemaining,
        )).toList();
      });
    } catch (e) {
      _logger.error('Failed to load downloads', error: e);
    }
  }

  /// Map download status from DownloadManager to local enum
  DownloadStatus _mapDownloadStatus(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return DownloadStatus.pending;
      case 'downloading':
        return DownloadStatus.downloading;
      case 'paused':
        return DownloadStatus.paused;
      case 'completed':
        return DownloadStatus.completed;
      case 'failed':
        return DownloadStatus.failed;
      case 'cancelled':
        return DownloadStatus.cancelled;
      default:
        return DownloadStatus.pending;
    }
  }

  /// Handle download progress updates
  void _onDownloadProgress(Map<String, dynamic> progressData) {
    final downloadId = progressData['downloadId'] as String?;
    if (downloadId == null) return;

    setState(() {
      final existingIndex = _downloads.indexWhere((d) => d.downloadId == downloadId);
      final newProgress = DownloadProgress(
        downloadId: downloadId,
        contentId: progressData['contentId'] ?? '',
        contentTitle: progressData['contentTitle'] ?? 'Unknown',
        contentType: progressData['contentType'] ?? 'unknown',
        progress: (progressData['progress'] as num?)?.toDouble() ?? 0.0,
        bytesDownloaded: (progressData['bytesDownloaded'] as num?)?.toInt() ?? 0,
        totalBytes: (progressData['totalBytes'] as num?)?.toInt() ?? 0,
        status: _mapDownloadStatus(progressData['status'] ?? 'pending'),
        speed: (progressData['speed'] as num?)?.toDouble() ?? 0.0,
        estimatedTimeRemaining: progressData['estimatedTimeRemaining'] != null
            ? Duration(seconds: progressData['estimatedTimeRemaining'] as int)
            : null,
      );

      if (existingIndex >= 0) {
        _downloads[existingIndex] = newProgress;
      } else {
        _downloads.add(newProgress);
      }
    });
  }

  /// Handle download notifications
  void _onDownloadNotification(NotificationData notification) {
    // Reload downloads when we receive download notifications
    _loadDownloads();
  }

  /// Pause download
  Future<void> _pauseDownload(String downloadId) async {
    try {
      await _downloadManager.pauseDownload(downloadId);
      
      _analyticsManager.trackEvent(
        AnalyticsEventType.userAction,
        properties: {
          'action': 'download_paused',
          'download_id': downloadId,
        },
      );
    } catch (e) {
      _showError('Failed to pause download: $e');
    }
  }

  /// Resume download
  Future<void> _resumeDownload(String downloadId) async {
    try {
      await _downloadManager.resumeDownload(downloadId);
      
      _analyticsManager.trackEvent(
        AnalyticsEventType.userAction,
        properties: {
          'action': 'download_resumed',
          'download_id': downloadId,
        },
      );
    } catch (e) {
      _showError('Failed to resume download: $e');
    }
  }

  /// Cancel download
  Future<void> _cancelDownload(String downloadId) async {
    try {
      await _downloadManager.cancelDownload(downloadId);
      
      setState(() {
        _downloads.removeWhere((d) => d.downloadId == downloadId);
      });
      
      _analyticsManager.trackEvent(
        AnalyticsEventType.userAction,
        properties: {
          'action': 'download_cancelled',
          'download_id': downloadId,
        },
      );
    } catch (e) {
      _showError('Failed to cancel download: $e');
    }
  }

  /// Retry failed download
  Future<void> _retryDownload(String downloadId) async {
    try {
      await _downloadManager.retryDownload(downloadId);
      
      _analyticsManager.trackEvent(
        AnalyticsEventType.userAction,
        properties: {
          'action': 'download_retried',
          'download_id': downloadId,
        },
      );
    } catch (e) {
      _showError('Failed to retry download: $e');
    }
  }

  /// Show error message
  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Theme.of(context).colorScheme.error,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const LoadingWidget(message: 'Loading downloads...');
    }

    if (_error != null) {
      return ErrorWidget(
        message: _error!,
        onRetry: _initializeDownloads,
      );
    }

    final filteredDownloads = widget.showOnlyActive
        ? _downloads.where((d) => d.status == DownloadStatus.downloading || d.status == DownloadStatus.pending).toList()
        : _downloads;

    if (filteredDownloads.isEmpty) {
      return _buildEmptyState();
    }

    return Padding(
      padding: widget.padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!widget.showOnlyActive) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Downloads',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => setState(() {
                    _downloads.clear();
                  }),
                  icon: const Icon(Icons.clear_all, size: 18),
                  label: const Text('Clear Completed'),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
          ...filteredDownloads.map((download) => _buildDownloadItem(download)),
        ],
      ),
    );
  }

  /// Build empty state
  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.download_done,
              size: 64,
              color: Theme.of(context).colorScheme.primary.withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'No active downloads',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your downloads will appear here',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build individual download item
  Widget _buildDownloadItem(DownloadProgress download) {
    final localizations = AppLocalizations.of(context);
    final theme = Theme.of(context);
    
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () {
          if (widget.onDownloadSelected != null) {
            widget.onDownloadSelected!();
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _getStatusIcon(download.status, theme),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          download.contentTitle,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.medium,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${download.contentType} • ${_getStatusText(download.status, localizations)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (widget.showControls) ...[
                    const SizedBox(width: 8),
                    _buildActionButton(download),
                  ],
                ],
              ),
              if (download.status == DownloadStatus.downloading && download.totalBytes > 0) ...[
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: download.progress / 100,
                    minHeight: 4,
                    backgroundColor: theme.colorScheme.surfaceVariant,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      _getProgressColor(download.status, theme),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${download.progress.toStringAsFixed(1)}%',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.medium,
                      ),
                    ),
                    Text(
                      download.formattedBytesDownloaded,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                    if (download.speed > 0) ...[
                      Text(
                        download.formattedSpeed,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.6),
                        ),
                      ),
                    ],
                  ],
                ),
              ] else if (download.status == DownloadStatus.failed && download.error != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Error: ${download.error}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Get status icon
  Widget _getStatusIcon(DownloadStatus status, ThemeData theme) {
    switch (status) {
      case DownloadStatus.pending:
        return Icon(
          Icons.schedule,
          color: theme.colorScheme.primary.withOpacity(0.6),
          size: 24,
        );
      case DownloadStatus.downloading:
        return Icon(
          Icons.download,
          color: theme.colorScheme.primary,
          size: 24,
        );
      case DownloadStatus.paused:
        return Icon(
          Icons.pause,
          color: theme.colorScheme.tertiary,
          size: 24,
        );
      case DownloadStatus.completed:
        return Icon(
          Icons.check_circle,
          color: theme.colorScheme.tertiary,
          size: 24,
        );
      case DownloadStatus.failed:
        return Icon(
          Icons.error,
          color: theme.colorScheme.error,
          size: 24,
        );
      case DownloadStatus.cancelled:
        return Icon(
          Icons.cancel,
          color: theme.colorScheme.outline,
          size: 24,
        );
    }
  }

  /// Get status text
  String _getStatusText(DownloadStatus status, AppLocalizations localizations) {
    switch (status) {
      case DownloadStatus.pending:
        return 'Pending';
      case DownloadStatus.downloading:
        return 'Downloading';
      case DownloadStatus.paused:
        return 'Paused';
      case DownloadStatus.completed:
        return 'Completed';
      case DownloadStatus.failed:
        return 'Failed';
      case DownloadStatus.cancelled:
        return 'Cancelled';
    }
  }

  /// Get progress color
  Color _getProgressColor(DownloadStatus status, ThemeData theme) {
    switch (status) {
      case DownloadStatus.downloading:
        return theme.colorScheme.primary;
      case DownloadStatus.paused:
        return theme.colorScheme.tertiary;
      case DownloadStatus.failed:
        return theme.colorScheme.error;
      default:
        return theme.colorScheme.primary;
    }
  }

  /// Build action button
  Widget _buildActionButton(DownloadProgress download) {
    switch (download.status) {
      case DownloadStatus.downloading:
        return IconButton(
          icon: const Icon(Icons.pause, size: 20),
          onPressed: () => _pauseDownload(download.downloadId),
          tooltip: 'Pause',
        );
      case DownloadStatus.paused:
        return IconButton(
          icon: const Icon(Icons.play_arrow, size: 20),
          onPressed: () => _resumeDownload(download.downloadId),
          tooltip: 'Resume',
        );
      case DownloadStatus.failed:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.refresh, size: 20),
              onPressed: () => _retryDownload(download.downloadId),
              tooltip: 'Retry',
            ),
            IconButton(
              icon: const Icon(Icons.close, size: 20),
              onPressed: () => _cancelDownload(download.downloadId),
              tooltip: 'Cancel',
            ),
          ],
        );
      case DownloadStatus.pending:
      case DownloadStatus.cancelled:
        return IconButton(
          icon: const Icon(Icons.close, size: 20),
          onPressed: () => _cancelDownload(download.downloadId),
          tooltip: 'Cancel',
        );
      case DownloadStatus.completed:
        return IconButton(
          icon: const Icon(Icons.check, size: 20),
          onPressed: () => _cancelDownload(download.downloadId),
          tooltip: 'Clear',
        );
    }
  }
}