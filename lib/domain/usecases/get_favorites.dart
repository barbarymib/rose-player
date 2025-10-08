import 'package:rose_player/data/models/favorite_model.dart';
import 'package:rose_player/domain/repositories/favorites_repository.dart';

class GetFavorites {
  final FavoritesRepository repository;

  GetFavorites(this.repository);

  Future<List<FavoriteModel>> execute() async {
    return await repository.getFavorites();
  }
}