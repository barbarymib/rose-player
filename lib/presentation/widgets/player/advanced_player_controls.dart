import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rose_player/core/player/enhanced_player_controller.dart';

/// Advanced player controls with enhanced functionality
class AdvancedPlayerControls extends StatefulWidget {
  final EnhancedPlayerController controller;
  final VoidCallback? onBackPressed;
  final VoidCallback? onFullscreenToggle;
  final bool isFullscreen;

  const AdvancedPlayerControls({
    Key? key,
    required this.controller,
    this.onBackPressed,
    this.onFullscreenToggle,
    this.isFullscreen = false,
  }) : super(key: key);

  @override
  State<AdvancedPlayerControls> createState() => _AdvancedPlayerControlsState();
}

class _AdvancedPlayerControlsState extends State<AdvancedPlayerControls> {
  bool _showControls = true;
  Timer? _controlsTimer;
  bool _showStats = false;
  double _volume = 100;
  bool _isMuted = false;
  double _playbackSpeed = 1.0;

  @override
  void initState() {
    super.initState();
    _startControlsTimer();
  }

  @override
  void dispose() {
    _controlsTimer?.cancel();
    super.dispose();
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

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _toggleControls,
      child: AnimatedOpacity(
        opacity: _showControls ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 300),
        child: Stack(
          children: [
            // Top controls
            _buildTopControls(),
            
            // Center controls
            _buildCenterControls(),
            
            // Bottom controls
            _buildBottomControls(),
            
            // Stats overlay
            if (_showStats) _buildStatsOverlay(),
            
            // Volume control overlay
            _buildVolumeOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _buildTopControls() {
    return SafeArea(
      child: Container(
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
              onPressed: widget.onBackPressed ?? () => Navigator.of(context).pop(),
            ),
            const Spacer(),
            IconButton(
              icon: Icon(
                _showStats ? Icons.info : Icons.info_outline,
                color: Colors.white,
              ),
              onPressed: () {
                setState(() {
                  _showStats = !_showStats;
                });
              },
            ),
            IconButton(
              icon: const Icon(Icons.cast, color: Colors.white),
              onPressed: _showCastDialog,
            ),
            IconButton(
              icon: const Icon(Icons.more_vert, color: Colors.white),
              onPressed: _showMoreOptions,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCenterControls() {
    return Center(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Rewind 10s
          IconButton(
            icon: const Icon(Icons.replay_10, color: Colors.white, size: 48),
            onPressed: () => widget.controller.skipBackward(const Duration(seconds: 10)),
          ),
          const SizedBox(width: 32),
          
          // Play/Pause
          StreamBuilder<bool>(
            stream: widget.controller._betterPlayerController.isPlayingStream(),
            builder: (context, snapshot) {
              final isPlaying = snapshot.data ?? false;
              return IconButton(
                icon: Icon(
                  isPlaying ? Icons.pause_circle_filled : Icons.play_circle_filled,
                  color: Colors.white,
                  size: 64,
                ),
                onPressed: () {
                  if (isPlaying) {
                    widget.controller._betterPlayerController.pause();
                  } else {
                    widget.controller._betterPlayerController.play();
                  }
                },
              );
            },
          ),
          const SizedBox(width: 32),
          
          // Forward 10s
          IconButton(
            icon: const Icon(Icons.forward_10, color: Colors.white, size: 48),
            onPressed: () => widget.controller.skipForward(const Duration(seconds: 10)),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomControls() {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Progress bar
            _buildProgressBar(),
            const SizedBox(height: 8),
            
            // Control buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Volume
                IconButton(
                  icon: Icon(
                    _isMuted ? Icons.volume_off : Icons.volume_up,
                    color: Colors.white,
                  ),
                  onPressed: () {
                    setState(() {
                      _isMuted = !_isMuted;
                    });
                    widget.controller.toggleMute();
                  },
                ),
                
                // Speed
                TextButton(
                  onPressed: _showSpeedDialog,
                  child: Text(
                    '${_playbackSpeed}x',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                
                // Subtitles
                IconButton(
                  icon: const Icon(Icons.subtitles, color: Colors.white),
                  onPressed: _showSubtitleDialog,
                ),
                
                // Audio tracks
                IconButton(
                  icon: const Icon(Icons.audiotrack, color: Colors.white),
                  onPressed: _showAudioTrackDialog,
                ),
                
                // Picture in Picture
                IconButton(
                  icon: const Icon(Icons.picture_in_picture, color: Colors.white),
                  onPressed: () {
                    widget.controller.enterPictureInPicture();
                  },
                ),
                
                // Fullscreen
                IconButton(
                  icon: Icon(
                    widget.isFullscreen ? Icons.fullscreen_exit : Icons.fullscreen,
                    color: Colors.white,
                  ),
                  onPressed: widget.onFullscreenToggle,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressBar() {
    return StreamBuilder<Duration>(
      stream: widget.controller._betterPlayerController.videoPlayerController?.positionStream,
      builder: (context, positionSnapshot) {
        final position = positionSnapshot.data ?? Duration.zero;
        
        return StreamBuilder<Duration>(
          stream: widget.controller._betterPlayerController.videoPlayerController?.durationStream,
          builder: (context, durationSnapshot) {
            final duration = durationSnapshot.data ?? Duration.zero;
            
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Slider(
                  value: duration.inSeconds > 0 ? position.inSeconds / duration.inSeconds : 0,
                  onChanged: (value) {
                    final newPosition = Duration(seconds: (value * duration.inSeconds).round());
                    widget.controller.seekTo(newPosition);
                  },
                  activeColor: Theme.of(context).colorScheme.primary,
                  inactiveColor: Colors.white.withOpacity(0.3),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _formatDuration(position),
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                    Text(
                      _formatDuration(duration),
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildStatsOverlay() {
    return StreamBuilder<PlayerStats>(
      stream: widget.controller.statsStream,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();
        
        final stats = snapshot.data!;
        return Positioned(
          top: 100,
          right: 16,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.8),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Bitrate: ${(stats.bitrate / 1000000).toStringAsFixed(1)} Mbps', style: _statsTextStyle),
                Text('Buffer: ${(stats.bufferHealth * 100).toStringAsFixed(0)}%', style: _statsTextStyle),
                Text('Dropped: ${stats.droppedFrames}', style: _statsTextStyle),
                Text('Resolution: ${stats.videoDimensions.width.toInt()}x${stats.videoDimensions.height.toInt()}', style: _statsTextStyle),
                Text('FPS: ${stats.fps.toStringAsFixed(1)}', style: _statsTextStyle),
                Text('Speed: ${(stats.downloadSpeed / 1000000).toStringAsFixed(1)} MB/s', style: _statsTextStyle),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildVolumeOverlay() {
    return StreamBuilder<int>(
      stream: Stream.value(_volume),
      builder: (context, snapshot) {
        return Positioned(
          left: 16,
          top: MediaQuery.of(context).size.height / 2 - 100,
          child: AnimatedOpacity(
            opacity: _volume != 100 ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 300),
            child: Container(
              width: 40,
              height: 200,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.8),
                borderRadius: BorderRadius.circular(20),
              ),
              child: RotatedBox(
                quarterTurns: 3,
                child: Slider(
                  value: _volume / 100.0,
                  onChanged: (value) {
                    setState(() {
                      _volume = (value * 100).round();
                    });
                    widget.controller.setVolume(_volume);
                  },
                  activeColor: Theme.of(context).colorScheme.primary,
                  inactiveColor: Colors.white.withOpacity(0.3),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  TextStyle get _statsTextStyle => const TextStyle(
    color: Colors.white,
    fontSize: 12,
    fontFamily: 'monospace',
  );

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    
    if (hours > 0) {
      return '${twoDigits(hours)}:${twoDigits(minutes)}:${twoDigits(seconds)}';
    } else {
      return '${twoDigits(minutes)}:${twoDigits(seconds)}';
    }
  }

  void _showSpeedDialog() {
    final speeds = [0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0];
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Playback Speed'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: speeds.map((speed) => RadioListTile<double>(
            title: Text('${speed}x'),
            value: speed,
            groupValue: _playbackSpeed,
            onChanged: (value) {
              setState(() {
                _playbackSpeed = value!;
              });
              widget.controller.setPlaybackSpeed(_playbackSpeed);
              Navigator.pop(context);
            },
          )).toList(),
        ),
      ),
    );
  }

  void _showSubtitleDialog() {
    // Implementation would show available subtitle tracks
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Subtitle selection coming soon...')),
    );
  }

  void _showAudioTrackDialog() {
    // Implementation would show available audio tracks
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Audio track selection coming soon...')),
    );
  }

  void _showCastDialog() {
    // Implementation would show available cast devices
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Cast functionality coming soon...')),
    );
  }

  void _showMoreOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.screenshot),
            title: const Text('Take Screenshot'),
            onTap: () {
              Navigator.pop(context);
              widget.controller.takeScreenshot();
            },
          ),
          ListTile(
            leading: const Icon(Icons.bug_report),
            title: const Text('Report Issue'),
            onTap: () {
              Navigator.pop(context);
              // Implementation for reporting issues
            },
          ),
          ListTile(
            leading: const Icon(Icons.settings),
            title: const Text('Player Settings'),
            onTap: () {
              Navigator.pop(context);
              // Implementation for player settings
            },
          ),
        ],
      ),
    );
  }
}