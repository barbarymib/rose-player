import 'package:equatable/equatable.dart';

class Channel extends Equatable {
  final String id;
  final String name;
  final String? logo;
  final String? group;
  final String url;
  final String? epgId;
  final Map<String, String>? properties;
  final bool isAdult;

  const Channel({
    required this.id,
    required this.name,
    required this.url,
    this.logo,
    this.group,
    this.epgId,
    this.properties,
    this.isAdult = false,
  });

  @override
  List<Object?> get props => [id, name, url];

  Channel copyWith({
    String? id,
    String? name,
    String? logo,
    String? group,
    String? url,
    String? epgId,
    Map<String, String>? properties,
    bool? isAdult,
  }) {
    return Channel(
      id: id ?? this.id,
      name: name ?? this.name,
      logo: logo ?? this.logo,
      group: group ?? this.group,
      url: url ?? this.url,
      epgId: epgId ?? this.epgId,
      properties: properties ?? this.properties,
      isAdult: isAdult ?? this.isAdult,
    );
  }
}

class Movie extends Equatable {
  final String id;
  final String title;
  final String? poster;
  final String? description;
  final String url;
  final String? duration;
  final String? year;
  final String? genre;
  final String? rating;
  final Map<String, String>? subtitles;
  final Map<String, String>? audioTracks;

  const Movie({
    required this.id,
    required this.title,
    required this.url,
    this.poster,
    this.description,
    this.duration,
    this.year,
    this.genre,
    this.rating,
    this.subtitles,
    this.audioTracks,
  });

  @override
  List<Object?> get props => [id, title, url];

  Movie copyWith({
    String? id,
    String? title,
    String? poster,
    String? description,
    String? url,
    String? duration,
    String? year,
    String? genre,
    String? rating,
    Map<String, String>? subtitles,
    Map<String, String>? audioTracks,
  }) {
    return Movie(
      id: id ?? this.id,
      title: title ?? this.title,
      poster: poster ?? this.poster,
      description: description ?? this.description,
      url: url ?? this.url,
      duration: duration ?? this.duration,
      year: year ?? this.year,
      genre: genre ?? this.genre,
      rating: rating ?? this.rating,
      subtitles: subtitles ?? this.subtitles,
      audioTracks: audioTracks ?? this.audioTracks,
    );
  }
}

class Series extends Equatable {
  final String id;
  final String title;
  final String? poster;
  final String? description;
  final String? genre;
  final String? rating;
  final String? year;
  final List<Season> seasons;

  const Series({
    required this.id,
    required this.title,
    this.poster,
    this.description,
    this.genre,
    this.rating,
    this.year,
    required this.seasons,
  });

  @override
  List<Object?> get props => [id, title];

  Series copyWith({
    String? id,
    String? title,
    String? poster,
    String? description,
    String? genre,
    String? rating,
    String? year,
    List<Season>? seasons,
  }) {
    return Series(
      id: id ?? this.id,
      title: title ?? this.title,
      poster: poster ?? this.poster,
      description: description ?? this.description,
      genre: genre ?? this.genre,
      rating: rating ?? this.rating,
      year: year ?? this.year,
      seasons: seasons ?? this.seasons,
    );
  }
}

class Season extends Equatable {
  final String id;
  final String seriesId;
  final int seasonNumber;
  final String? title;
  final List<Episode> episodes;

  const Season({
    required this.id,
    required this.seriesId,
    required this.seasonNumber,
    this.title,
    required this.episodes,
  });

  @override
  List<Object?> get props => [id, seriesId, seasonNumber];
}

class Episode extends Equatable {
  final String id;
  final String seasonId;
  final int episodeNumber;
  final String title;
  final String url;
  final String? description;
  final String? duration;
  final String? thumbnail;
  final Map<String, String>? subtitles;
  final Map<String, String>? audioTracks;

  const Episode({
    required this.id,
    required this.seasonId,
    required this.episodeNumber,
    required this.title,
    required this.url,
    this.description,
    this.duration,
    this.thumbnail,
    this.subtitles,
    this.audioTracks,
  });

  @override
  List<Object?> get props => [id, seasonId, episodeNumber, title, url];
}