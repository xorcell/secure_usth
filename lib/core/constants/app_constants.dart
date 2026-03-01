class AppConstants {
  static const String appName = 'SecureChat';
  static const int jwtExpirationDays = 7;
  static const int messageLoadLimit = 50;
  static const Duration connectionTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);
}