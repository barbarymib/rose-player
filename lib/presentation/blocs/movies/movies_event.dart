part of 'movies_bloc.dart';

abstract class MoviesEvent extends Equatable {
  const MoviesEvent();

  @override
  List<Object> get props => [];
}

class LoadMovies extends MoviesEvent {
  const LoadMovies();
}

class SearchMovies extends MoviesEvent {
  final String query;
  
  const SearchMovies(this.query);
  
  @override
  List<Object> get props => [query];
}

class RefreshMovies extends MoviesEvent {
  const RefreshMovies();
}

class FilterMovies extends MoviesEvent {
  final String genre;
  final String year;
  
  const FilterMovies({
    required this.genre,
    required this.year,
  });
  
  @override
  List<Object> get props => [genre, year];
}

class ToggleMovieFavorite extends MoviesEvent {
  final String movieId;
  final bool isFavorite;
  
  const ToggleMovieFavorite({
    required this.movieId,
    required this.isFavorite,
  });
  
  @override
  List<Object> get props => [movieId, isFavorite];
}