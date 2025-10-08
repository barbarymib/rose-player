import 'package:go_router/go_router.dart';
import 'package:rose_player/presentation/screens/activation/activation_screen.dart';
import 'package:rose_player/presentation/screens/analytics_screen.dart';
import 'package:rose_player/presentation/screens/home/home_screen.dart';
import 'package:rose_player/presentation/screens/live_tv/live_tv_screen.dart';
import 'package:rose_player/presentation/screens/movies/movies_screen.dart';
import 'package:rose_player/presentation/screens/series/series_screen.dart';
import 'package:rose_player/presentation/screens/epg/epg_screen.dart';
import 'package:rose_player/presentation/screens/favorites_screen.dart';
import 'package:rose_player/presentation/screens/settings/settings_screen.dart';
import 'package:rose_player/presentation/screens/parental_controls_screen.dart';
import 'package:rose_player/presentation/screens/player/player_screen.dart';
import 'package:rose_player/presentation/screens/playlist_screen.dart';
import 'package:rose_player/presentation/screens/search_screen.dart';
import 'package:rose_player/presentation/screens/splash/splash_screen.dart';
import 'package:rose_player/domain/entities/channel.dart';
import 'package:rose_player/domain/entities/movie.dart';
import 'package:rose_player/domain/entities/series.dart';
import 'package:rose_player/domain/entities/episode.dart';

class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: '/splash',
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/activation',
        builder: (context, state) => const ActivationScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const HomeScreen(),
        routes: [
          GoRoute(
            path: 'search',
            builder: (context, state) => const SearchScreen(),
          ),
          GoRoute(
            path: 'live-tv',
            builder: (context, state) => const LiveTvScreen(),
          ),
          GoRoute(
            path: 'epg',
            builder: (context, state) => const EpgScreen(),
          ),
          GoRoute(
            path: 'movies',
            builder: (context, state) => const MoviesScreen(),
          ),
          GoRoute(
            path: 'series',
            builder: (context, state) => const SeriesScreen(),
          ),
          GoRoute(
            path: 'favorites',
            builder: (context, state) => const FavoritesScreen(),
          ),
          GoRoute(
            path: 'playlists',
            builder: (context, state) => const PlaylistScreen(),
          ),
          GoRoute(
            path: 'settings',
            builder: (context, state) => const SettingsScreen(),
          ),
          GoRoute(
            path: 'parental-controls',
            builder: (context, state) => const ParentalControlsScreen(),
          ),
          GoRoute(
            path: 'analytics',
            builder: (context, state) => const AnalyticsScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/player',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          
          if (extra != null) {
            if (extra['channel'] != null) {
              return PlayerScreen(
                channel: extra['channel'] as Channel,
                mediaUrl: extra['channel'].url,
                mediaTitle: extra['channel'].name,
                mediaType: 'channel',
              );
            } else if (extra['movie'] != null) {
              return PlayerScreen(
                movie: extra['movie'] as Movie,
                mediaUrl: extra['movie'].streamUrl,
                mediaTitle: extra['movie'].title,
                mediaType: 'movie',
              );
            } else if (extra['episode'] != null) {
              return PlayerScreen(
                episode: extra['episode'] as Episode,
                mediaUrl: extra['episode'].url,
                mediaTitle: extra['episode'].title,
                mediaType: 'episode',
              );
            }
          }
          
          // Fallback to original implementation
          return PlayerScreen(
            mediaUrl: extra?['mediaUrl'] ?? '',
            mediaTitle: extra?['mediaTitle'] ?? '',
            mediaType: extra?['mediaType'] ?? 'channel',
            subtitles: extra?['subtitles'],
            audioTracks: extra?['audioTracks'],
          );
        },
      ),
    ],
    redirect: (context, state) async {
      // Add authentication/activation checks here if needed
      return null;
    },
  );
}