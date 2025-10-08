import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Gesture detector for player with volume and brightness control
class PlayerGestureDetector extends StatefulWidget {
  final Widget child;
  final Function(double) onVolumeChanged;
  final Function(double) onBrightnessChanged;
  final Function(Duration) onSeek;
  final VoidCallback onTap;
  final VoidCallback onDoubleTapLeft;
  final VoidCallback onDoubleTapRight;

  const PlayerGestureDetector({
    Key? key,
    required this.child,
    required this.onVolumeChanged,
    required this.onBrightnessChanged,
    required this.onSeek,
    required this.onTap,
    required this.onDoubleTapLeft,
    required this.onDoubleTapRight,
  }) : super(key: key);

  @override
  State<PlayerGestureDetector> createState() => _PlayerGestureDetectorState();
}

class _PlayerGestureDetectorState extends State<PlayerGestureDetector> {
  double _currentVolume = 0.0;
  double _currentBrightness = 0.0;
  bool _showVolumeIndicator = false;
  bool _showBrightnessIndicator = false;
  bool _showSeekIndicator = false;
  double _volumeIndicatorValue = 0.0;
  double _brightnessIndicatorValue = 0.0;
  Duration _seekDuration = Duration.zero;
  Timer? _indicatorTimer;

  @override
  void initState() {
    super.initState();
    _initializeSystemValues();
  }

  @override
  void dispose() {
    _indicatorTimer?.cancel();
    super.dispose();
  }

  Future<void> _initializeSystemValues() async {
    try {
      _currentVolume = await SystemChrome.getSystemVolume();
      _currentBrightness = await SystemChrome.getSystemBrightness();
    } catch (e) {
      debugPrint('Failed to get system values: $e');
      _currentVolume = 0.5;
      _currentBrightness = 0.5;
    }
  }

  void _showIndicator({
    bool showVolume = false,
    bool showBrightness = false,
    bool showSeek = false,
  }) {
    setState(() {
      _showVolumeIndicator = showVolume;
      _showBrightnessIndicator = showBrightness;
      _showSeekIndicator = showSeek;
    });

    _indicatorTimer?.cancel();
    _indicatorTimer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) {
        setState(() {
          _showVolumeIndicator = false;
          _showBrightnessIndicator = false;
          _showSeekIndicator = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onDoubleTap: _handleDoubleTap,
      onVerticalDragStart: _handleVerticalDragStart,
      onVerticalDragUpdate: _handleVerticalDragUpdate,
      onVerticalDragEnd: _handleVerticalDragEnd,
      onHorizontalDragStart: _handleHorizontalDragStart,
      onHorizontalDragUpdate: _handleHorizontalDragUpdate,
      onHorizontalDragEnd: _handleHorizontalDragEnd,
      child: Stack(
        children: [
          widget.child,
          
          // Volume indicator
          if (_showVolumeIndicator)
            _buildVolumeIndicator(),
            
          // Brightness indicator
          if (_showBrightnessIndicator)
            _buildBrightnessIndicator(),
            
          // Seek indicator
          if (_showSeekIndicator)
            _buildSeekIndicator(),
        ],
      ),
    );
  }

  void _handleDoubleTap(TapDownDetails details) {
    final screenWidth = MediaQuery.of(context).size.width;
    final tapPosition = details.localPosition.dx;
    
    if (tapPosition < screenWidth / 2) {
      // Left side - rewind
      widget.onDoubleTapLeft();
      _showSeekIndicatorWithDuration(const Duration(seconds: -10));
    } else {
      // Right side - forward
      widget.onDoubleTapRight();
      _showSeekIndicatorWithDuration(const Duration(seconds: 10));
    }
  }

  void _handleVerticalDragStart(DragStartDetails details) {
    final screenWidth = MediaQuery.of(context).size.width;
    final dragPosition = details.localPosition.dx;
    
    if (dragPosition < screenWidth / 2) {
      // Left side - brightness
      _brightnessIndicatorValue = _currentBrightness;
    } else {
      // Right side - volume
      _volumeIndicatorValue = _currentVolume;
    }
  }

  void _handleVerticalDragUpdate(DragUpdateDetails details) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final dragPosition = details.localPosition;
    final delta = -details.delta.dy / screenHeight;
    
    if (dragPosition.dx < screenWidth / 2) {
      // Left side - brightness
      _currentBrightness = (_currentBrightness + delta).clamp(0.0, 1.0);
      _brightnessIndicatorValue = _currentBrightness;
      
      setState(() {
        _showBrightnessIndicator = true;
      });
      
      widget.onBrightnessChanged(_currentBrightness);
      SystemChrome.setSystemBrightness(_currentBrightness);
    } else {
      // Right side - volume
      _currentVolume = (_currentVolume + delta).clamp(0.0, 1.0);
      _volumeIndicatorValue = _currentVolume;
      
      setState(() {
        _showVolumeIndicator = true;
      });
      
      widget.onVolumeChanged(_currentVolume);
      SystemChrome.setSystemVolume(_currentVolume);
    }
  }

  void _handleVerticalDragEnd(DragEndDetails details) {
    _showIndicator();
  }

  void _handleHorizontalDragStart(DragStartDetails details) {
    // Store initial seek position
  }

  void _handleHorizontalDragUpdate(DragUpdateDetails details) {
    final screenWidth = MediaQuery.of(context).size.width;
    final delta = details.delta.dx / screenWidth;
    final seekDelta = Duration(seconds: (delta * 60).round()); // 60 seconds per full screen swipe
    
    _seekDuration += seekDelta;
    
    setState(() {
      _showSeekIndicator = true;
    });
  }

  void _handleHorizontalDragEnd(DragEndDetails details) {
    widget.onSeek(_seekDuration);
    _showIndicator();
    _seekDuration = Duration.zero;
  }

  void _showSeekIndicatorWithDuration(Duration duration) {
    setState(() {
      _seekDuration = duration;
      _showSeekIndicator = true;
    });
    
    Timer(const Duration(milliseconds: 1000), () {
      if (mounted) {
        setState(() {
          _showSeekIndicator = false;
        });
      }
    });
  }

  Widget _buildVolumeIndicator() {
    return Positioned(
      right: 32,
      top: MediaQuery.of(context).size.height / 2 - 100,
      child: Container(
        width: 40,
        height: 200,
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.8),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _volumeIndicatorValue > 0.5 ? Icons.volume_up :
              _volumeIndicatorValue > 0 ? Icons.volume_down :
              Icons.volume_mute,
              color: Colors.white,
              size: 24,
            ),
            const SizedBox(height: 8),
            RotatedBox(
              quarterTurns: 3,
              child: LinearProgressIndicator(
                value: _volumeIndicatorValue,
                backgroundColor: Colors.white.withOpacity(0.3),
                valueColor: AlwaysStoppedAnimation<Color>(
                  Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${(_volumeIndicatorValue * 100).round()}%',
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBrightnessIndicator() {
    return Positioned(
      left: 32,
      top: MediaQuery.of(context).size.height / 2 - 100,
      child: Container(
        width: 40,
        height: 200,
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.8),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _brightnessIndicatorValue > 0.5 ? Icons.brightness_high :
              _brightnessIndicatorValue > 0 ? Icons.brightness_medium :
              Icons.brightness_low,
              color: Colors.white,
              size: 24,
            ),
            const SizedBox(height: 8),
            RotatedBox(
              quarterTurns: 3,
              child: LinearProgressIndicator(
                value: _brightnessIndicatorValue,
                backgroundColor: Colors.white.withOpacity(0.3),
                valueColor: AlwaysStoppedAnimation<Color>(
                  Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${(_brightnessIndicatorValue * 100).round()}%',
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSeekIndicator() {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.8),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _seekDuration.inSeconds < 0 ? Icons.replay_10 : Icons.forward_10,
              color: Colors.white,
              size: 32,
            ),
            const SizedBox(width: 16),
            Text(
              '${_seekDuration.inSeconds > 0 ? '+' : ''}${_seekDuration.inSeconds}s',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}