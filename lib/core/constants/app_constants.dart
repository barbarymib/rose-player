class AppConstants {
  static const String appName = 'Rose Player';
  static const String appVersion = '1.0.0';
  static const String developer = 'Rose Technology';
  static const String supportEmail = 'support@rosetechnology.com';
  
  // Storage keys
  static const String keyDeviceId = 'device_id';
  static const String keyPlaylistData = 'playlist_data';
  static const String keyUserPreferences = 'user_preferences';
  static const String keyFavorites = 'favorites';
  static const String keyParentalPin = 'parental_pin';
  static const String keyActivationCode = 'activation_code';
  
  // API endpoints (mock)
  static const String baseUrl = 'https://api.rosetechnology.com';
  static const String activateDeviceEndpoint = '/api/activate-device';
  static const String checkLicenseEndpoint = '/api/check-license';
  static const String getPlaylistEndpoint = '/api/playlist/{device_id}';
  
  // Player constants
  static const int bufferDuration = 30000;
  static const int maxBufferDuration = 60000;
  static const int seekDuration = 10000;
  
  // EPG constants
  static const int epgCacheDuration = 3600000; // 1 hour
  static const int epgUpdateInterval = 300000; // 5 minutes
  
  // Categories
  static const List<String> adultCategories = [
    'Adult',
    'XXX',
    '18+',
    'Mature',
  ];
}