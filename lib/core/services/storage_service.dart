import 'package:hive/hive.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:rose_player/core/constants/app_constants.dart';

class StorageService {
  late Box _mainBox;
  late Box _secureBox;
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  Future<void> init() async {
    await Hive.initFlutter();
    
    // Open main storage box
    _mainBox = await Hive.box('main_box');
    _secureBox = await Hive.box('secure_box');
  }

  // Generic storage methods
  Future<void> saveData<T>(String key, T value) async {
    await _mainBox.put(key, value);
  }

  T? getData<T>(String key) {
    return _mainBox.get(key);
  }

  Future<void> deleteData(String key) async {
    await _mainBox.delete(key);
  }

  // Secure storage methods
  Future<void> saveSecureData(String key, String value) async {
    await _secureStorage.write(key: key, value: value);
  }

  Future<String?> getSecureData(String key) async {
    return await _secureStorage.read(key: key);
  }

  Future<void> deleteSecureData(String key) async {
    await _secureStorage.delete(key: key);
  }

  // Playlist methods
  Future<void> savePlaylist(String playlistData) async {
    await saveSecureData(AppConstants.keyPlaylistData, playlistData);
  }

  Future<String?> getPlaylist() async {
    return await getSecureData(AppConstants.keyPlaylistData);
  }

  Future<void> clearPlaylist() async {
    await deleteSecureData(AppConstants.keyPlaylistData);
  }

  // Device methods
  Future<void> saveDeviceId(String deviceId) async {
    await saveData(AppConstants.keyDeviceId, deviceId);
  }

  String? getDeviceId() {
    return getData<String>(AppConstants.keyDeviceId);
  }

  // Favorites methods
  Future<void> saveFavorites(List<String> favorites) async {
    await saveData(AppConstants.keyFavorites, favorites);
  }

  List<String> getFavorites() {
    return getData<List<String>>(AppConstants.keyFavorites) ?? [];
  }

  Future<void> addToFavorites(String itemId) async {
    final favorites = getFavorites();
    if (!favorites.contains(itemId)) {
      favorites.add(itemId);
      await saveFavorites(favorites);
    }
  }

  Future<void> removeFromFavorites(String itemId) async {
    final favorites = getFavorites();
    favorites.remove(itemId);
    await saveFavorites(favorites);
  }

  // Parental control
  Future<void> saveParentalPin(String pin) async {
    await saveSecureData(AppConstants.keyParentalPin, pin);
  }

  Future<String?> getParentalPin() async {
    return await getSecureData(AppConstants.keyParentalPin);
  }

  // Activation
  Future<void> saveActivationCode(String code) async {
    await saveSecureData(AppConstants.keyActivationCode, code);
  }

  Future<String?> getActivationCode() async {
    return await getSecureData(AppConstants.keyActivationCode);
  }

  // Clear all data
  Future<void> clearAllData() async {
    await _mainBox.clear();
    await _secureStorage.deleteAll();
  }
}