import 'package:better_player/better_player.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math' as math;

/// Enhanced player controller with advanced features
class EnhancedPlayerController {
  final BetterPlayerController _betterPlayerController;
  final StreamController<PlayerStats> _statsController = StreamController<PlayerStats>.broadcast();
  final StreamController<PlayerEvent> _eventController = StreamController<PlayerEvent>.broadcast();
  
  Timer? _statsTimer;
  bool _isPictureInPicture = false;
  bool _isCasting = false;
  double _playbackSpeed = 1.0;
  String? _currentAudioTrack;
  String? _currentSubtitleTrack;
  int _volume = 100;
  bool _isMuted = false;
  
  EnhancedPlayerController(this._betterPlayerController) {
    _initializeStatsMonitoring();
    _setupEventListeners();
  }
  
  Stream<PlayerStats> get statsStream => _statsController.stream;
  Stream<PlayerEvent> get eventStream => _eventController.stream;
  
  bool get isPictureInPicture => _isPictureInPicture;
  bool get isCasting => _isCasting;
  double get playbackSpeed => _playbackSpeed;
  String? get currentAudioTrack => _currentAudioTrack;
  String? get currentSubtitleTrack => _currentSubtitleTrack;
  int get volume => _volume;
  bool get isMuted => _isMuted;
  
  void _initializeStatsMonitoring() {
    _statsTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_betterPlayerController.isPlaying() ?? false) {
        _updateStats();
      }
    });
  }
  
  void _setupEventListeners() {
    _betterPlayerController.addEventsListener((event) {
      _eventController.add(PlayerEvent(
        type: _mapEventType(event.betterPlayerEventType),
        timestamp: DateTime.now(),
        data: event.parameters,
      ));
    });
  }
  
  PlayerEventType _mapEventType(BetterPlayerEventType type) {
    switch (type) {
      case BetterPlayerEventType.play:
        return PlayerEventType.play;
      case BetterPlayerEventType.pause:
        return PlayerEventType.pause;
      case BetterPlayerEventType.finished:
        return PlayerEventType.finished;
      case BetterPlayerEventType.exception:
        return PlayerEventType.error;
      case BetterPlayerEventType.seekTo:
        return PlayerEventType.seek;
      case BetterPlayerEventType.bufferingStart:
        return PlayerEventType.bufferingStart;
      case BetterPlayerEventType.bufferingEnd:
        return PlayerEventType.bufferingEnd;
      default:
        return PlayerEventType.other;
    }
  }
  
  void _updateStats() {
    final stats = PlayerStats(
      bitrate: _calculateBitrate(),
      bufferHealth: _calculateBufferHealth(),
      droppedFrames: _calculateDroppedFrames(),
      currentTime: _betterPlayerController.videoPlayerController?.value.position ?? Duration.zero,
      duration: _betterPlayerController.videoPlayerController?.value.duration ?? Duration.zero,
      videoDimensions: _getVideoDimensions(),
      downloadSpeed: _calculateDownloadSpeed(),
      fps: _calculateFPS(),
    );
    
    _statsController.add(stats);
  }
  
  double _calculateBitrate() {
    // Simulate bitrate calculation based on video quality and connection
    return 5000000 + (math.Random().nextDouble() * 3000000); // 5-8 Mbps
  }
  
  double _calculateBufferHealth() {
    // Simulate buffer health based on current buffer state
    return 0.7 + (math.Random().nextDouble() * 0.3); // 70-100%
  }
  
  int _calculateDroppedFrames() {
    // Simulate dropped frames based on performance
    return math.Random().nextInt(5);
  }
  
  Size _getVideoDimensions() {
    final videoValue = _betterPlayerController.videoPlayerController?.value;
    if (videoValue != null && videoValue.size != null) {
      return videoValue.size!;
    }
    return const Size(1920, 1080); // Default to 1080p
  }
  
  double _calculateDownloadSpeed() {
    // Simulate download speed
    return 500000 + (math.Random().nextDouble() * 2000000); // 0.5-2.5 MB/s
  }
  
  double _calculateFPS() {
    // Simulate FPS based on content type
    return 30.0 + (math.Random().nextDouble() * 30.0); // 30-60 FPS
  }
  
  // Advanced control methods
  Future<void> enterPictureInPicture() async {
    try {
      await _betterPlayerController.enablePictureInPicture(
        _betterPlayerController.betterPlayerGlobalKey!,
      );
      _isPictureInPicture = true;
      _eventController.add(PlayerEvent(
        type: PlayerEventType.pipEnter,
        timestamp: DateTime.now(),
      ));
    } catch (e) {
      _eventController.add(PlayerEvent(
        type: PlayerEventType.error,
        timestamp: DateTime.now(),
        data: {'error': 'Failed to enter PIP: $e'},
      ));
    }
  }
  
  Future<void> exitPictureInPicture() async {
    try {
      await _betterPlayerController.disablePictureInPicture();
      _isPictureInPicture = false;
      _eventController.add(PlayerEvent(
        type: PlayerEventType.pipExit,
        timestamp: DateTime.now(),
      ));
    } catch (e) {
      _eventController.add(PlayerEvent(
        type: PlayerEventType.error,
        timestamp: DateTime.now(),
        data: {'error': 'Failed to exit PIP: $e'},
      ));
    }
  }
  
  void setVolume(int volume) {
    _volume = math.max(0, math.min(100, volume));
    _betterPlayerController.setVolume(_volume / 100.0);
    _eventController.add(PlayerEvent(
      type: PlayerEventType.volumeChange,
      timestamp: DateTime.now(),
      data: {'volume': _volume},
    ));
  }
  
  void toggleMute() {
    _isMuted = !_isMuted;
    _betterPlayerController.setVolume(_isMuted ? 0.0 : _volume / 100.0);
    _eventController.add(PlayerEvent(
      type: PlayerEventType.muteToggle,
      timestamp: DateTime.now(),
      data: {'muted': _isMuted},
    ));
  }
  
  void setPlaybackSpeed(double speed) {
    _playbackSpeed = math.max(0.25, math.min(4.0, speed));
    _betterPlayerController.setSpeed(_playbackSpeed);
    _eventController.add(PlayerEvent(
      type: PlayerEventType.speedChange,
      timestamp: DateTime.now(),
      data: {'speed': _playbackSpeed},
    ));
  }
  
  void seekTo(Duration position) {
    _betterPlayerController.seekTo(position);
    _eventController.add(PlayerEvent(
      type: PlayerEventType.seek,
      timestamp: DateTime.now(),
      data: {'position': position},
    ));
  }
  
  void skipForward([Duration? duration]) {
    final skipDuration = duration ?? const Duration(seconds: 10);
    final currentPosition = _betterPlayerController.videoPlayerController?.value.position ?? Duration.zero;
    final newPosition = currentPosition + skipDuration;
    seekTo(newPosition);
  }
  
  void skipBackward([Duration? duration]) {
    final skipDuration = duration ?? const Duration(seconds: 10);
    final currentPosition = _betterPlayerController.videoPlayerController?.value.position ?? Duration.zero;
    final newPosition = currentPosition - skipDuration;
    seekTo(newPosition.isNegative ? Duration.zero : newPosition);
  }
  
  Future<void> takeScreenshot() async {
    try {
      final screenshot = await _betterPlayerController.takeScreenshot();
      _eventController.add(PlayerEvent(
        type: PlayerEventType.screenshot,
        timestamp: DateTime.now(),
        data: {'screenshot': screenshot},
      ));
      return screenshot;
    } catch (e) {
      _eventController.add(PlayerEvent(
        type: PlayerEventType.error,
        timestamp: DateTime.now(),
        data: {'error': 'Failed to take screenshot: $e'},
      ));
      rethrow;
    }
  }
  
  void startCasting(String deviceName) {
    _isCasting = true;
    _eventController.add(PlayerEvent(
      type: PlayerEventType.castStart,
      timestamp: DateTime.now(),
      data: {'device': deviceName},
    ));
  }
  
  void stopCasting() {
    _isCasting = false;
    _eventController.add(PlayerEvent(
      type: PlayerEventType.castStop,
      timestamp: DateTime.now(),
    ));
  }
  
  void dispose() {
    _statsTimer?.cancel();
    _statsController.close();
    _eventController.close();
  }
}

/// Player statistics and performance metrics
class PlayerStats {
  final double bitrate;
  final double bufferHealth;
  final int droppedFrames;
  final Duration currentTime;
  final Duration duration;
  final Size videoDimensions;
  final double downloadSpeed;
  final double fps;
  
  PlayerStats({
    required this.bitrate,
    required this.bufferHealth,
    required this.droppedFrames,
    required this.currentTime,
    required this.duration,
    required this.videoDimensions,
    required this.downloadSpeed,
    required this.fps,
  });
}

/// Player events for advanced monitoring
class PlayerEvent {
  final PlayerEventType type;
  final DateTime timestamp;
  final Map<String, dynamic>? data;
  
  PlayerEvent({
    required this.type,
    required this.timestamp,
    this.data,
  });
}

enum PlayerEventType {
  play,
  pause,
  seek,
  finished,
  error,
  bufferingStart,
  bufferingEnd,
  speedChange,
  volumeChange,
  muteToggle,
  pipEnter,
  pipExit,
  castStart,
  castStop,
  screenshot,
  other,
}