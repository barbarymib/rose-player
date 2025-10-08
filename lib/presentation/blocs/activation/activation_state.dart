import 'package:equatable/equatable.dart';
import 'package:rose_player/domain/entities/playlist_entities.dart';

abstract class ActivationState extends Equatable {
  final DeviceInfo? deviceInfo;

  const ActivationState({this.deviceInfo});

  @override
  List<Object?> get props => [deviceInfo];
}

class ActivationInitial extends ActivationState {
  const ActivationInitial({DeviceInfo? deviceInfo}) : super(deviceInfo: deviceInfo);
}

class ActivationLoading extends ActivationState {
  const ActivationLoading({DeviceInfo? deviceInfo}) : super(deviceInfo: deviceInfo);
}

class ActivationSuccess extends ActivationState {
  const ActivationSuccess({DeviceInfo? deviceInfo}) : super(deviceInfo: deviceInfo);
}

class ActivationError extends ActivationState {
  final String message;

  const ActivationError({
    required this.message,
    DeviceInfo? deviceInfo,
  }) : super(deviceInfo: deviceInfo);

  @override
  List<Object?> get props => [message, deviceInfo];
}