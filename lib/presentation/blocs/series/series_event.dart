part of 'series_bloc.dart';

abstract class SeriesEvent extends Equatable {
  const SeriesEvent();

  @override
  List<Object> get props => [];
}

class LoadSeries extends SeriesEvent {
  const LoadSeries();
}

class SearchSeries extends SeriesEvent {
  final String query;
  
  const SearchSeries(this.query);
  
  @override
  List<Object> get props => [query];
}

class RefreshSeries extends SeriesEvent {
  const RefreshSeries();
}

class FilterSeriesByGenre extends SeriesEvent {
  final String genre;
  
  const FilterSeriesByGenre(this.genre);
  
  @override
  List<Object> get props => [genre];
}

class LoadSeriesDetails extends SeriesEvent {
  final String seriesId;
  
  const LoadSeriesDetails(this.seriesId);
  
  @override
  List<Object> get props => [seriesId];
}

class ToggleSeriesFavorite extends SeriesEvent {
  final String seriesId;
  final bool isFavorite;
  
  const ToggleSeriesFavorite({
    required this.seriesId,
    required this.isFavorite,
  });
  
  @override
  List<Object> get props => [seriesId, isFavorite];
}