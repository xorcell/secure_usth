import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/errors/exceptions.dart';

abstract class AuthLocalDataSource {
  Future<void> saveToken(String token);
  Future<String?> getToken();
  Future<void> delToken();

  Future<void> saveUsername(String username);
  Future<String?> getUsername();
  Future<void> delUsername();

  Future<void> clearAll();
}

class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  final SharedPreferences sharedPreferences;

  static const String _tokenKey = 'auth_token';
  static const String _usernameKey = 'username';

  AuthLocalDataSourceImpl({required this.sharedPreferences});

  @override
  Future<void> saveToken(String token) async {
    try {
      await sharedPreferences.setString(_tokenKey, token);
    } catch (e) {
      throw CacheException('failed to save token: $e');
    }
  }

  @override
  Future<String?> getToken() async {
    try {
      return sharedPreferences.getString(_tokenKey);
    } catch (e) {
      throw CacheException('failed to get token: $e');
    }
  }

  @override
  Future<void> delToken() async {
    try {
      await sharedPreferences.remove(_tokenKey);
    } catch (e) {
      throw CacheException('Failed to delete token: $e');
    }
  }

  @override
  Future<void> saveUsername(String username) async {
    try {
      await sharedPreferences.setString(_usernameKey, username);
    } catch (e) {
      throw CacheException('failed to save username: $e');
    }
  }

  @override
  Future<String?> getUsername() async {
    try {
      return sharedPreferences.getString(_usernameKey);
    } catch (e) {
      throw CacheException('failed to get username: $e');
    }
  }

  @override
  Future<void> delUsername() async {
    try {
      await sharedPreferences.remove(_usernameKey);
    } catch (e) {
      throw CacheException('failed to delete username: $e');
    }
  }

  @override
  Future<void> clearAll() async {
    try {
      await delToken();
      await delUsername();
    } catch (e) {
      throw CacheException('failed to clear auth data: $e');
    }
  }
}
