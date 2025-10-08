import 'package:equatable/equatable.dart';
import 'package:rose_player/domain/entities/playlist_entities.dart';

abstract class ActivationEvent extends Equatable {
  const ActivationEvent();

  @override
  List<Object?> get props => [];
}

class LoadDeviceInfo extends ActivationEvent {
  const LoadDeviceInfo();
}

class ActivateWithM3U extends ActivationEvent {
  final String m3uUrl;

  const ActivateWithM3U(this.m3uUrl);

  @override
  List<Object?> get props => [m3uUrl];
}

class ActivateWithXtream extends ActivationEvent {
  final String serverUrl;
  final String username;
  final String password;

  const ActivateWithXtream({
    required this.serverUrl,
    required this.username,
    required this.password,
  });

  @override
  List<Object?> get props => [serverUrl, username, password];
}

class ActivateWithCode extends ActivationEvent {
  final String activationCode;

  const ActivateWithCode(this.activationCode);

  @override
  List<Object?> get props => [activationCode];
}