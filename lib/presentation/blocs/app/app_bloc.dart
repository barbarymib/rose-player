import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:rose_player/domain/repositories/device_repository.dart';
import 'package:rose_player/presentation/blocs/activation/activation_bloc.dart';

part 'app_event.dart';
part 'app_state.dart';

class AppBloc extends Bloc<AppEvent, AppState> {
  final DeviceRepository _deviceRepository;

  AppBloc({
    required DeviceRepository deviceRepository,
  }) : _deviceRepository = deviceRepository,
       super(AppInitial()) {
    on<CheckActivationStatus>(_onCheckActivationStatus);
    on<AppStarted>(_onAppStarted);
    on<LogoutRequested>(_onLogoutRequested);
  }

  Future<void> _onCheckActivationStatus(
    CheckActivationStatus event,
    Emitter<AppState> emit,
  ) async {
    try {
      emit(AppLoading());
      
      final isActivated = await _deviceRepository.isDeviceActivated();
      
      if (isActivated) {
        emit(AppActivated());
      } else {
        emit(AppNotActivated());
      }
    } catch (e) {
      emit(AppError(message: 'Failed to check activation status'));
    }
  }

  Future<void> _onAppStarted(
    AppStarted event,
    Emitter<AppState> emit,
  ) async {
    add(CheckActivationStatus());
  }

  Future<void> _onLogoutRequested(
    LogoutRequested event,
    Emitter<AppState> emit,
  ) async {
    try {
      await _deviceRepository.clearActivationData();
      emit(AppNotActivated());
    } catch (e) {
      emit(AppError(message: 'Failed to logout'));
    }
  }
}