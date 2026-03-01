import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';
import 'package:usth_secure/core/errors/failures.dart';
import 'package:usth_secure/core/utils/either.dart';
import 'package:usth_secure/domain/entities/user.dart';
import 'package:usth_secure/domain/repositories/auth_repository.dart';
import 'package:usth_secure/domain/repositories/device_repository.dart';
import 'package:usth_secure/domain/usecases/auth/register_usecase.dart';

import 'register_usecase_test.mocks.dart';

@GenerateMocks([AuthRepository, DeviceRepository])
void main() {
  late RegisterUseCase usecase;
  late MockAuthRepository mockAuthRepository;
  late MockDeviceRepository mockDeviceRepository;

  setUp(() {
    mockAuthRepository = MockAuthRepository();
    mockDeviceRepository = MockDeviceRepository();
    usecase = RegisterUseCase(
      authRepository: mockAuthRepository,
      deviceRepository: mockDeviceRepository,
    );
  });

  const tUsername = 'newuser';
  const tPassword = 'newpassword';
  final tUser = User(username: tUsername);

  group('RegisterUseCase', () {
    test('should return User when registration and device registration are successful', () async {
      // arrange
      when(mockAuthRepository.register(any, any))
          .thenAnswer((_) async => Right(tUser));
      when(mockDeviceRepository.registerCurrentDevice())
          .thenAnswer((_) async => Right(null));

      // act
      final result = await usecase(username: tUsername, password: tPassword);

      // assert
      expect(result.isRight, true);
      result.fold(
        (failure) => fail('Expected Right but got Left'),
        (user) => expect(user.username, tUsername),
      );
      verify(mockAuthRepository.register(tUsername, tPassword));
      verify(mockDeviceRepository.registerCurrentDevice());
      verifyNoMoreInteractions(mockAuthRepository);
      verifyNoMoreInteractions(mockDeviceRepository);
    });

    test('should return ServerFailure when registration fails', () async {
      // arrange
      final tFailure = ServerFailure('Username already exists');
      when(mockAuthRepository.register(any, any))
          .thenAnswer((_) async => Left(tFailure));

      // act
      final result = await usecase(username: tUsername, password: tPassword);

      // assert
      expect(result.isLeft, true);
      result.fold(
        (failure) => expect(failure, isA<ServerFailure>()),
        (_) => fail('Expected Left but got Right'),
      );
      verify(mockAuthRepository.register(tUsername, tPassword));
      verifyNever(mockDeviceRepository.registerCurrentDevice());
      verifyNoMoreInteractions(mockAuthRepository);
    });

    test('should return Failure when registration succeeds but device registration fails', () async {
      // arrange
      final tFailure = ServerFailure('Device registration failed');
      when(mockAuthRepository.register(any, any))
          .thenAnswer((_) async => Right(tUser));
      when(mockDeviceRepository.registerCurrentDevice())
          .thenAnswer((_) async => Left(tFailure));

      // act
      final result = await usecase(username: tUsername, password: tPassword);

      // assert
      expect(result.isLeft, true);
      result.fold(
        (failure) => expect(failure, isA<ServerFailure>()),
        (_) => fail('Expected Left but got Right'),
      );
      verify(mockAuthRepository.register(tUsername, tPassword));
      verify(mockDeviceRepository.registerCurrentDevice());
    });

    test('should return NetworkFailure when there is a network error', () async {
      // arrange
      final tFailure = NetworkFailure();
      when(mockAuthRepository.register(any, any))
          .thenAnswer((_) async => Left(tFailure));

      // act
      final result = await usecase(username: tUsername, password: tPassword);

      // assert
      expect(result.isLeft, true);
      result.fold(
        (failure) => expect(failure, isA<NetworkFailure>()),
        (_) => fail('Expected Left but got Right'),
      );
      verify(mockAuthRepository.register(tUsername, tPassword));
      verifyNever(mockDeviceRepository.registerCurrentDevice());
    });
  });
}
