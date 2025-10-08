import 'package:rose_player/domain/entities/media_entities.dart';

class MovieModel extends Movie {
  MovieModel({
    required super.id,
    required super.title,
    required super.url,
    super.poster,
    super.description,
    super.duration,
    super.year,
    super.genre,
    super.rating,
    super.subtitles,
    super.audioTracks,
  });

  factory MovieModel.fromJson(Map<String, dynamic> json) {
    return MovieModel(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      url: json['url'] ?? '',
      poster: json['poster'],
      description: json['description'],
      duration: json['duration'],
      year: json['year'],
      genre: json['genre'],
      rating: json['rating'],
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
      'title': title,
      'url': url,
      'poster': poster,
      'description': description,
      'duration': duration,
      'year': year,
      'genre': genre,
      'rating': rating,
      'subtitles': subtitles,
      'audio_tracks': audioTracks,
    };
  }

  factory MovieModel.fromM3U(Map<String, String> m3uData) {
    return MovieModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: m3uData['title'] ?? 'Unknown Movie',
      url: m3uData['url'] ?? '',
      poster: m3uData['tvg-logo'],
      description: m3uData['description'],
      duration: m3uData['duration'],
      year: m3uData['year'],
      genre: m3uData['group-title'],
      rating: m3uData['rating'],
    );
  }
}