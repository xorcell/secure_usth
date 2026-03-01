import 'package:usth_secure/core/errors/failures.dart';
import 'package:usth_secure/domain/entities/device.dart';
import 'package:usth_secure/core/utils/either.dart';

abstract class DeviceRepository {
  Future<Either<Failure, void>> registerDevice(String deviceId, String publicKey);
  Future<Either<Failure, List<Device>>> getDevices();
  Future<Either<Failure, void>> registerCurrentDevice();
}
