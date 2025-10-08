import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rose_player/core/social/social_sharing_service.dart';
import 'package:rose_player/core/analytics/analytics_manager.dart';
import 'package:rose_player/data/models/movie_model.dart';
import 'package:rose_player/data/models/series_model.dart';
import 'package:rose_player/domain/entities/media_entities.dart';

/// Widget for sharing content through various social media platforms
class SocialSharingWidget extends StatefulWidget {
  final SocialSharingService sharingService;
  final dynamic content; // Movie, Series, or Episode
  final String contentType; // 'movie', 'series', 'episode'
  final String? customMessage;
  final bool showQRCode;
  final bool showCopyLink;
  final bool showWatchParty;
  final VoidCallback? onShareComplete;
  final VoidCallback? onWatchPartyRequested;
  final EdgeInsetsGeometry? padding;
  final bool isCompact;

  const SocialSharingWidget({
    Key? key,
    required this.sharingService,
    required this.content,
    required this.contentType,
    this.customMessage,
    this.showQRCode = true,
    this.showCopyLink = true,
    this.showWatchParty = true,
    this.onShareComplete,
    this.onWatchPartyRequested,
    this.padding,
    this.isCompact = false,
  }) : super(key: key);

  @override
  State<SocialSharingWidget> createState() => _SocialSharingWidgetState();
}

class _SocialSharingWidgetState extends State<SocialSharingWidget> {
  bool _isSharing = false;
  String? _errorMessage;
  bool _showCustomMessage = false;
  final TextEditingController _messageController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _messageController.text = widget.customMessage ?? _getDefaultMessage();
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  String _getDefaultMessage() {
    switch (widget.contentType) {
      case 'movie':
        final movie = widget.content as Movie;
        return '🎬 Check out "${movie.title}" on Rose Player!';
      case 'series':
        final series = widget.content as Series;
        return '📺 Check out "${series.title}" on Rose Player!';
      case 'episode':
        final series = widget.content['series'] as Series;
        final episode = widget.content['episode'] as Episode;
        return '📺 Check out "${series.title}" - Episode ${episode.episodeNumber} on Rose Player!';
      default:
        return 'Check this out on Rose Player!';
    }
  }

  Future<void> _shareToPlatform(String platform) async {
    if (_isSharing) return;

    setState(() {
      _isSharing = true;
      _errorMessage = null;
    });

    try {
      final customMessage = _messageController.text.isNotEmpty 
          ? _messageController.text 
          : null;

      switch (widget.contentType) {
        case 'movie':
          final movie = widget.content as Movie;
          await widget.sharingService.shareMovie(
            movie: movie,
            customMessage: customMessage,
            context: context,
          );
          break;
        case 'series':
          final series = widget.content as Series;
          await widget.sharingService.shareSeries(
            series: series,
            customMessage: customMessage,
            context: context,
          );
          break;
        case 'episode':
          final series = widget.content['series'] as Series;
          final episode = widget.content['episode'] as Episode;
          await widget.sharingService.shareEpisode(
            series: series,
            episode: episode,
            customMessage: customMessage,
            context: context,
          );
          break;
      }

      widget.onShareComplete?.call();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Shared to $platform successfully!'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to share: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSharing = false;
        });
      }
    }
  }

  Future<void> _copyLink() async {
    try {
      String contentId;
      String contentTitle;
      String contentType = widget.contentType;

      switch (widget.contentType) {
        case 'movie':
          final movie = widget.content as Movie;
          contentId = movie.id;
          contentTitle = movie.title;
          break;
        case 'series':
          final series = widget.content as Series;
          contentId = series.id;
          contentTitle = series.title;
          break;
        case 'episode':
          final episode = widget.content['episode'] as Episode;
          final series = widget.content['series'] as Series;
          contentId = episode.id;
          contentTitle = '${series.title} - Episode ${episode.episodeNumber}';
          break;
        default:
          throw Exception('Invalid content type');
      }

      await widget.sharingService.copyContentLink(
        contentId: contentId,
        contentTitle: contentTitle,
        contentType: contentType,
        context: context,
      );
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to copy link: $e';
      });
    }
  }

  void _showQRCodeDialog() {
    String contentId;
    String contentTitle;
    String contentType = widget.contentType;

    switch (widget.contentType) {
      case 'movie':
        final movie = widget.content as Movie;
        contentId = movie.id;
        contentTitle = movie.title;
        break;
      case 'series':
        final series = widget.content as Series;
        contentId = series.id;
        contentTitle = series.title;
        break;
      case 'episode':
        final episode = widget.content['episode'] as Episode;
        final series = widget.content['series'] as Series;
        contentId = episode.id;
        contentTitle = '${series.title} - Episode ${episode.episodeNumber}';
        break;
      default:
        return;
    }

    showDialog(
      context: context,
      builder: (context) => QRCodeDialog(
        contentId: contentId,
        contentTitle: contentTitle,
        contentType: contentType,
        sharingService: widget.sharingService,
      ),
    );
  }

  void _createWatchParty() {
    widget.onWatchPartyRequested?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (widget.isCompact) {
      return _buildCompactView(theme);
    }

    return Card(
      elevation: 4,
      margin: widget.padding ?? const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(
                  Icons.share,
                  color: theme.primaryColor,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Text(
                  'Share This Content',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 16),
            
            if (_showCustomMessage) ...[
              TextField(
                controller: _messageController,
                decoration: const InputDecoration(
                  labelText: 'Custom Message',
                  hintText: 'Add a personal message...',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
                maxLength: 280,
              ),
              const SizedBox(height: 16),
            ],
            
            if (_errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.error.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline,
                      color: theme.colorScheme.error,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            
            // Main sharing options
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    icon: _isSharing 
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.share),
                    label: const Text('Share'),
                    onPressed: _isSharing ? null : () => _shareToPlatform('native'),
                  ),
                ),
                if (widget.showCopyLink) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.link),
                      label: const Text('Copy Link'),
                      onPressed: _copyLink,
                    ),
                  ),
                ],
              ],
            ),
            
            const SizedBox(height: 12),
            
            // Additional options
            Row(
              children: [
                if (widget.showQRCode)
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.qr_code),
                      label: const Text('QR Code'),
                      onPressed: _showQRCodeDialog,
                    ),
                  ),
                if (widget.showQRCode && widget.showWatchParty) const SizedBox(width: 8),
                if (widget.showWatchParty)
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.group),
                      label: const Text('Watch Party'),
                      onPressed: _createWatchParty,
                    ),
                  ),
              ],
            ),
            
            const SizedBox(height: 12),
            
            // Custom message toggle
            TextButton.icon(
              icon: Icon(_showCustomMessage ? Icons.expand_less : Icons.expand_more),
              label: Text(_showCustomMessage ? 'Hide Message' : 'Add Message'),
              onPressed: () {
                setState(() {
                  _showCustomMessage = !_showCustomMessage;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactView(ThemeData theme) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: _isSharing 
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.share),
          onPressed: _isSharing ? null : () => _shareToPlatform('native'),
          tooltip: 'Share',
        ),
        if (widget.showCopyLink)
          IconButton(
            icon: const Icon(Icons.link),
            onPressed: _copyLink,
            tooltip: 'Copy Link',
          ),
        if (widget.showQRCode)
          IconButton(
            icon: const Icon(Icons.qr_code),
            onPressed: _showQRCodeDialog,
            tooltip: 'Share QR Code',
          ),
        if (widget.showWatchParty)
          IconButton(
            icon: const Icon(Icons.group),
            onPressed: _createWatchParty,
            tooltip: 'Start Watch Party',
          ),
      ],
    );
  }
}

/// QR Code sharing dialog
class QRCodeDialog extends StatelessWidget {
  final String contentId;
  final String contentTitle;
  final String contentType;
  final SocialSharingService sharingService;

  const QRCodeDialog({
    Key? key,
    required this.contentId,
    required this.contentTitle,
    required this.contentType,
    required this.sharingService,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final qrCodeUrl = _generateQRCodeUrl(contentId, contentType);

    return Dialog(
      child: Container(
        padding: const EdgeInsets.all(24),
        constraints: const BoxConstraints(maxWidth: 400),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(
                  Icons.qr_code,
                  color: theme.primaryColor,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Share via QR Code',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            
            const SizedBox(height: 24),
            
            // QR Code
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  // Placeholder for QR code (in a real app, you'd use a QR code package)
                  Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: Colors.black, width: 2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.qr_code_2,
                            size: 80,
                            color: Colors.grey,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'QR Code',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    contentTitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Action buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.download),
                    label: const Text('Save QR'),
                    onPressed: () {
                      // In a real app, you'd save the QR code image
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('QR Code saved to gallery'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.share),
                    label: const Text('Share QR'),
                    onPressed: () async {
                      try {
                        await sharingService.shareContentWithQR(
                          contentId: contentId,
                          contentTitle: contentTitle,
                          contentType: contentType,
                          context: context,
                        );
                        Navigator.pop(context);
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Failed to share QR: $e'),
                            backgroundColor: theme.colorScheme.error,
                          ),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _generateQRCodeUrl(String contentId, String contentType) {
    return 'https://api.qrserver.com/v1/create-qr-code/?size=300x300&data=${Uri.encodeComponent('https://roseplayer.app/content/$contentType/$contentId')}';
  }
}