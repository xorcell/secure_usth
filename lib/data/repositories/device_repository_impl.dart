import '../../core/errors/exceptions.dart';
import '../../core/errors/failures.dart';
import '../../core/network/network_info.dart';
import '../../core/security/key_manager.dart';
import '../../core/utils/device_info_helper.dart';
import '../../core/utils/either.dart';
import '../../domain/entities/device.dart';
import '../../domain/repositories/device_repository.dart';
import '../datasources/local/auth_local_datasource.dart';
import '../datasources/remote/device_remote_datasource.dart';

class DeviceRepositoryImpl implements DeviceRepository {
  final DeviceRemoteDataSource remoteDataSource;
  final AuthLocalDataSource authLocalDataSource;
  final NetworkInfo networkInfo;
  final KeyManager keyManager;

  DeviceRepositoryImpl({
    required this.remoteDataSource,
    required this.authLocalDataSource,
    required this.networkInfo,
    required this.keyManager,
  });

  @override
  Future<Either<Failure, void>> registerDevice(
      String deviceId, String publicKey) async {
    if (!await networkInfo.isConnected) {
      return Left(NetworkFailure());
    }

    try {
      final token = await authLocalDataSource.getToken();
      if (token == null) {
        return Left(ServerFailure('No authentication token found'));
      }

      const deviceName = 'Flutter App';

      await remoteDataSource.registerDevice(
        token: token,
        deviceId: deviceId,
        publicKey: publicKey,
        deviceName: deviceName,
      );

      return Right(null);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } on NetworkException {
      return Left(NetworkFailure());
    } catch (e) {
      return Left(ServerFailure('Unexpected error during device registration: $e'));
    }
  }

  @override
  Future<Either<Failure, List<Device>>> getDevices() async {
    if (!await networkInfo.isConnected) {
      return Left(NetworkFailure());
    }

    try {
      final token = await authLocalDataSource.getToken();
      if (token == null) {
        return Left(ServerFailure('No authentication token found'));
      }

      final username = await authLocalDataSource.getUsername();
      if (username == null) {
        return Left(ServerFailure('No username found'));
      }

      final devicesMap = await remoteDataSource.getUserPublicKeys(
        token: token,
        username: username,
      );

      final devices = devicesMap.entries.map((entry) {
        return Device(
          id: entry.key,
          username: username,
          publicKey: entry.value,
          registeredAt: DateTime.now(),
        );
      }).toList();

      return Right(devices);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } on NetworkException {
      return Left(NetworkFailure());
    } catch (e) {
      return Left(ServerFailure('Unexpected error getting devices: $e'));
    }
  }

  @override
  Future<Either<Failure, void>> registerCurrentDevice() async {
    try {
      final deviceId = await DeviceInfoHelper.getOrCreateDeviceId();

      final keyPair = await keyManager.initKeysForDevice(deviceId);

      return await registerDevice(deviceId, keyPair.publicKey);
    } catch (e) {
      return Left(ServerFailure('Failed to register current device: $e'));
    }
  }
}
