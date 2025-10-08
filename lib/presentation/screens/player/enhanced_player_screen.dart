import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:better_player/better_player.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rose_player/core/player/enhanced_player_controller.dart';
import 'package:rose_player/presentation/widgets/player/advanced_player_controls.dart';
import 'package:rose_player/presentation/widgets/player/player_gesture_detector.dart';
import 'package:rose_player/presentation/blocs/player/player_bloc.dart';
import 'package:rose_player/presentation/blocs/player/player_event.dart';
import 'package:rose_player/presentation/blocs/player/player_state.dart';

/// Enhanced player screen with advanced controls and gestures
class EnhancedPlayerScreen extends StatefulWidget {
  final String mediaUrl;
  final String mediaTitle;
  final String mediaType;
  final List<String>? subtitles;
  final List<String>? audioTracks;
  final String? posterUrl;
  final Duration? startPosition;

  const EnhancedPlayerScreen({
    Key? key,
    required this.mediaUrl,
    required this.mediaTitle,
    required this.mediaType,
    this.subtitles,
    this.audioTracks,
    this.posterUrl,
    this.startPosition,
  }) : super(key: key);

  @override
  State<EnhancedPlayerScreen> createState() => _EnhancedPlayerScreenState();
}

class _EnhancedPlayerScreenState extends State<EnhancedPlayerScreen> {
  late EnhancedPlayerController _enhancedController;
  late BetterPlayerController _betterPlayerController;
  bool _isFullscreen = false;
  bool _hasError = false;
  String _errorMessage = '';
  int _retryCount = 0;
  static const int _maxRetries = 3;
  Timer? _bufferingTimer;
  bool _isBuffering = false;
  bool _showControls = true;
  Timer? _controlsTimer;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
    _setupOrientation();
    _startControlsTimer();
  }

  @override
  void dispose() {
    _enhancedController.dispose();
    _bufferingTimer?.cancel();
    _controlsTimer?.cancel();
    _resetOrientation();
    super.dispose();
  }

  void _setupOrientation() {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  void _resetOrientation() {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  void _startControlsTimer() {
    _controlsTimer?.cancel();
    _controlsTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) {
        setState(() {
          _showControls = false;
        });
      }
    });
  }

  void _toggleControls() {
    setState(() {
      _showControls = !_showControls;
    });
    if (_showControls) {
      _startControlsTimer();
    }
  }

  void _initializePlayer() {
    try {
      _hasError = false;
      _errorMessage = '';
      
      final betterPlayerDataSource = BetterPlayerDataSource(
        BetterPlayerDataSourceType.network,
        widget.mediaUrl,
        liveStream: widget.mediaType == 'channel',
        headers: {
          'User-Agent': 'RosePlayer/1.0',
          'Accept': '*/*',
          'Connection': 'keep-alive',
        },
        subtitles: widget.subtitles?.map((url) => BetterPlayerSubtitlesSource(
          type: BetterPlayerSubtitlesSourceType.network,
          url: url,
        )).toList(),
        bufferingConfiguration: BetterPlayerBufferingConfiguration(
          minBufferMs: 15000,
          maxBufferMs: 50000,
          bufferForPlaybackMs: 2500,
          bufferForPlaybackAfterRebufferMs: 5000,
        ),
      );

      final betterPlayerConfiguration = BetterPlayerConfiguration(
        aspectRatio: 16 / 9,
        fit: BoxFit.contain,
        autoPlay: true,
        looping: false,
        fullScreenByDefault: false,
        allowedScreenSleep: false,
        deviceOrientationsAfterFullScreen: [
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ],
        systemOverlaysAfterFullScreen: [],
        errorBuilder: (context, errorMessage) => _buildErrorWidget(errorMessage),
        loadingWidget: _buildLoadingWidget(),
        controlsConfiguration: BetterPlayerControlsConfiguration(
          enableOverflowMenu: false, // We'll use our custom controls
          enableSkips: false,
          enablePip: true,
          enableAudioTracks: false,
          enableSubtitles: false,
          playerTheme: BetterPlayerTheme.material,
          controlBarColor: Colors.transparent,
          iconsColor: Colors.white,
          textColor: Colors.white,
          loadingColor: Theme.of(context).colorScheme.primary,
          backgroundColor: Colors.black,
          progressBarPlayedColor: Theme.of(context).colorScheme.primary,
          progressBarHandleColor: Theme.of(context).colorScheme.primary,
          progressBarBufferedColor: Colors.grey,
          progressBarBackgroundColor: Colors.grey.withOpacity(0.3),
          enableProgressBarDrag: false, // We'll handle this ourselves
          enableProgressBar: false,
          enableProgressText: false,
          showControlsOnInitialize: false,
          controlsHideTime: const Duration(milliseconds: 300),
          customControlsOnTap: () {},
        ),
      );

      _betterPlayerController = BetterPlayerController(
        betterPlayerConfiguration,
        betterPlayerDataSource: betterPlayerDataSource,
      );

      _enhancedController = EnhancedPlayerController(
        betterPlayerController: _betterPlayerController,
      );

      _betterPlayerController.addEventsListener(_handlePlayerEvent);
      
      if (widget.startPosition != null) {
        _betterPlayerController.seekTo(widget.startPosition!);
      }
      
    } catch (e) {
      _handlePlayerError('Failed to initialize player: ${e.toString()}');
    }
  }

  void _handlePlayerEvent(BetterPlayerEvent event) {
    switch (event.betterPlayerEventType) {
      case BetterPlayerEventType.play:
        _isBuffering = false;
        _bufferingTimer?.cancel();
        context.read<PlayerBloc>().add(PlayerStarted(
          mediaUrl: widget.mediaUrl,
          mediaTitle: widget.mediaTitle,
          mediaType: widget.mediaType,
        ));
        break;
        
      case BetterPlayerEventType.pause:
        context.read<PlayerBloc>().add(PlayerPaused());
        break;
        
      case BetterPlayerEventType.finished:
        context.read<PlayerBloc>().add(PlayerFinished());
        break;
        
      case BetterPlayerEventType.exception:
        if (event.parameters != null && event.parameters!['exception'] != null) {
          _handlePlayerError('Player exception: ${event.parameters!['exception']}');
        }
        break;
        
      case BetterPlayerEventType.bufferingStart:
        _isBuffering = true;
        _startBufferingTimer();
        break;
        
      case BetterPlayerEventType.bufferingEnd:
        _isBuffering = false;
        _bufferingTimer?.cancel();
        break;
        
      case BetterPlayerEventType.loading:
        _isBuffering = true;
        break;
        
      case BetterPlayerEventType.loaded:
        _isBuffering = false;
        _bufferingTimer?.cancel();
        break;
        
      default:
        break;
    }
  }

  void _startBufferingTimer() {
    _bufferingTimer?.cancel();
    _bufferingTimer = Timer(const Duration(seconds: 30), () {
      if (_isBuffering && mounted) {
        _handlePlayerError('Buffering timeout - check your connection');
      }
    });
  }

  void _handlePlayerError(String errorMessage) {
    if (mounted) {
      setState(() {
        _hasError = true;
        _errorMessage = errorMessage;
        _isBuffering = false;
      });
      
      _bufferingTimer?.cancel();
      context.read<PlayerBloc>().add(PlayerErrorEvent(errorMessage));
      
      if (_retryCount < _maxRetries) {
        Future.delayed(Duration(seconds: _retryCount + 2), () {
          if (mounted) {
            _retryPlayer();
          }
        });
      }
    }
  }

  void _retryPlayer() {
    if (_retryCount < _maxRetries) {
      _retryCount++;
      _hasError = false;
      _errorMessage = '';
      
      _betterPlayerController.dispose();
      _initializePlayer();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Retrying playback... (Attempt $_retryCount/$_maxRetries)'),
            backgroundColor: Theme.of(context).colorScheme.primary,
          ),
        );
      }
    }
  }

  void _handleVolumeChange(double volume) {
    _enhancedController.setVolume((volume * 100).round());
  }

  void _handleBrightnessChange(double brightness) {
    // System brightness control would go here
    // For now, we'll just show the indicator
  }

  void _handleSeek(Duration seekDuration) {
    final currentPosition = _betterPlayerController.videoPlayerController?.value.position ?? Duration.zero;
    final newPosition = currentPosition + seekDuration;
    _betterPlayerController.seekTo(newPosition);
  }

  void _handleDoubleTapLeft() {
    _handleSeek(const Duration(seconds: -10));
  }

  void _handleDoubleTapRight() {
    _handleSeek(const Duration(seconds: 10));
  }

  void _toggleFullscreen() {
    setState(() {
      _isFullscreen = !_isFullscreen;
    });
    
    if (_isFullscreen) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: BlocListener<PlayerBloc, PlayerState>(
        listener: (context, state) {
          if (state is PlayerError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
            );
          }
        },
        child: Stack(
          children: [
            // Video Player with Gesture Detection
            Center(
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: PlayerGestureDetector(
                  onTap: _toggleControls,
                  onVolumeChanged: _handleVolumeChange,
                  onBrightnessChanged: _handleBrightnessChange,
                  onSeek: _handleSeek,
                  onDoubleTapLeft: _handleDoubleTapLeft,
                  onDoubleTapRight: _handleDoubleTapRight,
                  child: BetterPlayer(controller: _betterPlayerController),
                ),
              ),
            ),
            
            // Advanced Controls Overlay
            if (_showControls && !_hasError)
              AdvancedPlayerControls(
                controller: _enhancedController,
                onBackPressed: () => Navigator.of(context).pop(),
                onFullscreenToggle: _toggleFullscreen,
                isFullscreen: _isFullscreen,
              ),
            
            // Loading overlay
            if (_isBuffering && !_hasError)
              _buildLoadingOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingOverlay() {
    return Container(
      color: Colors.black.withOpacity(0.7),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(
                Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _isBuffering ? 'Buffering...' : 'Loading video...',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Colors.white.withOpacity(0.8),
              ),
            ),
            if (_isBuffering)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Please wait while we prepare your video',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.white.withOpacity(0.6),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorWidget(String errorMessage) {
    return Container(
      color: Colors.black,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Playback Error',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                errorMessage,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withOpacity(0.8),
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 24),
            if (_retryCount < _maxRetries)
              ElevatedButton(
                onPressed: _retryPlayer,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Colors.white,
                ),
                child: Text('Retry (${_retryCount + 1}/$_maxRetries)'),
              )
            else
              Column(
                children: [
                  Text(
                    'Maximum retries reached',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.white.withOpacity(0.6),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Go Back'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingWidget() {
    return Container(
      color: Colors.black,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(
                Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Loading video...',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Colors.white.withOpacity(0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}