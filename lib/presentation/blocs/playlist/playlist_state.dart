part of 'playlist_bloc.dart';

abstract class PlaylistState extends Equatable {
  const PlaylistState();

  @override
  List<Object> get props => [];
}

class PlaylistInitial extends PlaylistState {
  const PlaylistInitial();
}

class PlaylistLoading extends PlaylistState {
  const PlaylistLoading();
}

class PlaylistsLoadedState extends PlaylistState {
  final List<dynamic> playlists;

  const PlaylistsLoadedState(this.playlists);

  @override
  List<Object> get props => [playlists];
}

class PlaylistItemsLoadedState extends PlaylistState {
  final List<dynamic> items;

  const PlaylistItemsLoadedState(this.items);

  @override
  List<Object> get props => [items];
}

class PlaylistError extends PlaylistState {
  final String message;

  const PlaylistError(this.message);

  @override
  List<Object> get props => [message];
}