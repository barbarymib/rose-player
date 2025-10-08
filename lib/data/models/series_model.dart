import 'package:rose_player/domain/entities/media_entities.dart';

class SeriesModel extends Series {
  SeriesModel({
    required super.id,
    required super.title,
    required super.seasons,
    super.poster,
    super.description,
    super.genre,
    super.rating,
    super.year,
  });

  factory SeriesModel.fromJson(Map<String, dynamic> json) {
    return SeriesModel(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      poster: json['poster'],
      description: json['description'],
      genre: json['genre'],
      rating: json['rating'],
      year: json['year'],
      seasons: json['seasons'] != null
          ? List<Season>.from(json['seasons'].map((s) => SeasonModel.fromJson(s)))
          : [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'poster': poster,
      'description': description,
      'genre': genre,
      'rating': rating,
      'year': year,
      'seasons': seasons.map((s) => (s as SeasonModel).toJson()).toList(),
    };
  }
}

class SeasonModel extends Season {
  SeasonModel({
    required super.id,
    required super.seriesId,
    required super.seasonNumber,
    super.title,
    required super.episodes,
  });

  factory SeasonModel.fromJson(Map<String, dynamic> json) {
    return SeasonModel(
      id: json['id'] ?? '',
      seriesId: json['series_id'] ?? '',
      seasonNumber: json['season_number'] ?? 0,
      title: json['title'],
      episodes: json['episodes'] != null
          ? List<Episode>.from(json['episodes'].map((e) => EpisodeModel.fromJson(e)))
          : [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'series_id': seriesId,
      'season_number': seasonNumber,
      'title': title,
      'episodes': episodes.map((e) => (e as EpisodeModel).toJson()).toList(),
    };
  }
}

class EpisodeModel extends Episode {
  EpisodeModel({
    required super.id,
    required super.seasonId,
    required super.episodeNumber,
    required super.title,
    required super.url,
    super.description,
    super.duration,
    super.thumbnail,
    super.subtitles,
    super.audioTracks,
  });

  factory EpisodeModel.fromJson(Map<String, dynamic> json) {
    return EpisodeModel(
      id: json['id'] ?? '',
      seasonId: json['season_id'] ?? '',
      episodeNumber: json['episode_number'] ?? 0,
      title: json['title'] ?? '',
      url: json['url'] ?? '',
      description: json['description'],
      duration: json['duration'],
      thumbnail: json['thumbnail'],
      subtitles: json['subtitles'] != null
          ? Map<String, String>.from(json['subtitles'])
          : null,
      audioTracks: json['audio_tracks'] != null
          ? Map<String, String>.from(json['audio_tracks'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'season_id': seasonId,
      'episode_number': episodeNumber,
      'title': title,
      'url': url,
      'description': description,
      'duration': duration,
      'thumbnail': thumbnail,
      'subtitles': subtitles,
      'audio_tracks': audioTracks,
    };
  }
}