part of 'playlist_bloc.dart';

abstract class PlaylistEvent extends Equatable {
  const PlaylistEvent();

  @override
  List<Object> get props => [];
}

class PlaylistsLoaded extends PlaylistEvent {
  const PlaylistsLoaded();
}

class PlaylistAdded extends PlaylistEvent {
  final String name;
  final String url;

  const PlaylistAdded(this.name, this.url);

  @override
  List<Object> get props => [name, url];
}

class PlaylistUpdated extends PlaylistEvent {
  final String playlistId;
  final String name;
  final String url;

  const PlaylistUpdated(this.playlistId, this.name, this.url);

  @override
  List<Object> get props => [playlistId, name, url];
}

class PlaylistDeleted extends PlaylistEvent {
  final String playlistId;

  const PlaylistDeleted(this.playlistId);

  @override
  List<Object> get props => [playlistId];
}

class PlaylistSelected extends PlaylistEvent {
  final String playlistId;

  const PlaylistSelected(this.playlistId);

  @override
  List<Object> get props => [playlistId];
}

class PlaylistItemsLoaded extends PlaylistEvent {
  final String playlistId;

  const PlaylistItemsLoaded(this.playlistId);

  @override
  List<Object> get props => [playlistId];
}

class PlaylistItemAdded extends PlaylistEvent {
  final String playlistId;
  final dynamic item;

  const PlaylistItemAdded(this.playlistId, this.item);

  @override
  List<Object> get props => [playlistId, item];
}

class PlaylistItemRemoved extends PlaylistEvent {
  final String playlistId;
  final String itemId;

  const PlaylistItemRemoved(this.playlistId, this.itemId);

  @override
  List<Object> get props => [playlistId, itemId];
}

class PlaylistCleared extends PlaylistEvent {
  final String playlistId;

  const PlaylistCleared(this.playlistId);

  @override
  List<Object> get props => [playlistId];
}

class PlaylistRefreshed extends PlaylistEvent {
  final String playlistId;

  const PlaylistRefreshed(this.playlistId);

  @override
  List<Object> get props => [playlistId];
}