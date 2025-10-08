import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:better_player/better_player.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rose_player/presentation/blocs/player/player_bloc.dart';
import 'package:rose_player/presentation/widgets/common/gradient_button.dart';
import 'dart:async';

import '../../blocs/player/player_bloc.dart';
import '../../blocs/player/player_event.dart';
import '../../blocs/player/player_state.dart';
import '../../widgets/gradient_button.dart';

class PlayerScreen extends StatefulWidget {
  final String mediaUrl;
  final String mediaTitle;
  final String mediaType;
  final List<String>? subtitles;
  final List<String>? audioTracks;

  const PlayerScreen({
    Key? key,
    required this.mediaUrl,
    required this.mediaTitle,
    required this.mediaType,
    this.subtitles,
    this.audioTracks,
  }) : super(key: key);

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late BetterPlayerController _betterPlayerController;
  bool _isFullscreen = false;
  bool _hasError = false;
  String _errorMessage = '';
  int _retryCount = 0;
  static const int _maxRetries = 3;
  Timer? _bufferingTimer;
  bool _isBuffering = false;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
    
    // Set landscape orientation for video player
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    
    // Hide system UI
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    _betterPlayerController.dispose();
    
    // Reset orientation
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    
    // Show system UI
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    
    super.dispose();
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
        errorBuilder: (context, errorMessage) {
          return _buildErrorWidget(errorMessage);
        },
        loadingWidget: _buildLoadingWidget(),
        controlsConfiguration: BetterPlayerControlsConfiguration(
          enableOverflowMenu: true,
          enableSkips: false,
          enablePip: true,
          enableAudioTracks: widget.audioTracks?.isNotEmpty ?? false,
          enableSubtitles: widget.subtitles?.isNotEmpty ?? false,
          playerTheme: BetterPlayerTheme.material,
          controlBarColor: Colors.black.withOpacity(0.7),
          iconsColor: Colors.white,
          textColor: Colors.white,
          loadingColor: Theme.of(context).colorScheme.primary,
          backgroundColor: Colors.black,
          progressBarPlayedColor: Theme.of(context).colorScheme.primary,
          progressBarHandleColor: Theme.of(context).colorScheme.primary,
          progressBarBufferedColor: Colors.grey,
          progressBarBackgroundColor: Colors.grey.withOpacity(0.3),
          enableProgressBarDrag: true,
          enableProgressBar: true,
          enableProgressText: true,
          showControlsOnInitialize: true,
          controlsHideTime: const Duration(milliseconds: 300),
          customControlsOnTap: () {
            setState(() {
              _isFullscreen = !_isFullscreen;
            });
          },
        ),
      );

      _betterPlayerController = BetterPlayerController(
        betterPlayerConfiguration,
        betterPlayerDataSource: betterPlayerDataSource,
      );

      _betterPlayerController.addEventsListener((event) {
        _handlePlayerEvent(event);
      });
      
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
      
      // Reinitialize the player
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
            // Video Player
            Center(
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: BetterPlayer(controller: _betterPlayerController),
              ),
            ),
            
            // Custom Overlay Controls
            if (!_isFullscreen)
              SafeArea(
                child: Column(
                  children: [
                    // Top Bar
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withOpacity(0.8),
                            Colors.transparent,
                          ],
                        ),
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.arrow_back, color: Colors.white),
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                          Expanded(
                            child: Text(
                              widget.mediaTitle,
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.fullscreen, color: Colors.white),
                            onPressed: () {
                              _betterPlayerController.enterFullScreen();
                            },
                          ),
                        ],
                      ),
                    ),
                    
                    const Spacer(),
                    
                    // Bottom Controls
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            Colors.black.withOpacity(0.8),
                            Colors.transparent,
                          ],
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          // Audio Track Selection
                          if (widget.audioTracks?.isNotEmpty ?? false)
                            IconButton(
                              icon: const Icon(Icons.audiotrack, color: Colors.white),
                              onPressed: () {
                                _showAudioTrackSelection();
                              },
                            ),
                          
                          // Subtitle Selection
                          if (widget.subtitles?.isNotEmpty ?? false)
                            IconButton(
                              icon: const Icon(Icons.subtitles, color: Colors.white),
                              onPressed: () {
                                _showSubtitleSelection();
                              },
                            ),
                          
                          // Playback Speed
                          IconButton(
                            icon: const Icon(Icons.speed, color: Colors.white),
                            onPressed: () {
                              _showPlaybackSpeedSelection();
                            },
                          ),
                          
                          // Quality Selection
                          IconButton(
                            icon: const Icon(Icons.hd, color: Colors.white),
                            onPressed: () {
                              _showQualitySelection();
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showAudioTrackSelection() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Audio Track'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Default'),
              onTap: () {
                _betterPlayerController.setAudioTrack('0');
                Navigator.pop(context);
              },
            ),
            // Add more audio tracks if available
            if (widget.audioTracks != null)
              ...widget.audioTracks!.map((track) => ListTile(
                title: Text(track),
                onTap: () {
                  _betterPlayerController.setAudioTrack(track);
                  Navigator.pop(context);
                },
              )),
          ],
        ),
      ),
    );
  }

  void _showSubtitleSelection() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Subtitle'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('None'),
              onTap: () {
                _betterPlayerController.clearSubtitles();
                Navigator.pop(context);
              },
            ),
            // Add more subtitle options if available
            if (widget.subtitles != null)
              ...widget.subtitles!.map((subtitle) => ListTile(
                title: Text('Subtitle ${widget.subtitles!.indexOf(subtitle) + 1}'),
                onTap: () {
                  _betterPlayerController.setupSubtitleDataSource(
                    BetterPlayerSubtitlesSource(
                      type: BetterPlayerSubtitlesSourceType.network,
                      url: subtitle,
                    ),
                  );
                  Navigator.pop(context);
                },
              )),
          ],
        ),
      ),
    );
  }

  void _showPlaybackSpeedSelection() {
    final speeds = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Playback Speed'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: speeds.map((speed) => ListTile(
            title: Text('${speed}x'),
            onTap: () {
              _betterPlayerController.setSpeed(speed);
              Navigator.pop(context);
            },
          )).toList(),
        ),
      ),
    );
  }

  void _showQualitySelection() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Video Quality'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Auto'),
              onTap: () {
                _betterPlayerController.setOverriddenFit(BoxFit.contain);
                Navigator.pop(context);
              },
            ),
            const ListTile(
              title: Text('1080p'),
              enabled: false,
            ),
            const ListTile(
              title: Text('720p'),
              enabled: false,
            ),
            const ListTile(
              title: Text('480p'),
              enabled: false,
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
              GradientButton(
                text: 'Retry (${_retryCount + 1}/$_maxRetries)',
                onPressed: _retryPlayer,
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
                  GradientButton(
                    text: 'Go Back',
                    onPressed: () => Navigator.of(context).pop(),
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
}