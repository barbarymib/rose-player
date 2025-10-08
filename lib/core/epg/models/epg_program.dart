import 'package:equatable/equatable.dart';

class EpgProgram extends Equatable {
  final String id;
  final String channelId;
  final String title;
  final String? description;
  final DateTime startTime;
  final DateTime endTime;
  final String? category;
  final String? subcategory;
  final String? rating;
  final String? language;
  final String? country;
  final String? year;
  final String? director;
  final List<String>? actors;
  final String? icon;
  final Map<String, dynamic>? metadata;

  const EpgProgram({
    required this.id,
    required this.channelId,
    required this.title,
    required this.startTime,
    required this.endTime,
    this.description,
    this.category,
    this.subcategory,
    this.rating,
    this.language,
    this.country,
    this.year,
    this.director,
    this.actors,
    this.icon,
    this.metadata,
  });

  factory EpgProgram.fromJson(Map<String, dynamic> json) {
    return EpgProgram(
      id: json['id'] ?? '',
      channelId: json['channel_id'] ?? '',
      title: json['title'] ?? '',
      description: json['description'],
      startTime: DateTime.parse(json['start_time'] ?? DateTime.now().toIso8601String()),
      endTime: DateTime.parse(json['end_time'] ?? DateTime.now().toIso8601String()),
      category: json['category'],
      subcategory: json['subcategory'],
      rating: json['rating'],
      language: json['language'],
      country: json['country'],
      year: json['year'],
      director: json['director'],
      actors: json['actors'] != null ? List<String>.from(json['actors']) : null,
      icon: json['icon'],
      metadata: json['metadata'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'channel_id': channelId,
      'title': title,
      'description': description,
      'start_time': startTime.toIso8601String(),
      'end_time': endTime.toIso8601String(),
      'category': category,
      'subcategory': subcategory,
      'rating': rating,
      'language': language,
      'country': country,
      'year': year,
      'director': director,
      'actors': actors,
      'icon': icon,
      'metadata': metadata,
    };
  }

  // Helper methods
  bool get isCurrentlyAiring {
    final now = DateTime.now();
    return now.isAfter(startTime) && now.isBefore(endTime);
  }

  bool get hasStarted => DateTime.now().isAfter(startTime);
  
  bool get hasEnded => DateTime.now().isAfter(endTime);

  Duration get duration => endTime.difference(startTime);

  Duration get timeRemaining {
    final now = DateTime.now();
    if (now.isAfter(endTime)) return Duration.zero;
    if (now.isBefore(startTime)) return duration;
    return endTime.difference(now);
  }

  double get progress {
    final now = DateTime.now();
    if (now.isAfter(endTime)) return 1.0;
    if (now.isBefore(startTime)) return 0.0;
    
    final totalDuration = duration.inSeconds;
    final elapsed = now.difference(startTime).inSeconds;
    return (elapsed / totalDuration).clamp(0.0, 1.0);
  }

  EpgProgram copyWith({
    String? id,
    String? channelId,
    String? title,
    String? description,
    DateTime? startTime,
    DateTime? endTime,
    String? category,
    String? subcategory,
    String? rating,
    String? language,
    String? country,
    String? year,
    String? director,
    List<String>? actors,
    String? icon,
    Map<String, dynamic>? metadata,
  }) {
    return EpgProgram(
      id: id ?? this.id,
      channelId: channelId ?? this.channelId,
      title: title ?? this.title,
      description: description ?? this.description,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      category: category ?? this.category,
      subcategory: subcategory ?? this.subcategory,
      rating: rating ?? this.rating,
      language: language ?? this.language,
      country: country ?? this.country,
      year: year ?? this.year,
      director: director ?? this.director,
      actors: actors ?? this.actors,
      icon: icon ?? this.icon,
      metadata: metadata ?? this.metadata,
    );
  }

  @override
  List<Object?> get props => [
    id,
    channelId,
    title,
    description,
    startTime,
    endTime,
    category,
    subcategory,
    rating,
    language,
    country,
    year,
    director,
    actors,
    icon,
    metadata,
  ];

  @override
  bool get stringify => true;
}