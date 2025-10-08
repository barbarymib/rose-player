import 'package:rose_player/data/models/favorite_model.dart';
import 'package:rose_player/domain/repositories/favorites_repository.dart';

class AddFavorite {
  final FavoritesRepository repository;

  AddFavorite(this.repository);

  Future<void> execute(FavoriteModel favorite) async {
    return await repository.addFavorite(favorite);
  }
}