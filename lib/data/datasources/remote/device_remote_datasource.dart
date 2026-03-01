import 'package:dio/dio.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/errors/exceptions.dart';

abstract class DeviceRemoteDataSource {
  Future<void> registerDevice({
    required String token,
    required String deviceId,
    required String publicKey,
    required String deviceName,
  });

  Future<Map<String, String>> getUserPublicKeys({
    required String token,
    required String username,
  });
}

class DeviceRemoteDataSourceImpl implements DeviceRemoteDataSource {
  final Dio dio;

  DeviceRemoteDataSourceImpl({required this.dio});

  @override
  Future<void> registerDevice({
    required String token,
    required String deviceId,
    required String publicKey,
    required String deviceName,
  }) async {
    try {
      final response = await dio.post(
        '${ApiConstants.baseUrl}${ApiConstants.registerDevice}',
        data: {
          'deviceId': deviceId,
          'publicKey': publicKey,
          'deviceName': deviceName,
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data as Map<String, dynamic>;
        if (data['ok'] != true) {
          throw ServerException('device registration failed: ${data['message'] ?? 'Unknown error'}');
        }
      } else {
        throw ServerException('device registration failed: ${response.statusCode}');
      }
    } on DioException catch (e) {
      if (e.response != null) {
        throw ServerException(
          e.response?.data['message'] ?? 'Device registration failed',
        );
      } else {
        throw ServerException('network error: ${e.message}');
      }
    } catch (e) {
      if (e is ServerException) rethrow;
      throw ServerException('unexpected error: $e');
    }
  }

  @override
  Future<Map<String, String>> getUserPublicKeys({
    required String token,
    required String username,
  }) async {
    try {
      final url = ApiConstants.getUserPublicKeys.replaceAll(':username', username);
      final response = await dio.get(
        '${ApiConstants.baseUrl}$url',
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        final devices = data['devices'] as Map<String, dynamic>;
        return devices.map(
          (key, value) => MapEntry(key, value.toString()),
        );
      } else {
        throw ServerException('failed to get user public keys: ${response.statusCode}');
      }
    } on DioException catch (e) {
      if (e.response != null) {
        throw ServerException(
          e.response?.data['message'] ?? 'Failed to get user public keys',
        );
      } else {
        throw ServerException('network error: ${e.message}');
      }
    } catch (e) {
      if (e is ServerException) rethrow;
      throw ServerException('unexpected error: $e');
    }
  }
}
