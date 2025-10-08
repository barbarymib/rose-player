import 'dart:async';
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:rose_player/domain/entities/channel.dart';
import 'package:rose_player/domain/entities/movie.dart';
import 'package:rose_player/domain/entities/series.dart';
import 'package:rose_player/domain/repositories/favorites_repository.dart';

part 'favorites_event.dart';
part 'favorites_state.dart';

class FavoritesBloc extends Bloc<FavoritesEvent, FavoritesState> {
  final FavoritesRepository favoritesRepository;

  FavoritesBloc({
    required this.favoritesRepository,
  }) : super(FavoritesInitial()) {
    on<LoadFavorites>(_onLoadFavorites);
    on<ToggleChannelFavorite>(_onToggleChannelFavorite);
    on<ToggleMovieFavorite>(_onToggleMovieFavorite);
    on<ToggleSeriesFavorite>(_onToggleSeriesFavorite);
    on<RemoveFavorite>(_onRemoveFavorite);
    on<ClearFavorites>(_onClearFavorites);
    on<SearchFavorites>(_onSearchFavorites);
    on<FilterFavoritesByType>(_onFilterFavoritesByType);
  }

  Future<void> _onLoadFavorites(
    LoadFavorites event,
    Emitter<FavoritesState> emit,
  ) async {
    emit(FavoritesLoading());
    
    try {
      final channels = await favoritesRepository.getFavoriteChannels();
      final movies = await favoritesRepository.getFavoriteMovies();
      final series = await favoritesRepository.getFavoriteSeries();
      
      emit(FavoritesLoaded(
        channels: channels,
        movies: movies,
        series: series,
      ));
    } catch (e) {
      emit(FavoritesError(message: 'Failed to load favorites: ${e.toString()}'));
    }
  }

  Future<void> _onToggleChannelFavorite(
    ToggleChannelFavorite event,
    Emitter<FavoritesState> emit,
  ) async {
    try {
      await favoritesRepository.toggleChannelFavorite(event.channel);
      add(LoadFavorites());
    } catch (e) {
      emit(FavoritesError(message: 'Failed to toggle channel favorite: ${e.toString()}'));
    }
  }

  Future<void> _onToggleMovieFavorite(
    ToggleMovieFavorite event,
    Emitter<FavoritesState> emit,
  ) async {
    try {
      await favoritesRepository.toggleMovieFavorite(event.movie);
      add(LoadFavorites());
    } catch (e) {
      emit(FavoritesError(message: 'Failed to toggle movie favorite: ${e.toString()}'));
    }
  }

  Future<void> _onToggleSeriesFavorite(
    ToggleSeriesFavorite event,
    Emitter<FavoritesState> emit,
  ) async {
    try {
      await favoritesRepository.toggleSeriesFavorite(event.series);
      add(LoadFavorites());
    } catch (e) {
      emit(FavoritesError(message: 'Failed to toggle series favorite: ${e.toString()}'));
    }
  }

  Future<void> _onRemoveFavorite(
    RemoveFavorite event,
    Emitter<FavoritesState> emit,
  ) async {
    try {
      switch (event.type) {
        case 'channel':
          await favoritesRepository.removeChannelFavorite(event.id);
          break;
        case 'movie':
          await favoritesRepository.removeMovieFavorite(event.id);
          break;
        case 'series':
          await favoritesRepository.removeSeriesFavorite(event.id);
          break;
      }
      add(LoadFavorites());
    } catch (e) {
      emit(FavoritesError(message: 'Failed to remove favorite: ${e.toString()}'));
    }
  }

  Future<void> _onClearFavorites(
    ClearFavorites event,
    Emitter<FavoritesState> emit,
  ) async {
    try {
      await favoritesRepository.clearAllFavorites();
      add(LoadFavorites());
    } catch (e) {
      emit(FavoritesError(message: 'Failed to clear favorites: ${e.toString()}'));
    }
  }

  Future<void> _onSearchFavorites(
    SearchFavorites event,
    Emitter<FavoritesState> emit,
  ) async {
    if (state is FavoritesLoaded) {
      final currentState = state as FavoritesLoaded;
      
      final filteredChannels = currentState.channels
          .where((channel) => channel.name.toLowerCase().contains(event.query.toLowerCase()))
          .toList();
      
      final filteredMovies = currentState.movies
          .where((movie) => movie.title.toLowerCase().contains(event.query.toLowerCase()))
          .toList();
      
      final filteredSeries = currentState.series
          .where((series) => series.name.toLowerCase().contains(event.query.toLowerCase()))
          .toList();
      
      emit(FavoritesLoaded(
        channels: filteredChannels,
        movies: filteredMovies,
        series: filteredSeries,
        searchQuery: event.query,
      ));
    }
  }

  Future<void> _onFilterFavoritesByType(
    FilterFavoritesByType event,
    Emitter<FavoritesState> emit,
  ) async {
    if (state is FavoritesLoaded) {
      final currentState = state as FavoritesLoaded;
      
      emit(FavoritesLoaded(
        channels: event.type == 'all' || event.type == 'channel' ? currentState.channels : [],
        movies: event.type == 'all' || event.type == 'movie' ? currentState.movies : [],
        series: event.type == 'all' || event.type == 'series' ? currentState.series : [],
        filterType: event.type,
      ));
    }
  }
}