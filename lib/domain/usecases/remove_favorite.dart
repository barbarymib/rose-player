import 'package:rose_player/domain/repositories/favorites_repository.dart';

class RemoveFavorite {
  final FavoritesRepository repository;

  RemoveFavorite(this.repository);

  Future<void> execute(String id) async {
    return await repository.removeFavorite(id);
  }
}