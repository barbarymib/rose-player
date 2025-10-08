import 'package:equatable/equatable.dart';

abstract class PlayerEvent extends Equatable {
  const PlayerEvent();

  @override
  List<Object?> get props => [];
}

class PlayerStarted extends PlayerEvent {
  final String mediaUrl;
  final String mediaTitle;
  final String mediaType;

  const PlayerStarted({
    required this.mediaUrl,
    required this.mediaTitle,
    required this.mediaType,
  });

  @override
  List<Object?> get props => [mediaUrl, mediaTitle, mediaType];
}

class PlayerPaused extends PlayerEvent {
  const PlayerPaused();
}

class PlayerResumed extends PlayerEvent {
  const PlayerResumed();
}

class PlayerStopped extends PlayerEvent {
  const PlayerStopped();
}

class PlayerFinished extends PlayerEvent {
  const PlayerFinished();
}

class PlayerErrorOccurred extends PlayerEvent {
  final String message;

  const PlayerErrorOccurred({required this.message});

  @override
  List<Object?> get props => [message];
}

class PlayerSeeked extends PlayerEvent {
  final Duration position;

  const PlayerSeeked({required this.position});

  @override
  List<Object?> get props => [position];
}

class PlayerQualityChanged extends PlayerEvent {
  final String quality;

  const PlayerQualityChanged({required this.quality});

  @override
  List<Object?> get props => [quality];
}