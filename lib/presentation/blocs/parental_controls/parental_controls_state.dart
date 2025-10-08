part of 'parental_controls_bloc.dart';

abstract class ParentalControlsState extends Equatable {
  const ParentalControlsState();

  @override
  List<Object> get props => [];
}

class ParentalControlsInitial extends ParentalControlsState {
  const ParentalControlsInitial();
}

class ParentalControlsLoading extends ParentalControlsState {
  const ParentalControlsLoading();
}

class ParentalControlsLoaded extends ParentalControlsState {
  final Map<String, dynamic> controls;

  const ParentalControlsLoaded({
    required this.controls,
  });

  bool get isEnabled => controls['enabled'] ?? false;
  String? get pinCode => controls['pinCode'];
  String? get contentRating => controls['contentRating'];
  List<dynamic> get blockedContent => controls['blockedContent'] ?? [];
  Map<String, dynamic>? get timeRestrictions => controls['timeRestrictions'];
  bool get hasPin => pinCode != null && pinCode!.isNotEmpty;
  bool get hasBlockedContent => blockedContent.isNotEmpty;
  bool get hasTimeRestrictions => timeRestrictions != null && timeRestrictions!.isNotEmpty;

  @override
  List<Object> get props => [controls];
}

class ParentalControlsError extends ParentalControlsState {
  final String message;

  const ParentalControlsError({
    required this.message,
  });

  @override
  List<Object> get props => [message];
}

class ParentalControlsEnabled extends ParentalControlsState {
  const ParentalControlsEnabled();
}

class ParentalControlsDisabled extends ParentalControlsState {
  const ParentalControlsDisabled();
}

class ParentalControlsPinSet extends ParentalControlsState {
  const ParentalControlsPinSet();
}

class ParentalControlsPinVerified extends ParentalControlsState {
  const ParentalControlsPinVerified();
}

class ParentalControlsPinIncorrect extends ParentalControlsState {
  const ParentalControlsPinIncorrect();
}

class ParentalControlsPinChanged extends ParentalControlsState {
  const ParentalControlsPinChanged();
}

class ParentalControlsReset extends ParentalControlsState {
  const ParentalControlsReset();
}