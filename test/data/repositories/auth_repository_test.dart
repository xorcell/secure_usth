import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';
import 'package:usth_secure/core/errors/exceptions.dart';
import 'package:usth_secure/core/errors/failures.dart';
import 'package:usth_secure/core/network/network_info.dart';
import 'package:usth_secure/data/datasources/local/auth_local_datasource.dart';
import 'package:usth_secure/data/datasources/remote/auth_remote_datasource.dart';
import 'package:usth_secure/data/models/auth/auth_response_model.dart';
import 'package:usth_secure/data/repositories/auth_repository_impl.dart';
import 'package:usth_secure/domain/entities/user.dart';

// Generate mocks
@GenerateMocks([
  AuthRemoteDataSource,
  AuthLocalDataSource,
  NetworkInfo,
])
import 'auth_repository_test.mocks.dart';

void main() {
  late AuthRepositoryImpl repository;
  late MockAuthRemoteDataSource mockRemoteDataSource;
  late MockAuthLocalDataSource mockLocalDataSource;
  late MockNetworkInfo mockNetworkInfo;

  setUp(() {
    mockRemoteDataSource = MockAuthRemoteDataSource();
    mockLocalDataSource = MockAuthLocalDataSource();
    mockNetworkInfo = MockNetworkInfo();

    repository = AuthRepositoryImpl(
      remoteDataSource: mockRemoteDataSource,
      localDataSource: mockLocalDataSource,
      networkInfo: mockNetworkInfo,
    );
  });

  group('login', () {
    const username = 'testuser';
    const password = 'testpass123';
    const token = 'test-jwt-token';

    final authResponse = AuthResponseModel(
      token: token,
      username: username,
    );

    test('should return User when login is successful', () async {
      // Arrange
      when(mockNetworkInfo.isConnected).thenAnswer((_) async => true);
      when(mockRemoteDataSource.login(
        username: username,
        password: password,
      )).thenAnswer((_) async => authResponse);
      when(mockLocalDataSource.saveToken(token)).thenAnswer((_) async => {});
      when(mockLocalDataSource.saveUsername(username)).thenAnswer((_) async => {});

      // Act
      final result = await repository.login(username, password);

      // Assert
      expect(result.isRight, true);
      result.fold(
        (failure) => fail('Should not return failure'),
        (user) {
          expect(user, isA<User>());
          expect(user.username, equals(username));
        },
      );

      verify(mockNetworkInfo.isConnected);
      verify(mockRemoteDataSource.login(username: username, password: password));
      verify(mockLocalDataSource.saveToken(token));
      verify(mockLocalDataSource.saveUsername(username));
    });

    test('should return NetworkFailure when device has no internet', () async {
      // Arrange
      when(mockNetworkInfo.isConnected).thenAnswer((_) async => false);

      // Act
      final result = await repository.login(username, password);

      // Assert
      expect(result.isLeft, true);
      result.fold(
        (failure) => expect(failure, isA<NetworkFailure>()),
        (_) => fail('Should not return success'),
      );

      verify(mockNetworkInfo.isConnected);
      verifyNever(mockRemoteDataSource.login(username: username, password: password));
    });

    test('should return ServerFailure when login fails', () async {
      // Arrange
      when(mockNetworkInfo.isConnected).thenAnswer((_) async => true);
      when(mockRemoteDataSource.login(
        username: username,
        password: password,
      )).thenThrow(ServerException('Invalid credentials'));

      // Act
      final result = await repository.login(username, password);

      // Assert
      expect(result.isLeft, true);
      result.fold(
        (failure) {
          expect(failure, isA<ServerFailure>());
          expect(failure.message, contains('Invalid credentials'));
        },
        (_) => fail('Should not return success'),
      );
    });
  });

  group('getCurrentUser', () {
    const username = 'testuser';

    test('should return User when username is cached', () async {
      // Arrange
      when(mockLocalDataSource.getUsername()).thenAnswer((_) async => username);

      // Act
      final result = await repository.getCurrentUser();

      // Assert
      expect(result.isRight, true);
      result.fold(
        (failure) => fail('Should not return failure'),
        (user) {
          expect(user, isA<User>());
          expect(user.username, equals(username));
        },
      );

      verify(mockLocalDataSource.getUsername());
    });

    test('should return CacheFailure when no username is cached', () async {
      // Arrange
      when(mockLocalDataSource.getUsername()).thenAnswer((_) async => null);

      // Act
      final result = await repository.getCurrentUser();

      // Assert
      expect(result.isLeft, true);
      result.fold(
        (failure) => expect(failure, isA<CacheFailure>()),
        (_) => fail('Should not return success'),
      );
    });
  });

  group('logout', () {
    test('should clear all local data on logout', () async {
      // Arrange
      when(mockLocalDataSource.clearAll()).thenAnswer((_) async => {});

      // Act
      final result = await repository.logout();

      // Assert
      expect(result.isRight, true);
      verify(mockLocalDataSource.clearAll());
    });
  });
}
