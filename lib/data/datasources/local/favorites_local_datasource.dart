import 'dart:convert';
import 'package:rose_player/core/services/storage_service.dart';
import 'package:rose_player/data/models/favorite_model.dart';

abstract class FavoritesLocalDataSource {
  Future<List<FavoriteModel>> getFavorites();
  Future<void> addFavorite(FavoriteModel favorite);
  Future<void> removeFavorite(String id);
  Future<void> clearFavorites();
  Future<bool> isFavorite(String id);
}

class FavoritesLocalDataSourceImpl implements FavoritesLocalDataSource {
  final StorageService storageService;
  
  static const String _favoritesKey = 'favorites';
  
  FavoritesLocalDataSourceImpl({
    required this.storageService,
  });
  
  @override
  Future<List<FavoriteModel>> getFavorites() async {
    try {
      final favoritesData = await storageService.getString(_favoritesKey);
      if (favoritesData == null) return [];
      
      final List<dynamic> favoritesList = json.decode(favoritesData);
      return favoritesList.map((json) => FavoriteModel.fromJson(json)).toList();
    } catch (e) {
      return [];
    }
  }
  
  @override
  Future<void> addFavorite(FavoriteModel favorite) async {
    try {
      final favorites = await getFavorites();
      final existingIndex = favorites.indexWhere((f) => f.id == favorite.id);
      
      if (existingIndex == -1) {
        favorites.add(favorite);
        await _saveFavorites(favorites);
      }
    } catch (e) {
      rethrow;
    }
  }
  
  @override
  Future<void> removeFavorite(String id) async {
    try {
      final favorites = await getFavorites();
      favorites.removeWhere((favorite) => favorite.id == id);
      await _saveFavorites(favorites);
    } catch (e) {
      rethrow;
    }
  }
  
  @override
  Future<void> clearFavorites() async {
    try {
      await storageService.remove(_favoritesKey);
    } catch (e) {
      rethrow;
    }
  }
  
  @override
  Future<bool> isFavorite(String id) async {
    try {
      final favorites = await getFavorites();
      return favorites.any((favorite) => favorite.id == id);
    } catch (e) {
      return false;
    }
  }
  
  Future<void> _saveFavorites(List<FavoriteModel> favorites) async {
    try {
      final favoritesJson = json.encode(favorites.map((f) => f.toJson()).toList());
      await storageService.setString(_favoritesKey, favoritesJson);
    } catch (e) {
      rethrow;
    }
  }
}