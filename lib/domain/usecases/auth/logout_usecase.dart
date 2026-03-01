import 'package:usth_secure/domain/repositories/auth_repository.dart';

import 'package:usth_secure/core/utils/either.dart';
import 'package:usth_secure/core/errors/failures.dart';


class LogoutUseCase {
  final AuthRepository repository;
  
  LogoutUseCase(this.repository);
  
  Future<Either<Failure, void>> call() async {
    print('Logout: starting');
    final result = await repository.logout();
    result.fold(
      (failure) => print('Logout: failed - ${failure.message}'),
      (_) => print('Logout: done'),
    );
    return result;
  }
}