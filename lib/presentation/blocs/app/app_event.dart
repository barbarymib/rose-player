import 'package:equatable/equatable.dart';

abstract class AppEvent extends Equatable {
  const AppEvent();

  @override
  List<Object?> get props => [];
}

class AppStarted extends AppEvent {
  const AppStarted();
}

class CheckActivationStatus extends AppEvent {
  const CheckActivationStatus();
}

class LogoutRequested extends AppEvent {
  const LogoutRequested();
}