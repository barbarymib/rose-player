import 'dart:convert';
import 'package:rose_player/data/models/channel_model.dart';
import 'package:rose_player/data/models/movie_model.dart';
import 'package:rose_player/data/models/series_model.dart';

class XtreamParser {
  List<ChannelModel> parseChannels(Map<String, dynamic> xtreamData) {
    final channels = <ChannelModel>[];
    
    try {
      // Parse live streams
      final liveStreams = xtreamData['available_channels'] ?? {};
      
      liveStreams.forEach((categoryId, categoryData) {
        if (categoryData is Map) {
          final streams = categoryData['streams'] ?? [];
          
          for (final stream in streams) {
            try {
              final channel = ChannelModel(
                id: stream['stream_id']?.toString() ?? '',
                name: stream['name'] ?? 'Unknown Channel',
                url: stream['stream_url'] ?? '',
                logo: stream['stream_icon'],
                group: stream['category_name'] ?? categoryData['category_name'],
                epgId: stream['epg_channel_id']?.toString(),
                properties: Map<String, String>.from({
                  'stream_id': stream['stream_id']?.toString() ?? '',
                  'category_id': categoryId.toString(),
                  'stream_type': stream['stream_type'] ?? 'live',
                }),
                isAdult: _isAdultContent(stream['category_name'] ?? ''),
              );
              
              channels.add(channel);
            } catch (e) {
              print('Error parsing channel: $e');
            }
          }
        }
      });
    } catch (e) {
      print('Error parsing Xtream channels: $e');
    }
    
    return channels;
  }
  
  List<MovieModel> parseMovies(Map<String, dynamic> xtreamData) {
    final movies = <MovieModel>[];
    
    try {
      // Parse VOD streams
      final vodStreams = xtreamData['vod'] ?? {};
      
      vodStreams.forEach((categoryId, categoryData) {
        if (categoryData is Map) {
          final streams = categoryData['streams'] ?? [];
          
          for (final stream in streams) {
            try {
              final movie = MovieModel(
                id: stream['stream_id']?.toString() ?? '',
                title: stream['name'] ?? 'Unknown Movie',
                url: stream['stream_url'] ?? '',
                poster: stream['stream_icon'],
                description: stream['description'],
                duration: stream['duration'],
                year: stream['year'],
                genre: stream['category_name'] ?? categoryData['category_name'],
                rating: stream['rating'],
                subtitles: stream['subtitles'] != null
                    ? Map<String, String>.from(stream['subtitles'])
                    : null,
                audioTracks: stream['audio_tracks'] != null
                    ? Map<String, String>.from(stream['audio_tracks'])
                    : null,
              );
              
              movies.add(movie);
            } catch (e) {
              print('Error parsing movie: $e');
            }
          }
        }
      });
    } catch (e) {
      print('Error parsing Xtream movies: $e');
    }
    
    return movies;
  }
  
  List<SeriesModel> parseSeries(Map<String, dynamic> xtreamData) {
    final seriesList = <SeriesModel>[];
    
    try {
      // Parse series data
      final seriesData = xtreamData['series'] ?? {};
      
      seriesData.forEach((categoryId, categoryData) {
        if (categoryData is Map) {
          final seriesItems = categoryData['series'] ?? [];
          
          for (final seriesItem in seriesItems) {
            try {
              final seasons = _parseSeasons(seriesItem);
              
              final series = SeriesModel(
                id: seriesItem['series_id']?.toString() ?? '',
                title: seriesItem['name'] ?? 'Unknown Series',
                poster: seriesItem['cover'],
                description: seriesItem['description'],
                genre: seriesItem['category_name'] ?? categoryData['category_name'],
                rating: seriesItem['rating'],
                year: seriesItem['year'],
                seasons: seasons,
              );
              
              seriesList.add(series);
            } catch (e) {
              print('Error parsing series: $e');
            }
          }
        }
      });
    } catch (e) {
      print('Error parsing Xtream series: $e');
    }
    
    return seriesList;
  }
  
  List<SeasonModel> _parseSeasons(Map<String, dynamic> seriesData) {
    final seasons = <SeasonModel>[];
    
    try {
      final seasonsData = seriesData['seasons'] ?? [];
      
      for (final seasonData in seasonsData) {
        final episodes = _parseEpisodes(seasonData, seriesData['series_id']?.toString() ?? '');
        
        final season = SeasonModel(
          id: '${seriesData['series_id']}_S${seasonData['season_number']}',
          seriesId: seriesData['series_id']?.toString() ?? '',
          seasonNumber: seasonData['season_number'] ?? 0,
          title: seasonData['name'] ?? 'Season ${seasonData['season_number']}',
          episodes: episodes,
        );
        
        seasons.add(season);
      }
    } catch (e) {
      print('Error parsing seasons: $e');
    }
    
    return seasons;
  }
  
  List<EpisodeModel> _parseEpisodes(Map<String, dynamic> seasonData, String seriesId) {
    final episodes = <EpisodeModel>[];
    
    try {
      final episodesData = seasonData['episodes'] ?? [];
      
      for (final episodeData in episodesData) {
        final episode = EpisodeModel(
          id: episodeData['id']?.toString() ?? '',
          seasonId: '${seriesId}_S${seasonData['season_number']}',
          episodeNumber: episodeData['episode_num'] ?? 0,
          title: episodeData['title'] ?? 'Episode ${episodeData['episode_num']}',
          url: episodeData['stream_url'] ?? '',
          description: episodeData['description'],
          duration: episodeData['duration'],
          thumbnail: episodeData['screenshot'],
          subtitles: episodeData['subtitles'] != null
              ? Map<String, String>.from(episodeData['subtitles'])
              : null,
          audioTracks: episodeData['audio_tracks'] != null
              ? Map<String, String>.from(episodeData['audio_tracks'])
              : null,
        );
        
        episodes.add(episode);
      }
    } catch (e) {
      print('Error parsing episodes: $e');
    }
    
    return episodes;
  }
  
  bool _isAdultContent(String category) {
    final adultKeywords = ['adult', 'xxx', '18+', 'mature'];
    return adultKeywords.any((keyword) => 
      category.toLowerCase().contains(keyword));
  }
  
  // Parse Xtream API authentication response
  Map<String, dynamic> parseAuthResponse(String response) {
    try {
      final jsonData = jsonDecode(response);
      return jsonData;
    } catch (e) {
      print('Error parsing auth response: $e');
      return {};
    }
  }
  
  // Build Xtream API URLs
  String buildLiveStreamsUrl(String baseUrl, String username, String password) {
    return '$baseUrl/player_api.php?username=$username&password=$password&action=get_live_streams';
  }
  
  String buildVodStreamsUrl(String baseUrl, String username, String password) {
    return '$baseUrl/player_api.php?username=$username&password=$password&action=get_vod_streams';
  }
  
  String buildSeriesUrl(String baseUrl, String username, String password) {
    return '$baseUrl/player_api.php?username=$username&password=$password&action=get_series';
  }
  
  String buildLiveCategoriesUrl(String baseUrl, String username, String password) {
    return '$baseUrl/player_api.php?username=$username&password=$password&action=get_live_categories';
  }
  
  String buildVodCategoriesUrl(String baseUrl, String username, String password) {
    return '$baseUrl/player_api.php?username=$username&password=$password&action=get_vod_categories';
  }
  
  String buildSeriesCategoriesUrl(String baseUrl, String username, String password) {
    return '$baseUrl/player_api.php?username=$username&password=$password&action=get_series_categories';
  }
}