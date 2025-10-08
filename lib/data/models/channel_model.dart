import 'package:rose_player/domain/entities/media_entities.dart';

class ChannelModel extends Channel {
  ChannelModel({
    required super.id,
    required super.name,
    required super.url,
    super.logo,
    super.group,
    super.epgId,
    super.properties,
    super.isAdult,
  });

  factory ChannelModel.fromJson(Map<String, dynamic> json) {
    return ChannelModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      url: json['url'] ?? '',
      logo: json['logo'],
      group: json['group'],
      epgId: json['epg_id'],
      properties: json['properties'] != null 
          ? Map<String, String>.from(json['properties'])
          : null,
      isAdult: json['is_adult'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'url': url,
      'logo': logo,
      'group': group,
      'epg_id': epgId,
      'properties': properties,
      'is_adult': isAdult,
    };
  }

  factory ChannelModel.fromM3U(Map<String, String> m3uData) {
    return ChannelModel(
      id: m3uData['tvg-id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
      name: m3uData['title'] ?? 'Unknown Channel',
      url: m3uData['url'] ?? '',
      logo: m3uData['tvg-logo'],
      group: m3uData['group-title'],
      epgId: m3uData['tvg-id'],
      properties: m3uData,
      isAdult: _isAdultContent(m3uData['group-title'] ?? ''),
    );
  }

  static bool _isAdultContent(String group) {
    final adultKeywords = ['adult', 'xxx', '18+', 'mature'];
    return adultKeywords.any((keyword) => 
      group.toLowerCase().contains(keyword));
  }
}