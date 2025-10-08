import 'package:equatable/equatable.dart';

class FavoriteModel extends Equatable {
  final String id;
  final String title;
  final String? description;
  final String? thumbnailUrl;
  final String? streamUrl;
  final String type; // 'channel', 'movie', 'series'
  final DateTime addedAt;
  final Map<String, dynamic>? metadata;

  const FavoriteModel({
    required this.id,
    required this.title,
    this.description,
    this.thumbnailUrl,
    this.streamUrl,
    required this.type,
    required this.addedAt,
    this.metadata,
  });

  factory FavoriteModel.fromJson(Map<String, dynamic> json) {
    return FavoriteModel(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      thumbnailUrl: json['thumbnailUrl'] as String?,
      streamUrl: json['streamUrl'] as String?,
      type: json['type'] as String,
      addedAt: DateTime.parse(json['addedAt'] as String),
      metadata: json['metadata'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'thumbnailUrl': thumbnailUrl,
      'streamUrl': streamUrl,
      'type': type,
      'addedAt': addedAt.toIso8601String(),
      'metadata': metadata,
    };
  }

  FavoriteModel copyWith({
    String? id,
    String? title,
    String? description,
    String? thumbnailUrl,
    String? streamUrl,
    String? type,
    DateTime? addedAt,
    Map<String, dynamic>? metadata,
  }) {
    return FavoriteModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      streamUrl: streamUrl ?? this.streamUrl,
      type: type ?? this.type,
      addedAt: addedAt ?? this.addedAt,
      metadata: metadata ?? this.metadata,
    );
  }

  @override
  List<Object?> get props => [
        id,
        title,
        description,
        thumbnailUrl,
        streamUrl,
        type,
        addedAt,
        metadata,
      ];

  @override
  bool get stringify => true;
}