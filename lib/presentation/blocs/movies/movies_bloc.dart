import 'dart:async';
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:rose_player/domain/entities/media_entities.dart';
import 'package:rose_player/domain/repositories/playlist_repository.dart';
import 'package:rose_player/domain/usecases/playlist_usecases.dart';

part 'movies_event.dart';
part 'movies_state.dart';

class MoviesBloc extends Bloc<MoviesEvent, MoviesState> {
  final PlaylistRepository playlistRepository;
  final GetMovies getMovies;
  
  List<Movie> _allMovies = [];
  
  MoviesBloc({
    required this.playlistRepository,
    required this.getMovies,
  }) : super(MoviesInitial()) {
    on<LoadMovies>(_onLoadMovies);
    on<SearchMovies>(_onSearchMovies);
    on<RefreshMovies>(_onRefreshMovies);
    on<FilterMovies>(_onFilterMovies);
    on<ToggleMovieFavorite>(_onToggleMovieFavorite);
  }

  Future<void> _onLoadMovies(
    LoadMovies event,
    Emitter<MoviesState> emit,
  ) async {
    emit(MoviesLoading());
    
    try {
      final result = await getMovies();
      
      result.fold(
        (failure) {
          emit(MoviesError(failure.message));
        },
        (movies) {
          _allMovies = movies;
          emit(MoviesLoaded(movies));
        },
      );
    } catch (e) {
      emit(MoviesError('Failed to load movies: $e'));
    }
  }

  void _onSearchMovies(
    SearchMovies event,
    Emitter<MoviesState> emit,
  ) {
    if (state is! MoviesLoaded) return;
    
    if (event.query.isEmpty) {
      emit(MoviesLoaded(_allMovies));
      return;
    }
    
    final filteredMovies = _allMovies.where((movie) {
      final query = event.query.toLowerCase();
      return movie.title.toLowerCase().contains(query) ||
             (movie.genre?.toLowerCase().contains(query) ?? false) ||
             (movie.description?.toLowerCase().contains(query) ?? false);
    }).toList();
    
    emit(MoviesLoaded(filteredMovies));
  }

  Future<void> _onRefreshMovies(
    RefreshMovies event,
    Emitter<MoviesState> emit,
  ) async {
    await _onLoadMovies(LoadMovies(), emit);
  }

  void _onFilterMovies(
    FilterMovies event,
    Emitter<MoviesState> emit,
  ) {
    if (state is! MoviesLoaded) return;
    
    var filteredMovies = _allMovies;
    
    // Filter by genre
    if (event.genre != 'All' && event.genre.isNotEmpty) {
      filteredMovies = filteredMovies.where((movie) {
        return movie.genre?.toLowerCase().contains(event.genre.toLowerCase()) ?? false;
      }).toList();
    }
    
    // Filter by year
    if (event.year != 'All' && event.year.isNotEmpty) {
      filteredMovies = filteredMovies.where((movie) {
        return movie.year?.toString() == event.year;
      }).toList();
    }
    
    emit(MoviesLoaded(filteredMovies));
  }

  Future<void> _onToggleMovieFavorite(
    ToggleMovieFavorite event,
    Emitter<MoviesState> emit,
  ) async {
    try {
      final result = await playlistRepository.toggleFavorite(
        event.movieId,
        event.isFavorite,
      );
      
      result.fold(
        (failure) {
          // Don't emit error state for favorite toggle failure
        },
        (_) {
          // Update the movie's favorite status
          if (state is MoviesLoaded) {
            final currentState = state as MoviesLoaded;
            final updatedMovies = currentState.movies.map((movie) {
              if (movie.id == event.movieId) {
                return movie.copyWith(isFavorite: event.isFavorite);
              }
              return movie;
            }).toList();
            
            emit(MoviesLoaded(updatedMovies));
          }
        },
      );
    } catch (e) {
      // Silently handle favorite toggle errors
    }
  }
}