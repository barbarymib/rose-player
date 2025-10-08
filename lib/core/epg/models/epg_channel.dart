import 'package:equatable/equatable.dart';

class EpgChannel extends Equatable {
  final String id;
  final String name;
  final String? logo;
  final String? streamUrl;
  final String? category;
  final Map<String, dynamic>? metadata;

  const EpgChannel({
    required this.id,
    required this.name,
    this.logo,
    this.streamUrl,
    this.category,
    this.metadata,
  });

  factory EpgChannel.fromJson(Map<String, dynamic> json) {
    return EpgChannel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      logo: json['logo'],
      streamUrl: json['stream_url'],
      category: json['category'],
      metadata: json['metadata'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'logo': logo,
      'stream_url': streamUrl,
      'category': category,
      'metadata': metadata,
    };
  }

  EpgChannel copyWith({
    String? id,
    String? name,
    String? logo,
    String? streamUrl,
    String? category,
    Map<String, dynamic>? metadata,
  }) {
    return EpgChannel(
      id: id ?? this.id,
      name: name ?? this.name,
      logo: logo ?? this.logo,
      streamUrl: streamUrl ?? this.streamUrl,
      category: category ?? this.category,
      metadata: metadata ?? this.metadata,
    );
  }

  @override
  List<Object?> get props => [id, name, logo, streamUrl, category, metadata];

  @override
  bool get stringify => true;
}