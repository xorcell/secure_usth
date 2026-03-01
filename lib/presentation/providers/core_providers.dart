import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:usth_secure/core/constants/api_constants.dart';
import 'package:usth_secure/core/network/network_info.dart';
import 'package:usth_secure/core/security/encryption_service.dart';
import 'package:usth_secure/core/security/encryption_service_impl.dart';
import 'package:usth_secure/core/security/key_manager.dart';
import 'package:usth_secure/core/utils/device_info_helper.dart';

// External dependencies
final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(BaseOptions(
    baseUrl: ApiConstants.baseUrl,
    connectTimeout: Duration(seconds: 30),
    receiveTimeout: Duration(seconds: 30),
  ));
  
  // Add interceptors for JWT token
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('jwt_token');
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
          print('Dio: auth header added');
        }
        handler.next(options);
      },
      onError: (error, handler) {
        print('Dio error: ${error.message}');
        handler.next(error);
      },
    ),
  );
  
  return dio;
});

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('SharedPreferences must be initialized in main()');
});

final secureStorageProvider = Provider<FlutterSecureStorage>((ref) {
  return const FlutterSecureStorage();
});

final connectivityProvider = Provider<Connectivity>((ref) {
  return Connectivity();
});

// Core services
final networkInfoProvider = Provider<NetworkInfo>((ref) {
  return NetworkInfoImpl(connectivity: ref.read(connectivityProvider));
});

final encryptionServiceProvider = Provider<EncryptionService>((ref) {
  return EncryptionServiceImpl(secureStorage: ref.read(secureStorageProvider));
});

final keyManagerProvider = Provider<KeyManager>((ref) {
  return KeyManager(encryptionService: ref.read(encryptionServiceProvider));
});

// Device ID provider
final deviceIdProvider = FutureProvider<String>((ref) async {
  return await DeviceInfoHelper.getOrCreateDeviceId();
});
