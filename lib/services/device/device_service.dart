import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'package:rose_player/domain/entities/playlist_entities.dart';

class DeviceService {
  final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();
  
  Future<DeviceInfo> getDeviceInfo() async {
    String deviceName = 'Unknown Device';
    String deviceModel = 'Unknown Model';
    String osVersion = 'Unknown OS';
    
    try {
      if (Platform.isAndroid) {
        final androidInfo = await _deviceInfo.androidInfo;
        deviceName = androidInfo.brand;
        deviceModel = androidInfo.model;
        osVersion = 'Android ${androidInfo.version.release}';
      } else if (Platform.isIOS) {
        final iosInfo = await _deviceInfo.iosInfo;
        deviceName = iosInfo.name ?? 'iOS Device';
        deviceModel = iosInfo.model ?? 'iPhone';
        osVersion = 'iOS ${iosInfo.systemVersion}';
      }
    } catch (e) {
      print('Error getting device info: $e');
    }
    
    final packageInfo = await PackageInfo.fromPlatform();
    final appVersion = packageInfo.version;
    
    final deviceId = await generateDeviceId();
    
    return DeviceInfo(
      deviceId: deviceId,
      deviceName: deviceName,
      deviceModel: deviceModel,
      osVersion: osVersion,
      appVersion: appVersion,
      firstLaunchDate: DateTime.now(),
    );
  }
  
  Future<String> generateDeviceId() async {
    try {
      String deviceIdentifier = '';
      
      if (Platform.isAndroid) {
        final androidInfo = await _deviceInfo.androidInfo;
        deviceIdentifier = '${androidInfo.brand}_${androidInfo.model}_${androidInfo.androidId}';
      } else if (Platform.isIOS) {
        final iosInfo = await _deviceInfo.iosInfo;
        deviceIdentifier = '${iosInfo.name}_${iosInfo.model}_${iosInfo.identifierForVendor}';
      }
      
      // Create a hash of the device identifier
      final bytes = utf8.encode(deviceIdentifier);
      final digest = sha256.convert(bytes);
      
      return digest.toString().substring(0, 16).toUpperCase();
    } catch (e) {
      print('Error generating device ID: $e');
      // Fallback to timestamp-based ID
      return DateTime.now().millisecondsSinceEpoch.toString().substring(8);
    }
  }
  
  String generateActivationCode() {
    // Generate a 6-digit activation code
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final code = (timestamp % 900000 + 100000).toString();
    return code;
  }
  
  String generateMacAddress() {
    // Generate a fake MAC address for compatibility
    final random = DateTime.now().millisecondsSinceEpoch;
    final mac = [
      '00',
      '1A',
      '2B',
      ((random >> 16) & 0xFF).toRadixString(16).padLeft(2, '0').toUpperCase(),
      ((random >> 8) & 0xFF).toRadixString(16).padLeft(2, '0').toUpperCase(),
      ((random) & 0xFF).toRadixString(16).padLeft(2, '0').toUpperCase(),
    ].join(':');
    
    return mac;
  }
  
  bool isValidActivationCode(String code) {
    // Validate activation code format (6 digits)
    final regex = RegExp(r'^\d{6}$');
    return regex.hasMatch(code);
  }
  
  bool isValidMacAddress(String mac) {
    // Validate MAC address format
    final regex = RegExp(r'^([0-9A-Fa-f]{2}[:-]){5}([0-9A-Fa-f]{2})$');
    return regex.hasMatch(mac);
  }
  
  Future<Map<String, dynamic>> getDeviceMetadata() async {
    try {
      final deviceInfo = await getDeviceInfo();
      
      return {
        'device_id': deviceInfo.deviceId,
        'device_name': deviceInfo.deviceName,
        'device_model': deviceInfo.deviceModel,
        'os_version': deviceInfo.osVersion,
        'app_version': deviceInfo.appVersion,
        'platform': Platform.operatingSystem,
        'platform_version': Platform.operatingSystemVersion,
        'timestamp': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      print('Error getting device metadata: $e');
      return {};
    }
  }
  
  bool isTablet() {
    // Simple heuristic - can be improved with screen size detection
    return false; // Placeholder implementation
  }
  
  bool isTV() {
    // Detect if running on Android TV or similar
    if (Platform.isAndroid) {
      return Platform.environment['ANDROID_TV'] == 'true';
    }
    return false;
  }
  
  String getDeviceType() {
    if (isTV()) return 'tv';
    if (isTablet()) return 'tablet';
    return 'mobile';
  }
}