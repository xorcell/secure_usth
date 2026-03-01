import 'package:usth_secure/domain/repositories/device_repository.dart';
import 'package:usth_secure/core/utils/either.dart';
import 'package:usth_secure/core/errors/failures.dart';

class RegisterDeviceUseCase {
  final DeviceRepository repository;

  RegisterDeviceUseCase(this.repository);

  Future<Either<Failure, void>> call() async {
    print('RegisterDevice: registering');
    final result = await repository.registerCurrentDevice();
    result.fold(
      (failure) => print('RegisterDevice: failed - ${failure.message}'),
      (_) => print('RegisterDevice: done'),
    );
    return result;
  }
}
