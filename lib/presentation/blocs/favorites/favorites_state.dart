part of 'favorites_bloc.dart';

abstract class FavoritesState extends Equatable {
  const FavoritesState();

  @override
  List<Object> get props => [];
}

class FavoritesInitial extends FavoritesState {
  const FavoritesInitial();
}

class FavoritesLoading extends FavoritesState {
  const FavoritesLoading();
}

class FavoritesLoaded extends FavoritesState {
  final List<Channel> channels;
  final List<Movie> movies;
  final List<Series> series;
  final String? searchQuery;
  final String? filterType;

  const FavoritesLoaded({
    required this.channels,
    required this.movies,
    required this.series,
    this.searchQuery,
    this.filterType,
  });

  int get totalFavorites => channels.length + movies.length + series.length;
  bool get hasSearch => searchQuery != null && searchQuery!.isNotEmpty;
  bool get hasFilter => filterType != null && filterType != 'all';

  @override
  List<Object> get props => [
        channels,
        movies,
        series,
        searchQuery ?? '',
        filterType ?? '',
      ];
}

class FavoritesError extends FavoritesState {
  final String message;

  const FavoritesError({
    required this.message,
  });

  @override
  List<Object> get props => [message];
}