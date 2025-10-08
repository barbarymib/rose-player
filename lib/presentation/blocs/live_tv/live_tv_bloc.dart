import 'dart:async';
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:rose_player/domain/entities/media_entities.dart';
import 'package:rose_player/domain/repositories/playlist_repository.dart';
import 'package:rose_player/domain/usecases/playlist_usecases.dart';

part 'live_tv_event.dart';
part 'live_tv_state.dart';

class LiveTvBloc extends Bloc<LiveTvEvent, LiveTvState> {
  final PlaylistRepository playlistRepository;
  final GetChannels getChannels;
  
  List<Channel> _allChannels = [];
  
  LiveTvBloc({
    required this.playlistRepository,
    required this.getChannels,
  }) : super(LiveTvInitial()) {
    on<LoadChannels>(_onLoadChannels);
    on<SearchChannels>(_onSearchChannels);
    on<RefreshChannels>(_onRefreshChannels);
    on<FilterChannelsByCategory>(_onFilterChannelsByCategory);
    on<LoadChannelEPG>(_onLoadChannelEPG);
    on<ToggleChannelFavorite>(_onToggleChannelFavorite);
  }

  Future<void> _onLoadChannels(
    LoadChannels event,
    Emitter<LiveTvState> emit,
  ) async {
    emit(LiveTvLoading());
    
    try {
      final result = await getChannels();
      
      result.fold(
        (failure) {
          emit(LiveTvError(failure.message));
        },
        (channels) {
          _allChannels = channels;
          emit(LiveTvLoaded(channels));
        },
      );
    } catch (e) {
      emit(LiveTvError('Failed to load channels: $e'));
    }
  }

  void _onSearchChannels(
    SearchChannels event,
    Emitter<LiveTvState> emit,
  ) {
    if (state is! LiveTvLoaded) return;
    
    final currentState = state as LiveTvLoaded;
    
    if (event.query.isEmpty) {
      emit(LiveTvLoaded(_allChannels));
      return;
    }
    
    final filteredChannels = _allChannels.where((channel) {
      final query = event.query.toLowerCase();
      return channel.name.toLowerCase().contains(query) ||
             (channel.groupTitle?.toLowerCase().contains(query) ?? false);
    }).toList();
    
    emit(LiveTvLoaded(filteredChannels));
  }

  Future<void> _onRefreshChannels(
    RefreshChannels event,
    Emitter<LiveTvState> emit,
  ) async {
    await _onLoadChannels(LoadChannels(), emit);
  }

  void _onFilterChannelsByCategory(
    FilterChannelsByCategory event,
    Emitter<LiveTvState> emit,
  ) {
    if (state is! LiveTvLoaded) return;
    
    if (event.category == 'All') {
      emit(LiveTvLoaded(_allChannels));
      return;
    }
    
    final filteredChannels = _allChannels.where((channel) {
      return channel.groupTitle?.toLowerCase().contains(event.category.toLowerCase()) ?? false;
    }).toList();
    
    emit(LiveTvLoaded(filteredChannels));
  }

  Future<void> _onLoadChannelEPG(
    LoadChannelEPG event,
    Emitter<LiveTvState> emit,
  ) async {
    try {
      final result = await playlistRepository.getChannelEPG(event.channelId);
      
      result.fold(
        (failure) {
          // Don't emit error state for EPG loading failure
          // Just continue with current state
        },
        (epgPrograms) {
          // Update the channel with EPG data
          if (state is LiveTvLoaded) {
            final currentState = state as LiveTvLoaded;
            final updatedChannels = currentState.channels.map((channel) {
              if (channel.id == event.channelId) {
                return channel.copyWith(epgData: epgPrograms);
              }
              return channel;
            }).toList();
            
            emit(LiveTvLoaded(updatedChannels));
          }
        },
      );
    } catch (e) {
      // Silently handle EPG loading errors
    }
  }

  Future<void> _onToggleChannelFavorite(
    ToggleChannelFavorite event,
    Emitter<LiveTvState> emit,
  ) async {
    try {
      final result = await playlistRepository.toggleFavorite(
        event.channelId,
        event.isFavorite,
      );
      
      result.fold(
        (failure) {
          // Don't emit error state for favorite toggle failure
        },
        (_) {
          // Update the channel's favorite status
          if (state is LiveTvLoaded) {
            final currentState = state as LiveTvLoaded;
            final updatedChannels = currentState.channels.map((channel) {
              if (channel.id == event.channelId) {
                return channel.copyWith(isFavorite: event.isFavorite);
              }
              return channel;
            }).toList();
            
            emit(LiveTvLoaded(updatedChannels));
          }
        },
      );
    } catch (e) {
      // Silently handle favorite toggle errors
    }
  }
}