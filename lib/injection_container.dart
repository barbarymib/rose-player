import 'package:get_it/get_it.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Core Services
import 'package:rose_player/core/app_manager.dart';
import 'package:rose_player/core/logging/logger.dart';
import 'package:rose_player/core/performance/performance_manager.dart';
import 'package:rose_player/core/settings/settings_manager.dart';
import 'package:rose_player/core/cache/cache_manager.dart';
import 'package:rose_player/core/analytics/analytics_manager.dart';
import 'package:rose_player/core/content/content_manager.dart';
import 'package:rose_player/core/user/user_manager.dart';
import 'package:rose_player/core/playlist/playlist_manager.dart';
import 'package:rose_player/core/search/search_manager.dart';
import 'package:rose_player/core/parental_controls/parental_controls.dart';
import 'package:rose_player/core/download/download_manager.dart';
import 'package:rose_player/core/offline_playback/offline_playback_manager.dart';

// Services
import 'package:rose_player/core/services/storage_service.dart';
import 'package:rose_player/core/services/settings_service.dart';
import 'package:rose_player/core/services/parental_control_service.dart';

// Data Sources
import 'package:rose_player/data/datasources/local/playlist_local_datasource.dart';
import 'package:rose_player/data/datasources/remote/playlist_remote_datasource.dart';
import 'package:rose_player/data/datasources/local/favorites_local_datasource.dart';
import 'package:rose_player/data/datasources/local/user_local_datasource.dart';

// Repositories
import 'package:rose_player/data/repositories/playlist_repository_impl.dart';
import 'package:rose_player/data/repositories/favorites_repository_impl.dart';
import 'package:rose_player/data/repositories/user_repository_impl.dart';
import 'package:rose_player/domain/repositories/playlist_repository.dart';
import 'package:rose_player/domain/repositories/favorites_repository.dart';
import 'package:rose_player/domain/repositories/user_repository.dart';

// Use Cases
import 'package:rose_player/domain/usecases/get_playlist.dart';
import 'package:rose_player/domain/usecases/save_playlist.dart';
import 'package:rose_player/domain/usecases/get_series.dart';
import 'package:rose_player/domain/usecases/get_series_details.dart';
import 'package:rose_player/domain/usecases/get_favorites.dart';
import 'package:rose_player/domain/usecases/add_favorite.dart';
import 'package:rose_player/domain/usecases/remove_favorite.dart';
import 'package:rose_player/domain/usecases/get_user_data.dart';
import 'package:rose_player/domain/usecases/update_user_data.dart';

// BLoCs
import 'package:rose_player/presentation/blocs/app/app_bloc.dart';
import 'package:rose_player/presentation/blocs/activation/activation_bloc.dart';
import 'package:rose_player/presentation/blocs/live_tv/live_tv_bloc.dart';
import 'package:rose_player/presentation/blocs/movies/movies_bloc.dart';
import 'package:rose_player/presentation/blocs/series/series_bloc.dart';
import 'package:rose_player/presentation/blocs/favorites/favorites_bloc.dart';
import 'package:rose_player/presentation/blocs/settings/settings_bloc.dart';
import 'package:rose_player/presentation/blocs/parental_controls/parental_controls_bloc.dart';
import 'package:rose_player/presentation/blocs/player/player_bloc.dart';
import 'package:rose_player/presentation/blocs/search/search_bloc.dart';
import 'package:rose_player/presentation/blocs/playlist/playlist_bloc.dart';

// Services
import 'package:rose_player/services/parser/m3u_parser.dart';
import 'package:rose_player/services/parser/xtream_parser.dart';
import 'package:rose_player/services/epg/epg_service.dart';
import 'package:rose_player/services/device/device_service.dart';

final sl = GetIt.instance;

Future<void> init() async {
  // External dependencies
  final sharedPreferences = await SharedPreferences.getInstance();
  final storageService = StorageService();
  await storageService.init();
  
  // Core Managers - Singletons
  sl.registerLazySingleton<Logger>(() => Logger());
  sl.registerLazySingleton<PerformanceManager>(() => PerformanceManager());
  sl.registerLazySingleton<SettingsManager>(() => SettingsManager());
  sl.registerLazySingleton<CacheManager>(() => CacheManager());
  sl.registerLazySingleton<AnalyticsManager>(() => AnalyticsManager());
  sl.registerLazySingleton<UserManager>(() => UserManager());
  sl.registerLazySingleton<PlaylistManager>(() => PlaylistManager());
  sl.registerLazySingleton<SearchManager>(() => SearchManager());
  sl.registerLazySingleton<ParentalControls>(() => ParentalControls());
  sl.registerLazySingleton<DownloadManager>(() => DownloadManager());
  sl.registerLazySingleton<OfflinePlaybackManager>(() => OfflinePlaybackManager());
  sl.registerLazySingleton<ContentManager>(() => ContentManager());
  sl.registerLazySingleton<AppManager>(() => AppManager());
  
  // Services
  sl.registerLazySingleton<SharedPreferences>(() => sharedPreferences);
  sl.registerLazySingleton<StorageService>(() => storageService);
  sl.registerLazySingleton<SettingsService>(() => SettingsService(storageService));
  sl.registerLazySingleton<ParentalControlService>(() => ParentalControlService(storageService));
  sl.registerLazySingleton<M3UParser>(() => M3UParser());
  sl.registerLazySingleton<XtreamParser>(() => XtreamParser());
  sl.registerLazySingleton<EPGService>(() => EPGService());
  sl.registerLazySingleton<DeviceService>(() => DeviceService());
  
  // Data sources
  sl.registerLazySingleton<PlaylistLocalDataSource>(
    () => PlaylistLocalDataSourceImpl(storageService: sl()),
  );
  sl.registerLazySingleton<PlaylistRemoteDataSource>(
    () => PlaylistRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<FavoritesLocalDataSource>(
    () => FavoritesLocalDataSourceImpl(storageService: sl()),
  );
  sl.registerLazySingleton<UserLocalDataSource>(
    () => UserLocalDataSourceImpl(storageService: sl()),
  );
  
  // Repositories
  sl.registerLazySingleton<PlaylistRepository>(
    () => PlaylistRepositoryImpl(
      localDataSource: sl(),
      remoteDataSource: sl(),
      m3uParser: sl(),
      xtreamParser: sl(),
    ),
  );
  sl.registerLazySingleton<FavoritesRepository>(
    () => FavoritesRepositoryImpl(storageService: sl()),
  );
  sl.registerLazySingleton<UserRepository>(
    () => UserRepositoryImpl(storageService: sl()),
  );
  
  // Use cases
  sl.registerLazySingleton(() => GetPlaylist(sl()));
  sl.registerLazySingleton(() => SavePlaylist(sl()));
  sl.registerLazySingleton(() => GetSeries(sl()));
  sl.registerLazySingleton(() => GetSeriesDetails(sl()));
  sl.registerLazySingleton(() => GetFavorites(sl()));
  sl.registerLazySingleton(() => AddFavorite(sl()));
  sl.registerLazySingleton(() => RemoveFavorite(sl()));
  sl.registerLazySingleton(() => GetUserData(sl()));
  sl.registerLazySingleton(() => UpdateUserData(sl()));
  
  // Blocs
  sl.registerFactory<AppBloc>(() => AppBloc());
  sl.registerFactory<ActivationBloc>(() => ActivationBloc(
    getPlaylist: sl(),
    savePlaylist: sl(),
    deviceService: sl(),
  ));
  sl.registerFactory<LiveTvBloc>(() => LiveTvBloc(
    getPlaylist: sl(),
    epgService: sl(),
  ));
  sl.registerFactory<MoviesBloc>(() => MoviesBloc(getPlaylist: sl()));
  sl.registerFactory<SeriesBloc>(() => SeriesBloc(
    getPlaylist: sl(),
    getSeries: sl(),
    getSeriesDetails: sl(),
  ));
  sl.registerFactory<FavoritesBloc>(() => FavoritesBloc(
    favoritesRepository: sl(),
  ));
  sl.registerFactory<SettingsBloc>(() => SettingsBloc(
    settingsService: sl(),
  ));
  sl.registerFactory<ParentalControlsBloc>(() => ParentalControlsBloc(
    parentalControlService: sl(),
  ));
  sl.registerFactory<PlayerBloc>(() => PlayerBloc());
  sl.registerFactory<SearchBloc>(() => SearchBloc(
    searchManager: sl(),
  ));
  sl.registerFactory<PlaylistBloc>(() => PlaylistBloc(
    playlistManager: sl(),
  ));
}