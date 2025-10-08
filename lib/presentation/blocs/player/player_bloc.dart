import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

part 'player_event.dart';
part 'player_state.dart';

class PlayerBloc extends Bloc<PlayerEvent, PlayerState> {
  PlayerBloc() : super(PlayerInitial()) {
    on<PlayerStarted>(_onPlayerStarted);
    on<PlayerPaused>(_onPlayerPaused);
    on<PlayerResumed>(_onPlayerResumed);
    on<PlayerStopped>(_onPlayerStopped);
    on<PlayerFinished>(_onPlayerFinished);
    on<PlayerErrorOccurred>(_onPlayerErrorOccurred);
    on<PlayerSeeked>(_onPlayerSeeked);
    on<PlayerQualityChanged>(_onPlayerQualityChanged);
  }

  void _onPlayerStarted(
    PlayerStarted event,
    Emitter<PlayerState> emit,
  ) {
    emit(PlayerPlaying(
      mediaUrl: event.mediaUrl,
      mediaTitle: event.mediaTitle,
      mediaType: event.mediaType,
      currentPosition: Duration.zero,
      totalDuration: Duration.zero,
      isBuffering: false,
    ));
  }

  void _onPlayerPaused(
    PlayerPaused event,
    Emitter<PlayerState> emit,
  ) {
    if (state is PlayerPlaying) {
      final currentState = state as PlayerPlaying;
      emit(PlayerPausedState(
        mediaUrl: currentState.mediaUrl,
        mediaTitle: currentState.mediaTitle,
        mediaType: currentState.mediaType,
        currentPosition: currentState.currentPosition,
        totalDuration: currentState.totalDuration,
      ));
    }
  }

  void _onPlayerResumed(
    PlayerResumed event,
    Emitter<PlayerState> emit,
  ) {
    if (state is PlayerPausedState) {
      final currentState = state as PlayerPausedState;
      emit(PlayerPlaying(
        mediaUrl: currentState.mediaUrl,
        mediaTitle: currentState.mediaTitle,
        mediaType: currentState.mediaType,
        currentPosition: currentState.currentPosition,
        totalDuration: currentState.totalDuration,
        isBuffering: false,
      ));
    }
  }

  void _onPlayerStopped(
    PlayerStopped event,
    Emitter<PlayerState> emit,
  ) {
    emit(PlayerInitial());
  }

  void _onPlayerFinished(
    PlayerFinished event,
    Emitter<PlayerState> emit,
  ) {
    if (state is PlayerPlaying) {
      final currentState = state as PlayerPlaying;
      emit(PlayerFinishedState(
        mediaUrl: currentState.mediaUrl,
        mediaTitle: currentState.mediaTitle,
        mediaType: currentState.mediaType,
        totalDuration: currentState.totalDuration,
      ));
    }
  }

  void _onPlayerErrorOccurred(
    PlayerErrorOccurred event,
    Emitter<PlayerState> emit,
  ) {
    emit(PlayerError(message: event.message));
  }

  void _onPlayerSeeked(
    PlayerSeeked event,
    Emitter<PlayerState> emit,
  ) {
    if (state is PlayerPlaying) {
      final currentState = state as PlayerPlaying;
      emit(PlayerPlaying(
        mediaUrl: currentState.mediaUrl,
        mediaTitle: currentState.mediaTitle,
        mediaType: currentState.mediaType,
        currentPosition: event.position,
        totalDuration: currentState.totalDuration,
        isBuffering: false,
      ));
    }
  }

  void _onPlayerQualityChanged(
    PlayerQualityChanged event,
    Emitter<PlayerState> emit,
  ) {
    if (state is PlayerPlaying) {
      final currentState = state as PlayerPlaying;
      emit(PlayerPlaying(
        mediaUrl: currentState.mediaUrl,
        mediaTitle: currentState.mediaTitle,
        mediaType: currentState.mediaType,
        currentPosition: currentState.currentPosition,
        totalDuration: currentState.totalDuration,
        isBuffering: false,
        quality: event.quality,
      ));
    }
  }
}