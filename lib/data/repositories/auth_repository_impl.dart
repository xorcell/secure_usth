import '../../core/errors/exceptions.dart';
import '../../core/errors/failures.dart';
import '../../core/network/network_info.dart';
import '../../core/utils/either.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/local/auth_local_datasource.dart';
import '../datasources/remote/auth_remote_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;
  final AuthLocalDataSource localDataSource;
  final NetworkInfo networkInfo;

  AuthRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.networkInfo,
  });

  @override
  Future<Either<Failure, User>> login(String username, String password) async {
    if (!await networkInfo.isConnected) {
      return Left(NetworkFailure());
    }

    try {
      final authResponse = await remoteDataSource.login(
        username: username,
        password: password,
      );

      await localDataSource.saveToken(authResponse.token);
      await localDataSource.saveUsername(authResponse.username);

      return Right(authResponse.toEntity());
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } on NetworkException {
      return Left(NetworkFailure());
    } catch (e) {
      return Left(ServerFailure('Unexpected error during login: $e'));
    }
  }

  @override
  Future<Either<Failure, User>> register(String username, String password) async {
    if (!await networkInfo.isConnected) {
      return Left(NetworkFailure());
    }

    try {
      final authResponse = await remoteDataSource.register(
        username: username,
        password: password,
      );

      await localDataSource.saveToken(authResponse.token);
      await localDataSource.saveUsername(authResponse.username);

      return Right(authResponse.toEntity());
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } on NetworkException {
      return Left(NetworkFailure());
    } catch (e) {
      return Left(ServerFailure('Unexpected error during registration: $e'));
    }
  }

  @override
  Future<Either<Failure, void>> logout() async {
    try {
      await localDataSource.clearAll();
      return Right(null);
    } on CacheException {
      return Left(CacheFailure());
    } catch (e) {
      return Left(ServerFailure('Unexpected error during logout: $e'));
    }
  }

  @override
  Future<Either<Failure, User>> getCurrentUser() async {
    try {
      final username = await localDataSource.getUsername();

      if (username == null) {
        return Left(CacheFailure());
      }

      return Right(User(username: username));
    } on CacheException {
      return Left(CacheFailure());
    } catch (e) {
      return Left(ServerFailure('Unexpected error getting current user: $e'));
    }
  }
}
