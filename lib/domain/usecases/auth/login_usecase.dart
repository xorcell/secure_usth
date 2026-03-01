import 'package:usth_secure/domain/repositories/auth_repository.dart';
import 'package:usth_secure/domain/repositories/device_repository.dart';
import 'package:usth_secure/domain/entities/user.dart';
import 'package:usth_secure/core/utils/either.dart';
import 'package:usth_secure/core/errors/failures.dart';




class LoginUseCase {
  final AuthRepository authRepository;
  final DeviceRepository deviceRepository;
  
  LoginUseCase({
    required this.authRepository,
    required this.deviceRepository,
  });
  
  Future<Either<Failure, User>> call({
    required String username,
    required String password,
  }) async {
    print('Login: $username');
    
    // 1. Login to get JWT
    final loginResult = await authRepository.login(username, password);
    
    return loginResult.fold(
      (failure) {
        print('Login: failed - ${failure.message}');
        return Left(failure);
      },
      (user) async {
        print('Login: ok ${user.username}');
        
        // 2. Register device with public key (automatic)
        print('Login: registering device');
        final deviceResult = await deviceRepository.registerCurrentDevice();
        
        return deviceResult.fold(
          (failure) {
            print('Login: device failed - ${failure.message}');
            return Left(failure);
          },
          (_) {
            print('Login: device ok');
            return Right(user);
          },
        );
      },
    );
  }
}