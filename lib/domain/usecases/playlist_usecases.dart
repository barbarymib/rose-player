import 'package:dartz/dartz.dart';
import 'package:rose_player/core/error/failures.dart';
import 'package:rose_player/domain/entities/playlist_entities.dart';
import 'package:rose_player/domain/repositories/playlist_repository.dart';

class GetPlaylist {
  final PlaylistRepository repository;

  GetPlaylist(this.repository);

  Future<Either<Failure, Playlist?>> call() async {
    return await repository.getSavedPlaylist();
  }
}

class SavePlaylist {
  final PlaylistRepository repository;

  SavePlaylist(this.repository);

  Future<Either<Failure, void>> call(Playlist playlist) async {
    return await repository.savePlaylist(playlist);
  }
}

class GetChannels {
  final PlaylistRepository repository;

  GetChannels(this.repository);

  Future<Either<Failure, List<dynamic>>> call(String playlistId) async {
    return await repository.getChannels(playlistId);
  }
}

class GetMovies {
  final PlaylistRepository repository;

  GetMovies(this.repository);

  Future<Either<Failure, List<dynamic>>> call(String playlistId) async {
    return await repository.getMovies(playlistId);
  }
}

class GetSeries {
  final PlaylistRepository repository;

  GetSeries(this.repository);

  Future<Either<Failure, List<dynamic>>> call(String playlistId) async {
    return await repository.getSeries(playlistId);
  }
}

class GetSeriesDetails {
  final PlaylistRepository repository;

  GetSeriesDetails(this.repository);

  Future<Either<Failure, dynamic>> call(String seriesId) async {
    return await repository.getSeriesDetails(seriesId);
  }
}