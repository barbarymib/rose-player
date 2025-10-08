import 'package:flutter/material.dart';
import 'package:rose_player/core/download/download_controller.dart';
import 'package:rose_player/core/download/download_model.dart';

/// Download manager widget
class DownloadManagerWidget extends StatefulWidget {
  final DownloadController controller;
  final bool showCompleted;
  final bool showFailed;
  final VoidCallback? onDismiss;

  const DownloadManagerWidget({
    Key? key,
    required this.controller,
    this.showCompleted = true,
    this.showFailed = true,
    this.onDismiss,
  }) : super(key: key);

  @override
  State<DownloadManagerWidget> createState() => _DownloadManagerWidgetState();
}

class _DownloadManagerWidgetState extends State<DownloadManagerWidget> {
  List<DownloadModel> _downloads = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadDownloads();
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) {
      setState(() {
        _downloads = _filterDownloads();
      });
    }
  }

  void _loadDownloads() {
    setState(() {
      _downloads = _filterDownloads();
    });
  }

  List<DownloadModel> _filterDownloads() {
    final allDownloads = widget.controller.downloads;
    
    return allDownloads.where((download) {
      if (download.isCompleted && !widget.showCompleted) return false;
      if (download.status == DownloadStatus.failed && !widget.showFailed) return false;
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxHeight: 600),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildHeader(),
          const Divider(),
          if (_isLoading) ...[
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: CircularProgressIndicator(),
            ),
          ] else if (_downloads.isEmpty) ...[
            _buildEmptyState(),
          ] else ...[
            _buildDownloadList(),
          ],
          _buildStatsFooter(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          const Icon(Icons.download, size: 24),
          const SizedBox(width: 8),
          const Text(
            'Downloads',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const Spacer(),
          _buildStatsChip(),
          if (widget.onDismiss != null) ...[
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: widget.onDismiss,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatsChip() {
    final stats = widget.controller.stats;
    final activeCount = stats.activeDownloads;
    
    return Chip(
      label: Text('$activeCount active'),
      backgroundColor: activeCount > 0 
          ? Theme.of(context).primaryColor.withOpacity(0.1)
          : Colors.grey.withOpacity(0.1),
      labelStyle: TextStyle(
        color: activeCount > 0 
            ? Theme.of(context).primaryColor
            : Colors.grey,
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(32.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.download_outlined,
            size: 64,
            color: Theme.of(context).disabledColor,
          ),
          const SizedBox(height: 16),
          Text(
            'No downloads',
            style: TextStyle(
              fontSize: 16,
              color: Theme.of(context).disabledColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Your downloads will appear here',
            style: TextStyle(
              fontSize: 14,
              color: Theme.of(context).disabledColor.withOpacity(0.7),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildDownloadList() {
    return Flexible(
      child: ListView.builder(
        shrinkWrap: true,
        itemCount: _downloads.length,
        itemBuilder: (context, index) {
          final download = _downloads[index];
          return DownloadItemWidget(
            download: download,
            controller: widget.controller,
            onAction: () => _handleDownloadAction(download),
          );
        },
      ),
    );
  }

  Widget _buildStatsFooter() {
    final stats = widget.controller.stats;
    
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
        color: Theme.of(context).scaffoldBackgroundColor.withOpacity(0.5),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem('Total', '${stats.totalDownloads}'),
          _buildStatItem('Completed', '${stats.completedDownloads}'),
          _buildStatItem('Failed', '${stats.failedDownloads}'),
          _buildStatItem('Storage', _formatStorage(stats.downloadedSize)),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).disabledColor,
          ),
        ),
      ],
    );
  }

  String _formatStorage(int bytes) {
    if (bytes < 1024) return '${bytes}B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)}KB';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)}MB';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)}GB';
  }

  void _handleDownloadAction(DownloadModel download) {
    switch (download.status) {
      case DownloadStatus.downloading:
        widget.controller.pauseDownload(download.id);
        break;
      case DownloadStatus.paused:
        widget.controller.resumeDownload(download.id);
        break;
      case DownloadStatus.failed:
        widget.controller.retryDownload(download.id);
        break;
      case DownloadStatus.completed:
        // Open file or show details
        break;
      default:
        break;
    }
  }
}

/// Individual download item widget
class DownloadItemWidget extends StatelessWidget {
  final DownloadModel download;
  final DownloadController controller;
  final VoidCallback? onAction;

  const DownloadItemWidget({
    Key? key,
    required this.download,
    required this.controller,
    this.onAction,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      child: InkWell(
        onTap: onAction,
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 8),
              _buildProgressBar(),
              const SizedBox(height: 4),
              _buildFooter(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        _buildStatusIcon(),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                download.title ?? download.fileName,
                style: const TextStyle(fontWeight: FontWeight.bold),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (download.description != null) ...[
                const SizedBox(height: 2),
                Text(
                  download.description!,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
        _buildActionButton(),
      ],
    );
  }

  Widget _buildStatusIcon() {
    Color color;
    IconData icon;
    
    switch (download.status) {
      case DownloadStatus.downloading:
        color = Colors.blue;
        icon = Icons.download;
        break;
      case DownloadStatus.paused:
        color = Colors.orange;
        icon = Icons.pause;
        break;
      case DownloadStatus.completed:
        color = Colors.green;
        icon = Icons.check_circle;
        break;
      case DownloadStatus.failed:
        color = Colors.red;
        icon = Icons.error;
        break;
      case DownloadStatus.cancelled:
        color = Colors.grey;
        icon = Icons.cancel;
        break;
      default:
        color = Colors.grey;
        icon = Icons.schedule;
        break;
    }

    return Icon(icon, color: color, size: 20);
  }

  Widget _buildActionButton() {
    IconData icon;
    String tooltip;
    
    switch (download.status) {
      case DownloadStatus.downloading:
        icon = Icons.pause;
        tooltip = 'Pause';
        break;
      case DownloadStatus.paused:
        icon = Icons.play_arrow;
        tooltip = 'Resume';
        break;
      case DownloadStatus.failed:
        icon = Icons.refresh;
        tooltip = 'Retry';
        break;
      case DownloadStatus.completed:
        icon = Icons.open_in_new;
        tooltip = 'Open';
        break;
      default:
        icon = Icons.more_vert;
        tooltip = 'Options';
        break;
    }

    return IconButton(
      icon: Icon(icon),
      tooltip: tooltip,
      onPressed: onAction,
    );
  }

  Widget _buildProgressBar() {
    if (download.status == DownloadStatus.completed || 
        download.status == DownloadStatus.cancelled) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LinearProgressIndicator(
          value: download.progress,
          backgroundColor: Colors.grey[200],
          valueColor: AlwaysStoppedAnimation<Color>(
            _getProgressColor(),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${download.formattedProgress} - ${download.formattedDownloadedSize} / ${download.formattedTotalSize}',
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildFooter() {
    return Row(
      children: [
        _buildTypeChip(),
        const SizedBox(width: 8),
        if (download.estimatedTimeRemaining != null) ...[
          Icon(Icons.schedule, size: 12, color: Colors.grey[600]),
          const SizedBox(width: 4),
          Text(
            download.estimatedTimeRemaining!,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey[600],
            ),
          ),
        ],
        const Spacer(),
        _buildMenuButton(),
      ],
    );
  }

  Widget _buildTypeChip() {
    String label;
    Color color;
    
    switch (download.type) {
      case DownloadType.video:
        label = 'Video';
        color = Colors.blue;
        break;
      case DownloadType.audio:
        label = 'Audio';
        color = Colors.green;
        break;
      case DownloadType.subtitle:
        label = 'Subtitle';
        color = Colors.orange;
        break;
      case DownloadType.thumbnail:
        label = 'Thumbnail';
        color = Colors.purple;
        break;
      case DownloadType.metadata:
        label = 'Metadata';
        color = Colors.grey;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          color: color,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildMenuButton() {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert, size: 16),
      onSelected: (value) => _handleMenuAction(value),
      itemBuilder: (context) => [
        if (download.isCompleted) ...[
          const PopupMenuItem(
            value: 'open',
            child: Text('Open'),
          ),
          const PopupMenuItem(
            value: 'share',
            child: Text('Share'),
          ),
        ],
        if (download.canBeCancelled) ...[
          const PopupMenuItem(
            value: 'cancel',
            child: Text('Cancel'),
          ),
        ],
        const PopupMenuItem(
          value: 'delete',
          child: Text('Delete'),
        ),
        if (download.error != null) ...[
          const PopupMenuItem(
            value: 'details',
            child: Text('Details'),
          ),
        ],
      ],
    );
  }

  Color _getProgressColor() {
    switch (download.status) {
      case DownloadStatus.downloading:
        return Colors.blue;
      case DownloadStatus.paused:
        return Colors.orange;
      case DownloadStatus.failed:
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  void _handleMenuAction(String action) {
    switch (action) {
      case 'open':
        // Open file
        break;
      case 'share':
        // Share file
        break;
      case 'cancel':
        controller.cancelDownload(download.id);
        break;
      case 'delete':
        controller.deleteDownload(download.id);
        break;
      case 'details':
        _showErrorDetails();
        break;
    }
  }

  void _showErrorDetails() {
    // Show error details dialog
  }
}