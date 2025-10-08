import 'package:rose_player/data/models/favorite_model.dart';

abstract class FavoritesRepository {
  Future<List<FavoriteModel>> getFavorites();
  Future<void> addFavorite(FavoriteModel favorite);
  Future<void> removeFavorite(String id);
  Future<void> clearFavorites();
  Future<bool> isFavorite(String id);
}