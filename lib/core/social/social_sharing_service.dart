import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';
import 'package:rose_player/core/analytics/analytics_manager.dart';
import 'package:rose_player/domain/entities/media_entities.dart';
import 'package:rose_player/data/models/movie_model.dart';
import 'package:rose_player/data/models/series_model.dart';

/// Service for handling social sharing functionality
class SocialSharingService {
  final AnalyticsManager _analyticsManager;
  
  SocialSharingService({required AnalyticsManager analyticsManager})
      : _analyticsManager = analyticsManager;

  /// Share movie content
  Future<void> shareMovie({
    required Movie movie,
    String? customMessage,
    required BuildContext context,
  }) async {
    try {
      final shareText = customMessage ?? 
          '🎬 Check out "${movie.title}" on Rose Player!\n\n'
          '${movie.description ?? "Watch this amazing movie now!"}\n\n'
          'Duration: ${_formatDuration(movie.duration)}\n'
          'Genre: ${movie.genre ?? "Various"}\n\n'
          '📱 Download Rose Player to watch more great content!';

      await Share.share(
        shareText,
        subject: 'Check out "${movie.title}" on Rose Player',
      );

      // Track sharing analytics
      _analyticsManager.trackEvent(
        AnalyticsEventType.contentShared,
        properties: {
          'contentType': 'movie',
          'contentId': movie.id,
          'contentTitle': movie.title,
          'shareType': 'text',
          'platform': 'native',
        },
      );
    } catch (e) {
      _showShareError(context, 'Failed to share movie: $e');
      rethrow;
    }
  }

  /// Share series content
  Future<void> shareSeries({
    required Series series,
    String? customMessage,
    required BuildContext context,
  }) async {
    try {
      final shareText = customMessage ?? 
          '📺 Check out "${series.title}" on Rose Player!\n\n'
          '${series.description ?? "Watch this amazing series now!"}\n\n'
          'Episodes: ${series.episodes?.length ?? 0}\n'
          'Genre: ${series.genre ?? "Various"}\n\n'
          '📱 Download Rose Player to watch more great content!';

      await Share.share(
        shareText,
        subject: 'Check out "${series.title}" on Rose Player',
      );

      // Track sharing analytics
      _analyticsManager.trackEvent(
        AnalyticsEventType.contentShared,
        properties: {
          'contentType': 'series',
          'contentId': series.id,
          'contentTitle': series.title,
          'shareType': 'text',
          'platform': 'native',
        },
      );
    } catch (e) {
      _showShareError(context, 'Failed to share series: $e');
      rethrow;
    }
  }

  /// Share specific episode
  Future<void> shareEpisode({
    required Series series,
    required Episode episode,
    String? customMessage,
    required BuildContext context,
  }) async {
    try {
      final shareText = customMessage ?? 
          '📺 Check out "${series.title}" - Episode ${episode.episodeNumber} on Rose Player!\n\n'
          '${episode.title ?? "Watch this amazing episode now!"}\n\n'
          'Season ${episode.seasonNumber}, Episode ${episode.episodeNumber}\n'
          '${episode.description ?? ""}\n\n'
          '📱 Download Rose Player to watch more great content!';

      await Share.share(
        shareText,
        subject: '${series.title} - Episode ${episode.episodeNumber}',
      );

      // Track sharing analytics
      _analyticsManager.trackEvent(
        AnalyticsEventType.contentShared,
        properties: {
          'contentType': 'episode',
          'contentId': episode.id,
          'seriesId': series.id,
          'seriesTitle': series.title,
          'episodeTitle': episode.title,
          'episodeNumber': episode.episodeNumber,
          'shareType': 'text',
          'platform': 'native',
        },
      );
    } catch (e) {
      _showShareError(context, 'Failed to share episode: $e');
      rethrow;
    }
  }

  /// Share screenshot of current content with QR code
  Future<void> shareContentWithQR({
    required String contentId,
    required String contentTitle,
    required String contentType,
    required BuildContext context,
    GlobalKey? screenshotKey,
  }) async {
    try {
      // Create a screenshot if key is provided
      if (screenshotKey != null) {
        final screenshot = await _captureWidget(screenshotKey);
        if (screenshot != null) {
          await _shareScreenshotWithQR(
            screenshot: screenshot,
            contentId: contentId,
            contentTitle: contentTitle,
            contentType: contentType,
            context: context,
          );
          return;
        }
      }

      // Fallback to text sharing with QR code URL
      final qrCodeUrl = _generateQRCodeUrl(contentId, contentType);
      final shareText = '🎬 Check out "$contentTitle" on Rose Player!\n\n'
          'Scan this QR code or visit: $qrCodeUrl\n\n'
          '📱 Download Rose Player to watch more great content!';

      await Share.share(
        shareText,
        subject: 'Check out "$contentTitle" on Rose Player',
      );

      // Track sharing analytics
      _analyticsManager.trackEvent(
        AnalyticsEventType.contentShared,
        properties: {
          'contentType': contentType,
          'contentId': contentId,
          'contentTitle': contentTitle,
          'shareType': 'qr',
          'platform': 'native',
        },
      );
    } catch (e) {
      _showShareError(context, 'Failed to share with QR: $e');
      rethrow;
    }
  }

  /// Share watch party invitation
  Future<void> shareWatchParty({
    required String partyId,
    required String partyName,
    required String contentTitle,
    required int maxParticipants,
    required BuildContext context,
  }) async {
    try {
      final shareText = '🎉 Join my Watch Party!\n\n'
          '🎬 "$contentTitle"\n'
          '🎊 Party: $partyName\n'
          '👥 Max participants: $maxParticipants\n\n'
          'Join here: ${_generateWatchPartyUrl(partyId)}\n\n'
          '📱 Download Rose Player to join the party!';

      await Share.share(
        shareText,
        subject: 'Join my Rose Player Watch Party!',
      );

      // Track watch party sharing analytics
      _analyticsManager.trackEvent(
        AnalyticsEventType.watchPartyShared,
        properties: {
          'partyId': partyId,
          'partyName': partyName,
          'contentTitle': contentTitle,
          'maxParticipants': maxParticipants,
          'shareType': 'invitation',
          'platform': 'native',
        },
      );
    } catch (e) {
      _showShareError(context, 'Failed to share watch party: $e');
      rethrow;
    }
  }

  /// Share app invitation
  Future<void> shareAppInvitation({
    String? customMessage,
    required BuildContext context,
  }) async {
    try {
      final shareText = customMessage ?? 
          '📱 Hey! Check out Rose Player - the ultimate streaming app!\n\n'
          '🎬 Watch movies and TV series\n'
          '🎉 Join watch parties with friends\n'
          '📊 Get personalized recommendations\n'
          '📱 Available on all platforms\n\n'
          'Download now: https://roseplayer.app/download';

      await Share.share(
        shareText,
        subject: 'Check out Rose Player!',
      );

      // Track app invitation sharing analytics
      _analyticsManager.trackEvent(
        AnalyticsEventType.appShared,
        properties: {
          'shareType': 'invitation',
          'platform': 'native',
        },
      );
    } catch (e) {
      _showShareError(context, 'Failed to share app invitation: $e');
      rethrow;
    }
  }

  /// Copy content link to clipboard
  Future<void> copyContentLink({
    required String contentId,
    required String contentType,
    required String contentTitle,
    required BuildContext context,
  }) async {
    try {
      final contentUrl = _generateContentUrl(contentId, contentType);
      await Clipboard.setData(ClipboardData(text: contentUrl));

      // Show confirmation
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Link to "$contentTitle" copied to clipboard'),
          duration: const Duration(seconds: 2),
          action: SnackBarAction(
            label: 'Share',
            onPressed: () {
              Share.share(contentUrl, subject: 'Check out "$contentTitle" on Rose Player');
            },
          ),
        ),
      );

      // Track link copying analytics
      _analyticsManager.trackEvent(
        AnalyticsEventType.contentShared,
        properties: {
          'contentType': contentType,
          'contentId': contentId,
          'contentTitle': contentTitle,
          'shareType': 'link_copy',
          'platform': 'native',
        },
      );
    } catch (e) {
      _showShareError(context, 'Failed to copy link: $e');
      rethrow;
    }
  }

  /// Share content with custom image
  Future<void> shareWithCustomImage({
    required String contentId,
    required String contentTitle,
    required String contentType,
    required Uint8List imageData,
    String? customMessage,
    required BuildContext context,
  }) async {
    try {
      final shareText = customMessage ?? 
          '🎬 Check out "$contentTitle" on Rose Player!\n\n'
          '📱 Download Rose Player to watch more great content!';

      final tempFile = XFile.fromData(
        imageData,
        name: 'rose_player_$contentId.jpg',
        mimeType: 'image/jpeg',
      );

      await Share.shareXFiles(
        [tempFile],
        text: shareText,
        subject: 'Check out "$contentTitle" on Rose Player',
      );

      // Track sharing analytics
      _analyticsManager.trackEvent(
        AnalyticsEventType.contentShared,
        properties: {
          'contentType': contentType,
          'contentId': contentId,
          'contentTitle': contentTitle,
          'shareType': 'image',
          'platform': 'native',
        },
      );
    } catch (e) {
      _showShareError(context, 'Failed to share with image: $e');
      rethrow;
    }
  }

  // Helper methods
  String _formatDuration(int? duration) {
    if (duration == null) return 'Unknown';
    final hours = duration ~/ 60;
    final minutes = duration % 60;
    return '${hours}h ${minutes}m';
  }

  String _generateContentUrl(String contentId, String contentType) {
    return 'https://roseplayer.app/content/$contentType/$contentId';
  }

  String _generateQRCodeUrl(String contentId, String contentType) {
    return 'https://api.qrserver.com/v1/create-qr-code/?size=300x300&data=${Uri.encodeComponent(_generateContentUrl(contentId, contentType))}';
  }

  String _generateWatchPartyUrl(String partyId) {
    return 'https://roseplayer.app/watch-party/$partyId';
  }

  Future<Uint8List?> _captureWidget(GlobalKey key) async {
    try {
      final RenderRepaintBoundary boundary = 
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final ui.Image image = await boundary.toImage(pixelRatio: 2.0);
      final ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (e) {
      print('Error capturing widget: $e');
      return null;
    }
  }

  Future<void> _shareScreenshotWithQR({
    required Uint8List screenshot,
    required String contentId,
    required String contentTitle,
    required String contentType,
    required BuildContext context,
  }) async {
    try {
      final shareText = '🎬 Check out "$contentTitle" on Rose Player!\n\n'
          '📱 Download Rose Player to watch more great content!';

      final tempFile = XFile.fromData(
        screenshot,
        name: 'rose_player_screenshot.jpg',
        mimeType: 'image/jpeg',
      );

      await Share.shareXFiles(
        [tempFile],
        text: shareText,
        subject: 'Check out "$contentTitle" on Rose Player',
      );

      // Track sharing analytics
      _analyticsManager.trackEvent(
        AnalyticsEventType.contentShared,
        properties: {
          'contentType': contentType,
          'contentId': contentId,
          'contentTitle': contentTitle,
          'shareType': 'screenshot',
          'platform': 'native',
        },
      );
    } catch (e) {
      _showShareError(context, 'Failed to share screenshot: $e');
      rethrow;
    }
  }

  void _showShareError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.error,
        duration: const Duration(seconds: 3),
      ),
    );
  }
}