part of 'parental_controls_bloc.dart';

abstract class ParentalControlsEvent extends Equatable {
  const ParentalControlsEvent();

  @override
  List<Object> get props => [];
}

class LoadParentalControls extends ParentalControlsEvent {
  const LoadParentalControls();
}

class EnableParentalControls extends ParentalControlsEvent {
  final String pinCode;

  const EnableParentalControls(this.pinCode);

  @override
  List<Object> get props => [pinCode];
}

class DisableParentalControls extends ParentalControlsEvent {
  final String pinCode;

  const DisableParentalControls(this.pinCode);

  @override
  List<Object> get props => [pinCode];
}

class SetPinCode extends ParentalControlsEvent {
  final String pinCode;

  const SetPinCode(this.pinCode);

  @override
  List<Object> get props => [pinCode];
}

class VerifyPinCode extends ParentalControlsEvent {
  final String pinCode;

  const VerifyPinCode(this.pinCode);

  @override
  List<Object> get props => [pinCode];
}

class ChangePinCode extends ParentalControlsEvent {
  final String oldPinCode;
  final String newPinCode;

  const ChangePinCode({
    required this.oldPinCode,
    required this.newPinCode,
  });

  @override
  List<Object> get props => [oldPinCode, newPinCode];
}

class AddBlockedContent extends ParentalControlsEvent {
  final String contentId;
  final String contentType;

  const AddBlockedContent({
    required this.contentId,
    required this.contentType,
  });

  @override
  List<Object> get props => [contentId, contentType];
}

class RemoveBlockedContent extends ParentalControlsEvent {
  final String contentId;

  const RemoveBlockedContent(this.contentId);

  @override
  List<Object> get props => [contentId];
}

class SetContentRating extends ParentalControlsEvent {
  final String rating;

  const SetContentRating(this.rating);

  @override
  List<Object> get props => [rating];
}

class SetTimeRestrictions extends ParentalControlsEvent {
  final Map<String, dynamic> restrictions;

  const SetTimeRestrictions(this.restrictions);

  @override
  List<Object> get props => [restrictions];
}

class ClearTimeRestrictions extends ParentalControlsEvent {
  const ClearTimeRestrictions();
}

class ResetParentalControls extends ParentalControlsEvent {
  final String pinCode;

  const ResetParentalControls(this.pinCode);

  @override
  List<Object> get props => [pinCode];
}