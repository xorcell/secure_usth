class ApiConstants {

  
  static const String baseUrl = 'http://89.187.7.253:3000';
  static const String wsUrl = 'ws://89.187.7.253:3000';
  
  static const String login = '/api/auth/login';
  static const String register = '/api/auth/register';
  static const String registerDevice = '/api/devices/register';
  static const String getDevices = '/api/devices';
  static const String getUserPublicKeys = '/api/users/:username/public-keys';
  static const String getConversations = '/api/conversations';
  static const String getConversationHistory = '/api/conversations/:username';
  static const String health = '/api/health';
  static const String websocket = '/ws';

  
}