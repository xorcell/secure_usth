import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/datasources/remote/device_remote_datasource.dart';
import '../../data/repositories/device_repository_impl.dart';
import '../../domain/repositories/device_repository.dart';
import '../../domain/usecases/device/register_device_usecase.dart';
import 'core_providers.dart';
import 'auth_providers.dart';

// Data sources
final deviceRemoteDataSourceProvider = Provider<DeviceRemoteDataSource>((ref) {
  return DeviceRemoteDataSourceImpl(dio: ref.read(dioProvider));
});

// Repository
final deviceRepositoryProvider = Provider<DeviceRepository>((ref) {
  return DeviceRepositoryImpl(
    remoteDataSource: ref.read(deviceRemoteDataSourceProvider),
    authLocalDataSource: ref.read(authLocalDataSourceProvider),
    networkInfo: ref.read(networkInfoProvider),
    keyManager: ref.read(keyManagerProvider),
  );
});

// Use cases
final registerDeviceUseCaseProvider = Provider<RegisterDeviceUseCase>((ref) {
  return RegisterDeviceUseCase(ref.read(deviceRepositoryProvider));
});