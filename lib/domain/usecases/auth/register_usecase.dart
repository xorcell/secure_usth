import 'package:usth_secure/domain/repositories/auth_repository.dart';
import 'package:usth_secure/domain/repositories/device_repository.dart';
import 'package:usth_secure/domain/entities/user.dart';
import 'package:usth_secure/core/utils/either.dart';
import 'package:usth_secure/core/errors/failures.dart';
class RegisterUseCase {
  final AuthRepository authRepository;
  final DeviceRepository deviceRepository;
  
  RegisterUseCase({
    required this.authRepository,
    required this.deviceRepository,
  });
  
  Future<Either<Failure, User>> call({
    required String username,
    required String password,
  }) async {
    print('Register: $username');
    
    // 1. Register account (no email required)
    final registerResult = await authRepository.register(username, password);
    
    return registerResult.fold(
      (failure) {
        print('Register: failed - ${failure.message}');
        return Left(failure);
      },
      (user) async {
        print('Register: ok ${user.username}');
        
        // 2. Register device with public key (automatic)
        print('Register: device');
        final deviceResult = await deviceRepository.registerCurrentDevice();
        
        return deviceResult.fold(
          (failure) {
            print('Register: device failed - ${failure.message}');
            return Left(failure);
          },
          (_) {
            print('Register: device ok');
            return Right(user);
          },
        );
      },
    );
  }
}
