import 'package:dartz/dartz.dart';
import 'package:rose_player/core/error/failures.dart';
import 'package:rose_player/domain/entities/playlist_entities.dart';

abstract class DeviceRepository {
  Future<Either<Failure, DeviceInfo>> getDeviceInfo();
  Future<Either<Failure, String>> generateDeviceId();
  Future<Either<Failure, void>> saveDeviceInfo(DeviceInfo deviceInfo);
  
  // Activation
  Future<Either<Failure, bool>> activateDevice(String activationCode);
  Future<Either<Failure, bool>> checkLicenseStatus();
  Future<Either<Failure, String>> getActivationCode();
  Future<Either<Failure, void>> saveActivationCode(String code);
  
  // Parental control
  Future<Either<Failure, void>> saveParentalPin(String pin);
  Future<Either<Failure, String?>> getParentalPin();
  Future<Either<Failure, bool>> verifyParentalPin(String pin);
}