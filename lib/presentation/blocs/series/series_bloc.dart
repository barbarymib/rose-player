import 'dart:async';
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:rose_player/domain/entities/media_entities.dart';
import 'package:rose_player/domain/repositories/playlist_repository.dart';
import 'package:rose_player/domain/usecases/playlist_usecases.dart';

part 'series_event.dart';
part 'series_state.dart';

class SeriesBloc extends Bloc<SeriesEvent, SeriesState> {
  final PlaylistRepository playlistRepository;
  final GetSeries getSeries;
  final GetSeriesDetails getSeriesDetails;
  
  List<Series> _allSeries = [];
  
  SeriesBloc({
    required this.playlistRepository,
    required this.getSeries,
    required this.getSeriesDetails,
  }) : super(SeriesInitial()) {
    on<LoadSeries>(_onLoadSeries);
    on<SearchSeries>(_onSearchSeries);
    on<RefreshSeries>(_onRefreshSeries);
    on<FilterSeriesByGenre>(_onFilterSeriesByGenre);
    on<LoadSeriesDetails>(_onLoadSeriesDetails);
    on<ToggleSeriesFavorite>(_onToggleSeriesFavorite);
  }

  Future<void> _onLoadSeries(
    LoadSeries event,
    Emitter<SeriesState> emit,
  ) async {
    emit(SeriesLoading());
    
    try {
      final result = await getSeries();
      
      result.fold(
        (failure) {
          emit(SeriesError(failure.message));
        },
        (series) {
          _allSeries = series;
          emit(SeriesLoaded(series));
        },
      );
    } catch (e) {
      emit(SeriesError('Failed to load series: $e'));
    }
  }

  void _onSearchSeries(
    SearchSeries event,
    Emitter<SeriesState> emit,
  ) {
    if (state is! SeriesLoaded) return;
    
    if (event.query.isEmpty) {
      emit(SeriesLoaded(_allSeries));
      return;
    }
    
    final filteredSeries = _allSeries.where((series) {
      final query = event.query.toLowerCase();
      return series.title.toLowerCase().contains(query) ||
             (series.genre?.toLowerCase().contains(query) ?? false) ||
             (series.description?.toLowerCase().contains(query) ?? false);
    }).toList();
    
    emit(SeriesLoaded(filteredSeries));
  }

  Future<void> _onRefreshSeries(
    RefreshSeries event,
    Emitter<SeriesState> emit,
  ) async {
    await _onLoadSeries(LoadSeries(), emit);
  }

  void _onFilterSeriesByGenre(
    FilterSeriesByGenre event,
    Emitter<SeriesState> emit,
  ) {
    if (state is! SeriesLoaded) return;
    
    if (event.genre == 'All') {
      emit(SeriesLoaded(_allSeries));
      return;
    }
    
    final filteredSeries = _allSeries.where((series) {
      return series.genre?.toLowerCase().contains(event.genre.toLowerCase()) ?? false;
    }).toList();
    
    emit(SeriesLoaded(filteredSeries));
  }

  Future<void> _onLoadSeriesDetails(
    LoadSeriesDetails event,
    Emitter<SeriesState> emit,
  ) async {
    try {
      final result = await getSeriesDetails(event.seriesId);
      
      result.fold(
        (failure) {
          // Don't emit error state for details loading failure
        },
        (seriesWithDetails) {
          // Update the series with detailed information
          if (state is SeriesLoaded) {
            final currentState = state as SeriesLoaded;
            final updatedSeries = currentState.series.map((series) {
              if (series.id == event.seriesId) {
                return seriesWithDetails;
              }
              return series;
            }).toList();
            
            emit(SeriesLoaded(updatedSeries));
          }
        },
      );
    } catch (e) {
      // Silently handle series details loading errors
    }
  }

  Future<void> _onToggleSeriesFavorite(
    ToggleSeriesFavorite event,
    Emitter<SeriesState> emit,
  ) async {
    try {
      final result = await playlistRepository.toggleFavorite(
        event.seriesId,
        event.isFavorite,
      );
      
      result.fold(
        (failure) {
          // Don't emit error state for favorite toggle failure
        },
        (_) {
          // Update the series' favorite status
          if (state is SeriesLoaded) {
            final currentState = state as SeriesLoaded;
            final updatedSeries = currentState.series.map((series) {
              if (series.id == event.seriesId) {
                return series.copyWith(isFavorite: event.isFavorite);
              }
              return series;
            }).toList();
            
            emit(SeriesLoaded(updatedSeries));
          }
        },
      );
    } catch (e) {
      // Silently handle favorite toggle errors
    }
  }
}