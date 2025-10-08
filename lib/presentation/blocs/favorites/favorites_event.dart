part of 'favorites_bloc.dart';

abstract class FavoritesEvent extends Equatable {
  const FavoritesEvent();

  @override
  List<Object> get props => [];
}

class LoadFavorites extends FavoritesEvent {
  const LoadFavorites();
}

class ToggleChannelFavorite extends FavoritesEvent {
  final Channel channel;

  const ToggleChannelFavorite(this.channel);

  @override
  List<Object> get props => [channel];
}

class ToggleMovieFavorite extends FavoritesEvent {
  final Movie movie;

  const ToggleMovieFavorite(this.movie);

  @override
  List<Object> get props => [movie];
}

class ToggleSeriesFavorite extends FavoritesEvent {
  final Series series;

  const ToggleSeriesFavorite(this.series);

  @override
  List<Object> get props => [series];
}

class RemoveFavorite extends FavoritesEvent {
  final String id;
  final String type;

  const RemoveFavorite({
    required this.id,
    required this.type,
  });

  @override
  List<Object> get props => [id, type];
}

class ClearFavorites extends FavoritesEvent {
  const ClearFavorites();
}

class SearchFavorites extends FavoritesEvent {
  final String query;

  const SearchFavorites(this.query);

  @override
  List<Object> get props => [query];
}

class FilterFavoritesByType extends FavoritesEvent {
  final String type;

  const FilterFavoritesByType(this.type);

  @override
  List<Object> get props => [type];
}