import 'dart:async';
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:rose_player/core/services/parental_control_service.dart';

part 'parental_controls_event.dart';
part 'parental_controls_state.dart';

class ParentalControlsBloc extends Bloc<ParentalControlsEvent, ParentalControlsState> {
  final ParentalControlService parentalControlService;

  ParentalControlsBloc({
    required this.parentalControlService,
  }) : super(const ParentalControlsInitial()) {
    on<LoadParentalControls>(_onLoadParentalControls);
    on<EnableParentalControls>(_onEnableParentalControls);
    on<DisableParentalControls>(_onDisableParentalControls);
    on<SetPinCode>(_onSetPinCode);
    on<VerifyPinCode>(_onVerifyPinCode);
    on<ChangePinCode>(_onChangePinCode);
    on<AddBlockedContent>(_onAddBlockedContent);
    on<RemoveBlockedContent>(_onRemoveBlockedContent);
    on<SetContentRating>(_onSetContentRating);
    on<SetTimeRestrictions>(_onSetTimeRestrictions);
    on<ClearTimeRestrictions>(_onClearTimeRestrictions);
    on<ResetParentalControls>(_onResetParentalControls);
  }

  Future<void> _onLoadParentalControls(
    LoadParentalControls event,
    Emitter<ParentalControlsState> emit,
  ) async {
    emit(const ParentalControlsLoading());
    
    try {
      final controls = await parentalControlService.getParentalControls();
      emit(ParentalControlsLoaded(controls: controls));
    } catch (e) {
      emit(ParentalControlsError(message: 'Failed to load parental controls: ${e.toString()}'));
    }
  }

  Future<void> _onEnableParentalControls(
    EnableParentalControls event,
    Emitter<ParentalControlsState> emit,
  ) async {
    try {
      await parentalControlService.enableParentalControls(event.pinCode);
      emit(const ParentalControlsEnabled());
      add(const LoadParentalControls());
    } catch (e) {
      emit(ParentalControlsError(message: 'Failed to enable parental controls: ${e.toString()}'));
    }
  }

  Future<void> _onDisableParentalControls(
    DisableParentalControls event,
    Emitter<ParentalControlsState> emit,
  ) async {
    try {
      final isValid = await parentalControlService.verifyPin(event.pinCode);
      if (isValid) {
        await parentalControlService.disableParentalControls();
        emit(const ParentalControlsDisabled());
        add(const LoadParentalControls());
      } else {
        emit(const ParentalControlsPinIncorrect());
      }
    } catch (e) {
      emit(ParentalControlsError(message: 'Failed to disable parental controls: ${e.toString()}'));
    }
  }

  Future<void> _onSetPinCode(
    SetPinCode event,
    Emitter<ParentalControlsState> emit,
  ) async {
    try {
      await parentalControlService.setPinCode(event.pinCode);
      emit(const ParentalControlsPinSet());
      add(const LoadParentalControls());
    } catch (e) {
      emit(ParentalControlsError(message: 'Failed to set PIN code: ${e.toString()}'));
    }
  }

  Future<void> _onVerifyPinCode(
    VerifyPinCode event,
    Emitter<ParentalControlsState> emit,
  ) async {
    try {
      final isValid = await parentalControlService.verifyPin(event.pinCode);
      if (isValid) {
        emit(const ParentalControlsPinVerified());
      } else {
        emit(const ParentalControlsPinIncorrect());
      }
    } catch (e) {
      emit(ParentalControlsError(message: 'Failed to verify PIN code: ${e.toString()}'));
    }
  }

  Future<void> _onChangePinCode(
    ChangePinCode event,
    Emitter<ParentalControlsState> emit,
  ) async {
    try {
      final isValid = await parentalControlService.verifyPin(event.oldPinCode);
      if (isValid) {
        await parentalControlService.setPinCode(event.newPinCode);
        emit(const ParentalControlsPinChanged());
        add(const LoadParentalControls());
      } else {
        emit(const ParentalControlsPinIncorrect());
      }
    } catch (e) {
      emit(ParentalControlsError(message: 'Failed to change PIN code: ${e.toString()}'));
    }
  }

  Future<void> _onAddBlockedContent(
    AddBlockedContent event,
    Emitter<ParentalControlsState> emit,
  ) async {
    try {
      await parentalControlService.addBlockedContent(event.contentId, event.contentType);
      add(const LoadParentalControls());
    } catch (e) {
      emit(ParentalControlsError(message: 'Failed to add blocked content: ${e.toString()}'));
    }
  }

  Future<void> _onRemoveBlockedContent(
    RemoveBlockedContent event,
    Emitter<ParentalControlsState> emit,
  ) async {
    try {
      await parentalControlService.removeBlockedContent(event.contentId);
      add(const LoadParentalControls());
    } catch (e) {
      emit(ParentalControlsError(message: 'Failed to remove blocked content: ${e.toString()}'));
    }
  }

  Future<void> _onSetContentRating(
    SetContentRating event,
    Emitter<ParentalControlsState> emit,
  ) async {
    try {
      await parentalControlService.setContentRating(event.rating);
      add(const LoadParentalControls());
    } catch (e) {
      emit(ParentalControlsError(message: 'Failed to set content rating: ${e.toString()}'));
    }
  }

  Future<void> _onSetTimeRestrictions(
    SetTimeRestrictions event,
    Emitter<ParentalControlsState> emit,
  ) async {
    try {
      await parentalControlService.setTimeRestrictions(event.restrictions);
      add(const LoadParentalControls());
    } catch (e) {
      emit(ParentalControlsError(message: 'Failed to set time restrictions: ${e.toString()}'));
    }
  }

  Future<void> _onClearTimeRestrictions(
    ClearTimeRestrictions event,
    Emitter<ParentalControlsState> emit,
  ) async {
    try {
      await parentalControlService.clearTimeRestrictions();
      add(const LoadParentalControls());
    } catch (e) {
      emit(ParentalControlsError(message: 'Failed to clear time restrictions: ${e.toString()}'));
    }
  }

  Future<void> _onResetParentalControls(
    ResetParentalControls event,
    Emitter<ParentalControlsState> emit,
  ) async {
    try {
      final isValid = await parentalControlService.verifyPin(event.pinCode);
      if (isValid) {
        await parentalControlService.resetToDefaults();
        emit(const ParentalControlsReset());
        add(const LoadParentalControls());
      } else {
        emit(const ParentalControlsPinIncorrect());
      }
    } catch (e) {
      emit(ParentalControlsError(message: 'Failed to reset parental controls: ${e.toString()}'));
    }
  }
}