import 'dart:async';
import 'package:flutter/material.dart';
import 'package:rose_player/core/subtitle/subtitle_model.dart';
import 'package:rose_player/core/subtitle/subtitle_parser.dart';

/// Controller for managing subtitle playback
class SubtitleController extends ChangeNotifier {
  final List<SubtitleTrack> _tracks = [];
  SubtitleTrack? _currentTrack;
  SubtitleSettings _settings = const SubtitleSettings();
  Timer? _subtitleTimer;
  SubtitleCue? _currentCue;
  Duration _currentPosition = Duration.zero;
  bool _isPlaying = false;
  
  // Stream for real-time subtitle updates
  final StreamController<SubtitleCue?> _subtitleStream = StreamController.broadcast();
  
  /// Get all available subtitle tracks
  List<SubtitleTrack> get tracks => List.unmodifiable(_tracks);
  
  /// Get current subtitle track
  SubtitleTrack? get currentTrack => _currentTrack;
  
  /// Get current subtitle settings
  SubtitleSettings get settings => _settings;
  
  /// Get current subtitle cue
  SubtitleCue? get currentCue => _currentCue;
  
  /// Get current playback position
  Duration get currentPosition => _currentPosition;
  
  /// Check if subtitles are enabled
  bool get isEnabled => _settings.enabled;
  
  /// Check if currently playing
  bool get isPlaying => _isPlaying;
  
  /// Stream of subtitle updates
  Stream<SubtitleCue?> get subtitleStream => _subtitleStream.stream;

  /// Add a subtitle track
  void addTrack(SubtitleTrack track) {
    _tracks.add(track);
    
    // Auto-select default track or first track if auto-select is enabled
    if (track.isDefault || (_settings.autoSelectLanguage && _currentTrack == null)) {
      selectTrack(track.id);
    }
    
    notifyListeners();
  }

  /// Add multiple subtitle tracks
  void addTracks(List<SubtitleTrack> tracks) {
    for (final track in tracks) {
      addTrack(track);
    }
  }

  /// Remove a subtitle track
  void removeTrack(String trackId) {
    _tracks.removeWhere((track) => track.id == trackId);
    
    if (_currentTrack?.id == trackId) {
      _currentTrack = null;
      _currentCue = null;
      _subtitleStream.add(null);
    }
    
    notifyListeners();
  }

  /// Clear all subtitle tracks
  void clearTracks() {
    _tracks.clear();
    _currentTrack = null;
    _currentCue = null;
    _subtitleStream.add(null);
    notifyListeners();
  }

  /// Select a subtitle track
  void selectTrack(String? trackId) {
    if (trackId == null) {
      _currentTrack = null;
      _currentCue = null;
      _subtitleStream.add(null);
      notifyListeners();
      return;
    }

    final track = _tracks.firstWhere(
      (t) => t.id == trackId,
      orElse: () => throw Exception('Track not found: $trackId'),
    );

    _currentTrack = track;
    _updateCurrentCue();
    notifyListeners();
  }

  /// Enable/disable subtitles
  void setEnabled(bool enabled) {
    _settings = _settings.copyWith(enabled: enabled);
    
    if (!enabled) {
      _currentCue = null;
      _subtitleStream.add(null);
    } else {
      _updateCurrentCue();
    }
    
    notifyListeners();
  }

  /// Update subtitle settings
  void updateSettings(SubtitleSettings settings) {
    _settings = settings;
    notifyListeners();
  }

  /// Update current playback position
  void updatePosition(Duration position) {
    _currentPosition = position;
    _updateCurrentCue();
  }

  /// Start subtitle playback
  void play() {
    _isPlaying = true;
    _startSubtitleTimer();
  }

  /// Pause subtitle playback
  void pause() {
    _isPlaying = false;
    _stopSubtitleTimer();
  }

  /// Stop subtitle playback
  void stop() {
    _isPlaying = false;
    _currentPosition = Duration.zero;
    _currentCue = null;
    _stopSubtitleTimer();
    _subtitleStream.add(null);
    notifyListeners();
  }

  /// Seek to a specific position
  void seek(Duration position) {
    _currentPosition = position;
    _updateCurrentCue();
  }

  /// Load subtitle track from URL
  Future<void> loadSubtitleFromUrl({
    required String url,
    required String trackId,
    required String language,
    String? label,
    String? format,
    bool isDefault = false,
    bool isForced = false,
  }) async {
    try {
      // In a real implementation, you would download the subtitle file
      // For now, we'll simulate loading
      await Future.delayed(const Duration(milliseconds: 100));
      
      // This would be replaced with actual network call
      // final response = await http.get(Uri.parse(url));
      // final content = response.body;
      
      // For demonstration, create a sample subtitle track
      final sampleCues = [
        SubtitleCue(
          startTime: const Duration(seconds: 0),
          endTime: const Duration(seconds: 5),
          text: 'Sample subtitle 1',
        ),
        SubtitleCue(
          startTime: const Duration(seconds: 5),
          endTime: const Duration(seconds: 10),
          text: 'Sample subtitle 2',
        ),
      ];

      final track = SubtitleTrack(
        id: trackId,
        language: language,
        label: label ?? language,
        format: format ?? 'srt',
        isDefault: isDefault,
        isForced: isForced,
        sourceUrl: url,
        cues: sampleCues,
      );

      addTrack(track);
    } catch (e) {
      throw Exception('Failed to load subtitle from URL: $e');
    }
  }

  /// Load subtitle track from content
  void loadSubtitleFromContent({
    required String content,
    required String trackId,
    required String language,
    String? label,
    required String format,
    bool isDefault = false,
    bool isForced = false,
  }) {
    try {
      final cues = SubtitleParser.parse(content: content, format: format);
      
      final track = SubtitleTrack(
        id: trackId,
        language: language,
        label: label ?? language,
        format: format,
        isDefault: isDefault,
        isForced: isForced,
        cues: cues,
      );

      addTrack(track);
    } catch (e) {
      throw Exception('Failed to load subtitle from content: $e');
    }
  }

  /// Auto-select subtitle track based on language preferences
  void autoSelectTrack() {
    if (!_settings.autoSelectLanguage || _tracks.isEmpty) return;

    // Try to find track matching preferred languages
    for (final language in _settings.preferredLanguages) {
      final matchingTrack = _tracks.firstWhere(
        (track) => track.language == language,
        orElse: () => _tracks.first,
      );
      
      if (matchingTrack.language == language) {
        selectTrack(matchingTrack.id);
        return;
      }
    }

    // Fallback to first track
    selectTrack(_tracks.first.id);
  }

  /// Get subtitle track by language
  SubtitleTrack? getTrackByLanguage(String language) {
    try {
      return _tracks.firstWhere((track) => track.language == language);
    } catch (e) {
      return null;
    }
  }

  /// Get available languages
  List<String> get availableLanguages {
    return _tracks.map((track) => track.language).toSet().toList();
  }

  /// Update current subtitle cue based on position
  void _updateCurrentCue() {
    if (!_settings.enabled || _currentTrack == null) {
      if (_currentCue != null) {
        _currentCue = null;
        _subtitleStream.add(null);
      }
      return;
    }

    final newCue = _currentTrack!.getActiveCueAt(_currentPosition);
    
    if (newCue != _currentCue) {
      _currentCue = newCue;
      _subtitleStream.add(newCue);
      notifyListeners();
    }
  }

  /// Start subtitle timer for real-time updates
  void _startSubtitleTimer() {
    _stopSubtitleTimer();
    
    if (!_settings.enabled || _currentTrack == null) return;

    // Update every 100ms for smooth subtitle display
    _subtitleTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (_isPlaying) {
        // In a real implementation, this would be synchronized with the video player
        // For now, we'll just update the current cue
        _updateCurrentCue();
      }
    });
  }

  /// Stop subtitle timer
  void _stopSubtitleTimer() {
    _subtitleTimer?.cancel();
    _subtitleTimer = null;
  }

  /// Dispose resources
  @override
  void dispose() {
    _stopSubtitleTimer();
    _subtitleStream.close();
    super.dispose();
  }
}

/// Extension for subtitle controller with additional utilities
extension SubtitleControllerExtension on SubtitleController {
  /// Get current subtitle text
  String? get currentSubtitleText => currentCue?.text;

  /// Check if there are any subtitle tracks available
  bool get hasSubtitles => tracks.isNotEmpty;

  /// Get the number of subtitle tracks
  int get subtitleTrackCount => tracks.length;

  /// Check if a specific language is available
  bool hasLanguage(String language) {
    return getTrackByLanguage(language) != null;
  }

  /// Export current subtitle track to SRT format
  String? exportToSRT() {
    if (currentTrack == null) return null;
    return SubtitleParser.toSRT(currentTrack!.cues);
  }

  /// Export current subtitle track to VTT format
  String? exportToVTT() {
    if (currentTrack == null) return null;
    return SubtitleParser.toVTT(currentTrack!.cues);
  }
}