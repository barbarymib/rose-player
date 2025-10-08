import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:rose_player/core/playlist/playlist_manager.dart';
import 'package:rose_player/data/models/channel_model.dart';
import 'package:rose_player/data/models/movie_model.dart';
import 'package:rose_player/data/models/series_model.dart';

part 'playlist_event.dart';
part 'playlist_state.dart';

class PlaylistBloc extends Bloc<PlaylistEvent, PlaylistState> {
  final PlaylistManager playlistManager;

  PlaylistBloc({
    required this.playlistManager,
  }) : super(PlaylistInitial()) {
    on<PlaylistsLoaded>(_onPlaylistsLoaded);
    on<PlaylistAdded>(_onPlaylistAdded);
    on<PlaylistUpdated>(_onPlaylistUpdated);
    on<PlaylistDeleted>(_onPlaylistDeleted);
    on<PlaylistSelected>(_onPlaylistSelected);
    on<PlaylistItemsLoaded>(_onPlaylistItemsLoaded);
    on<PlaylistItemAdded>(_onPlaylistItemAdded);
    on<PlaylistItemRemoved>(_onPlaylistItemRemoved);
    on<PlaylistCleared>(_onPlaylistCleared);
    on<PlaylistRefreshed>(_onPlaylistRefreshed);
  }

  Future<void> _onPlaylistsLoaded(
    PlaylistsLoaded event,
    Emitter<PlaylistState> emit,
  ) async {
    emit(PlaylistLoading());
    try {
      final playlists = await playlistManager.getPlaylists();
      emit(PlaylistsLoadedState(playlists));
    } catch (e) {
      emit(PlaylistError(e.toString()));
    }
  }

  Future<void> _onPlaylistAdded(
    PlaylistAdded event,
    Emitter<PlaylistState> emit,
  ) async {
    emit(PlaylistLoading());
    try {
      await playlistManager.addPlaylist(event.name, event.url);
      final playlists = await playlistManager.getPlaylists();
      emit(PlaylistsLoadedState(playlists));
    } catch (e) {
      emit(PlaylistError(e.toString()));
    }
  }

  Future<void> _onPlaylistUpdated(
    PlaylistUpdated event,
    Emitter<PlaylistState> emit,
  ) async {
    emit(PlaylistLoading());
    try {
      await playlistManager.updatePlaylist(event.playlistId, event.name, event.url);
      final playlists = await playlistManager.getPlaylists();
      emit(PlaylistsLoadedState(playlists));
    } catch (e) {
      emit(PlaylistError(e.toString()));
    }
  }

  Future<void> _onPlaylistDeleted(
    PlaylistDeleted event,
    Emitter<PlaylistState> emit,
  ) async {
    emit(PlaylistLoading());
    try {
      await playlistManager.deletePlaylist(event.playlistId);
      final playlists = await playlistManager.getPlaylists();
      emit(PlaylistsLoadedState(playlists));
    } catch (e) {
      emit(PlaylistError(e.toString()));
    }
  }

  Future<void> _onPlaylistSelected(
    PlaylistSelected event,
    Emitter<PlaylistState> emit,
  ) async {
    emit(PlaylistLoading());
    try {
      await playlistManager.setActivePlaylist(event.playlistId);
      final items = await playlistManager.getPlaylistItems(event.playlistId);
      emit(PlaylistItemsLoadedState(items));
    } catch (e) {
      emit(PlaylistError(e.toString()));
    }
  }

  Future<void> _onPlaylistItemsLoaded(
    PlaylistItemsLoaded event,
    Emitter<PlaylistState> emit,
  ) async {
    emit(PlaylistLoading());
    try {
      final items = await playlistManager.getPlaylistItems(event.playlistId);
      emit(PlaylistItemsLoadedState(items));
    } catch (e) {
      emit(PlaylistError(e.toString()));
    }
  }

  Future<void> _onPlaylistItemAdded(
    PlaylistItemAdded event,
    Emitter<PlaylistState> emit,
  ) async {
    emit(PlaylistLoading());
    try {
      await playlistManager.addItemToPlaylist(event.playlistId, event.item);
      final items = await playlistManager.getPlaylistItems(event.playlistId);
      emit(PlaylistItemsLoadedState(items));
    } catch (e) {
      emit(PlaylistError(e.toString()));
    }
  }

  Future<void> _onPlaylistItemRemoved(
    PlaylistItemRemoved event,
    Emitter<PlaylistState> emit,
  ) async {
    emit(PlaylistLoading());
    try {
      await playlistManager.removeItemFromPlaylist(event.playlistId, event.itemId);
      final items = await playlistManager.getPlaylistItems(event.playlistId);
      emit(PlaylistItemsLoadedState(items));
    } catch (e) {
      emit(PlaylistError(e.toString()));
    }
  }

  Future<void> _onPlaylistCleared(
    PlaylistCleared event,
    Emitter<PlaylistState> emit,
  ) async {
    emit(PlaylistLoading());
    try {
      await playlistManager.clearPlaylist(event.playlistId);
      final items = await playlistManager.getPlaylistItems(event.playlistId);
      emit(PlaylistItemsLoadedState(items));
    } catch (e) {
      emit(PlaylistError(e.toString()));
    }
  }

  Future<void> _onPlaylistRefreshed(
    PlaylistRefreshed event,
    Emitter<PlaylistState> emit,
  ) async {
    emit(PlaylistLoading());
    try {
      await playlistManager.refreshPlaylist(event.playlistId);
      final items = await playlistManager.getPlaylistItems(event.playlistId);
      emit(PlaylistItemsLoadedState(items));
    } catch (e) {
      emit(PlaylistError(e.toString()));
    }
  }
}