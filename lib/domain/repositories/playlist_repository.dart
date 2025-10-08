import 'package:dartz/dartz.dart';
import 'package:rose_player/core/error/failures.dart';
import 'package:rose_player/domain/entities/media_entities.dart';
import 'package:rose_player/domain/entities/playlist_entities.dart';

abstract class PlaylistRepository {
  Future<Either<Failure, Playlist>> getPlaylist(String url, {String? username, String? password});
  Future<Either<Failure, void>> savePlaylist(Playlist playlist);
  Future<Either<Failure, Playlist?>> getSavedPlaylist();
  Future<Either<Failure, void>> deletePlaylist();
  
  // Channel operations
  Future<Either<Failure, List<Channel>>> getChannels(String playlistId);
  Future<Either<Failure, List<Channel>>> getChannelsByCategory(String playlistId, String category);
  
  // Movie operations
  Future<Either<Failure, List<Movie>>> getMovies(String playlistId);
  
  // Series operations
  Future<Either<Failure, List<Series>>> getSeries(String playlistId);
  Future<Either<Failure, Series>> getSeriesDetails(String seriesId);
  
  // Favorites
  Future<Either<Failure, void>> addToFavorites(String itemId);
  Future<Either<Failure, void>> removeFromFavorites(String itemId);
  Future<Either<Failure, List<String>>> getFavorites();
  Future<Either<Failure, bool>> isFavorite(String itemId);
}