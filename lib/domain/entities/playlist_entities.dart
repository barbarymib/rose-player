import 'package:equatable/equatable.dart';

class Playlist extends Equatable {
  final String id;
  final String name;
  final String type; // 'm3u' or 'xtream'
  final String url;
  final String? username;
  final String? password;
  final DateTime createdAt;
  final DateTime? lastUpdated;
  final bool isActive;

  const Playlist({
    required this.id,
    required this.name,
    required this.type,
    required this.url,
    this.username,
    this.password,
    required this.createdAt,
    this.lastUpdated,
    this.isActive = true,
  });

  @override
  List<Object?> get props => [id, name, type, url];

  Playlist copyWith({
    String? id,
    String? name,
    String? type,
    String? url,
    String? username,
    String? password,
    DateTime? createdAt,
    DateTime? lastUpdated,
    bool? isActive,
  }) {
    return Playlist(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      url: url ?? this.url,
      username: username ?? this.username,
      password: password ?? this.password,
      createdAt: createdAt ?? this.createdAt,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      isActive: isActive ?? this.isActive,
    );
  }
}

class EPGProgram extends Equatable {
  final String id;
  final String channelId;
  final String title;
  final String? description;
  final DateTime startTime;
  final DateTime endTime;
  final String? category;
  final String? icon;

  const EPGProgram({
    required this.id,
    required this.channelId,
    required this.title,
    required this.startTime,
    required this.endTime,
    this.description,
    this.category,
    this.icon,
  });

  @override
  List<Object?> get props => [id, channelId, title, startTime, endTime];

  bool get isCurrentlyAiring {
    final now = DateTime.now();
    return now.isAfter(startTime) && now.isBefore(endTime);
  }

  bool get isUpcoming {
    return DateTime.now().isBefore(startTime);
  }

  String get duration {
    final duration = endTime.difference(startTime);
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    return '${minutes}m';
  }
}

class DeviceInfo extends Equatable {
  final String deviceId;
  final String deviceName;
  final String deviceModel;
  final String osVersion;
  final String appVersion;
  final DateTime firstLaunchDate;

  const DeviceInfo({
    required this.deviceId,
    required this.deviceName,
    required this.deviceModel,
    required this.osVersion,
    required this.appVersion,
    required this.firstLaunchDate,
  });

  @override
  List<Object?> get props => [deviceId];
}