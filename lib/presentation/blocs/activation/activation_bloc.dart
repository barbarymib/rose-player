import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:rose_player/domain/entities/playlist_entities.dart';
import 'package:rose_player/domain/repositories/device_repository.dart';
import 'package:rose_player/services/device/device_service.dart';

part 'activation_event.dart';
part 'activation_state.dart';

class ActivationBloc extends Bloc<ActivationEvent, ActivationState> {
  final DeviceRepository _deviceRepository;
  final DeviceService _deviceService;

  ActivationBloc({
    required DeviceRepository deviceRepository,
    required DeviceService deviceService,
  }) : _deviceRepository = deviceRepository,
       _deviceService = deviceService,
       super(ActivationInitial()) {
    on<LoadDeviceInfo>(_onLoadDeviceInfo);
    on<ActivateWithM3U>(_onActivateWithM3U);
    on<ActivateWithXtream>(_onActivateWithXtream);
    on<ActivateWithCode>(_onActivateWithCode);
  }

  Future<void> _onLoadDeviceInfo(
    LoadDeviceInfo event,
    Emitter<ActivationState> emit,
  ) async {
    try {
      emit(ActivationLoading(deviceInfo: state.deviceInfo));
      
      final deviceInfo = await _deviceService.getDeviceInfo();
      
      emit(ActivationInitial(deviceInfo: deviceInfo));
    } catch (e) {
      emit(ActivationError(
        message: 'Failed to load device information',
        deviceInfo: state.deviceInfo,
      ));
    }
  }

  Future<void> _onActivateWithM3U(
    ActivateWithM3U event,
    Emitter<ActivationState> emit,
  ) async {
    try {
      emit(ActivationLoading(deviceInfo: state.deviceInfo));
      
      // Validate URL
      if (!event.m3uUrl.startsWith('http')) {
        throw Exception('Invalid M3U URL format');
      }
      
      // Save playlist URL
      await _deviceRepository.savePlaylistUrl(event.m3uUrl);
      
      // Mark device as activated
      await _deviceRepository.setDeviceActivated(true);
      
      emit(ActivationSuccess(deviceInfo: state.deviceInfo));
    } catch (e) {
      emit(ActivationError(
        message: 'Failed to activate with M3U URL: ${e.toString()}',
        deviceInfo: state.deviceInfo,
      ));
    }
  }

  Future<void> _onActivateWithXtream(
    ActivateWithXtream event,
    Emitter<ActivationState> emit,
  ) async {
    try {
      emit(ActivationLoading(deviceInfo: state.deviceInfo));
      
      // Validate inputs
      if (event.serverUrl.isEmpty || 
          event.username.isEmpty || 
          event.password.isEmpty) {
        throw Exception('All fields are required');
      }
      
      // Validate URL
      if (!event.serverUrl.startsWith('http')) {
        throw Exception('Invalid server URL format');
      }
      
      // Save Xtream credentials
      await _deviceRepository.saveXtreamCredentials(
        serverUrl: event.serverUrl,
        username: event.username,
        password: event.password,
      );
      
      // Mark device as activated
      await _deviceRepository.setDeviceActivated(true);
      
      emit(ActivationSuccess(deviceInfo: state.deviceInfo));
    } catch (e) {
      emit(ActivationError(
        message: 'Failed to activate with Xtream Codes: ${e.toString()}',
        deviceInfo: state.deviceInfo,
      ));
    }
  }

  Future<void> _onActivateWithCode(
    ActivateWithCode event,
    Emitter<ActivationState> emit,
  ) async {
    try {
      emit(ActivationLoading(deviceInfo: state.deviceInfo));
      
      // Validate activation code
      if (!_deviceService.isValidActivationCode(event.activationCode)) {
        throw Exception('Invalid activation code format');
      }
      
      // Mock activation code validation
      // In a real app, this would call your backend API
      if (event.activationCode.length != 6) {
        throw Exception('Activation code must be 6 digits');
      }
      
      // Save activation code
      await _deviceRepository.saveActivationCode(event.activationCode);
      
      // Mock playlist URL for demonstration
      // In a real app, this would be provided by your backend
      const mockPlaylistUrl = 'https://iptv-org.github.io/iptv/index.m3u';
      await _deviceRepository.savePlaylistUrl(mockPlaylistUrl);
      
      // Mark device as activated
      await _deviceRepository.setDeviceActivated(true);
      
      emit(ActivationSuccess(deviceInfo: state.deviceInfo));
    } catch (e) {
      emit(ActivationError(
        message: 'Failed to activate with code: ${e.toString()}',
        deviceInfo: state.deviceInfo,
      ));
    }
  }
}