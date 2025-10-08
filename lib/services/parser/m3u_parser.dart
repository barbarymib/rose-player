import 'dart:convert';
import 'package:rose_player/data/models/channel_model.dart';
import 'package:rose_player/data/models/movie_model.dart';
import 'package:rose_player/data/models/series_model.dart';

class M3UParser {
  List<ChannelModel> parseChannels(String m3uContent) {
    final channels = <ChannelModel>[];
    final lines = m3uContent.split('\n');
    
    String? currentLine;
    Map<String, String> currentMetadata = {};
    
    for (final line in lines) {
      final trimmedLine = line.trim();
      
      if (trimmedLine.isEmpty) continue;
      
      if (trimmedLine.startsWith('#EXTINF:')) {
        // Parse metadata
        currentMetadata = _parseExtInf(trimmedLine);
      } else if (!trimmedLine.startsWith('#')) {
        // This is a URL line
        if (currentMetadata.isNotEmpty) {
          currentMetadata['url'] = trimmedLine;
          
          try {
            final channel = ChannelModel.fromM3U(currentMetadata);
            channels.add(channel);
          } catch (e) {
            print('Error parsing channel: $e');
          }
          
          currentMetadata = {};
        }
      }
    }
    
    return channels;
  }
  
  List<MovieModel> parseMovies(String m3uContent) {
    final movies = <MovieModel>[];
    final lines = m3uContent.split('\n');
    
    Map<String, String> currentMetadata = {};
    
    for (final line in lines) {
      final trimmedLine = line.trim();
      
      if (trimmedLine.isEmpty) continue;
      
      if (trimmedLine.startsWith('#EXTINF:')) {
        currentMetadata = _parseExtInf(trimmedLine);
      } else if (!trimmedLine.startsWith('#')) {
        if (currentMetadata.isNotEmpty && 
            (currentMetadata['group-title']?.toLowerCase().contains('movie') ?? false)) {
          currentMetadata['url'] = trimmedLine;
          
          try {
            final movie = MovieModel.fromM3U(currentMetadata);
            movies.add(movie);
          } catch (e) {
            print('Error parsing movie: $e');
          }
          
          currentMetadata = {};
        }
      }
    }
    
    return movies;
  }
  
  List<SeriesModel> parseSeries(String m3uContent) {
    final seriesMap = <String, List<Map<String, String>>>{};
    final lines = m3uContent.split('\n');
    
    Map<String, String> currentMetadata = {};
    
    for (final line in lines) {
      final trimmedLine = line.trim();
      
      if (trimmedLine.isEmpty) continue;
      
      if (trimmedLine.startsWith('#EXTINF:')) {
        currentMetadata = _parseExtInf(trimmedLine);
      } else if (!trimmedLine.startsWith('#')) {
        if (currentMetadata.isNotEmpty && 
            (currentMetadata['group-title']?.toLowerCase().contains('series') ?? false)) {
          currentMetadata['url'] = trimmedLine;
          
          final seriesName = _extractSeriesName(currentMetadata['title'] ?? '');
          
          if (seriesName.isNotEmpty) {
            seriesMap.putIfAbsent(seriesName, () => []).add(currentMetadata);
          }
          
          currentMetadata = {};
        }
      }
    }
    
    // Convert seriesMap to SeriesModel list
    final seriesList = <SeriesModel>[];
    
    seriesMap.forEach((seriesName, episodesData) {
      final seasonsMap = <int, List<EpisodeModel>>{};
      
      for (final episodeData in episodesData) {
        final seasonNumber = _extractSeasonNumber(episodeData['title'] ?? '');
        final episodeNumber = _extractEpisodeNumber(episodeData['title'] ?? '');
        
        final episode = EpisodeModel(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          seasonId: '${seriesName}_S${seasonNumber}',
          episodeNumber: episodeNumber,
          title: episodeData['title'] ?? 'Episode $episodeNumber',
          url: episodeData['url'] ?? '',
          description: episodeData['description'],
          duration: episodeData['duration'],
          thumbnail: episodeData['tvg-logo'],
        );
        
        seasonsMap.putIfAbsent(seasonNumber, () => []).add(episode);
      }
      
      final seasons = seasonsMap.entries.map((entry) {
        return SeasonModel(
          id: '${seriesName}_S${entry.key}',
          seriesId: seriesName,
          seasonNumber: entry.key,
          title: 'Season ${entry.key}',
          episodes: entry.value,
        );
      }).toList();
      
      seriesList.add(SeriesModel(
        id: seriesName,
        title: seriesName,
        seasons: seasons,
        poster: episodesData.first['tvg-logo'],
        genre: episodesData.first['group-title'],
      ));
    });
    
    return seriesList;
  }
  
  Map<String, String> _parseExtInf(String extInfLine) {
    final metadata = <String, String>{};
    
    // Remove #EXTINF: prefix
    final content = extInfLine.replaceFirst('#EXTINF:', '');
    
    // Extract duration and title
    final parts = content.split(',');
    if (parts.length >= 2) {
      metadata['duration'] = parts[0].trim();
      metadata['title'] = parts.sublist(1).join(',').trim();
    }
    
    // Extract attributes
    final attributeRegex = RegExp(r'(\w+)="([^"]*)"');
    final matches = attributeRegex.allMatches(content);
    
    for (final match in matches) {
      final key = match.group(1);
      final value = match.group(2);
      if (key != null && value != null) {
        metadata[key] = value;
      }
    }
    
    return metadata;
  }
  
  String _extractSeriesName(String title) {
    // Extract series name from title (e.g., "Series Name S01E01" -> "Series Name")
    final regex = RegExp(r'^(.*?)\s*[Ss]\d+[Ee]\d+');
    final match = regex.firstMatch(title);
    return match?.group(1)?.trim() ?? title;
  }
  
  int _extractSeasonNumber(String title) {
    // Extract season number from title (e.g., "S01E01" -> 1)
    final regex = RegExp(r'[Ss](\d+)');
    final match = regex.firstMatch(title);
    return match != null ? int.tryParse(match.group(1)!) ?? 1 : 1;
  }
  
  int _extractEpisodeNumber(String title) {
    // Extract episode number from title (e.g., "S01E05" -> 5)
    final regex = RegExp(r'[Ee](\d+)');
    final match = regex.firstMatch(title);
    return match != null ? int.tryParse(match.group(1)!) ?? 1 : 1;
  }
}