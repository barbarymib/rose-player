import 'package:equatable/equatable.dart';

abstract class PlayerState extends Equatable {
  const PlayerState();

  @override
  List<Object?> get props => [];
}

class PlayerInitial extends PlayerState {
  const PlayerInitial();
}

class PlayerPlaying extends PlayerState {
  final String mediaUrl;
  final String mediaTitle;
  final String mediaType;
  final Duration currentPosition;
  final Duration totalDuration;
  final bool isBuffering;
  final String? quality;

  const PlayerPlaying({
    required this.mediaUrl,
    required this.mediaTitle,
    required this.mediaType,
    required this.currentPosition,
    required this.totalDuration,
    this.isBuffering = false,
    this.quality,
  });

  @override
  List<Object?> get props => [
        mediaUrl,
        mediaTitle,
        mediaType,
        currentPosition,
        totalDuration,
        isBuffering,
        quality,
      ];
}

class PlayerPausedState extends PlayerState {
  final String mediaUrl;
  final String mediaTitle;
  final String mediaType;
  final Duration currentPosition;
  final Duration totalDuration;

  const PlayerPausedState({
    required this.mediaUrl,
    required this.mediaTitle,
    required this.mediaType,
    required this.currentPosition,
    required this.totalDuration,
  });

  @override
  List<Object?> get props => [
        mediaUrl,
        mediaTitle,
        mediaType,
        currentPosition,
        totalDuration,
      ];
}

class PlayerFinishedState extends PlayerState {
  final String mediaUrl;
  final String mediaTitle;
  final String mediaType;
  final Duration totalDuration;

  const PlayerFinishedState({
    required this.mediaUrl,
    required this.mediaTitle,
    required this.mediaType,
    required this.totalDuration,
  });

  @override
  List<Object?> get props => [
        mediaUrl,
        mediaTitle,
        mediaType,
        totalDuration,
      ];
}

class PlayerError extends PlayerState {
  final String message;

  const PlayerError({required this.message});

  @override
  List<Object?> get props => [message];
}