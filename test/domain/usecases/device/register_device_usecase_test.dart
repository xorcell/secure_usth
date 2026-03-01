import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';
import 'package:usth_secure/core/errors/failures.dart';
import 'package:usth_secure/core/utils/either.dart';
import 'package:usth_secure/domain/repositories/device_repository.dart';
import 'package:usth_secure/domain/usecases/device/register_device_usecase.dart';

import 'register_device_usecase_test.mocks.dart';

@GenerateMocks([DeviceRepository])
void main() {
  late RegisterDeviceUseCase usecase;
  late MockDeviceRepository mockDeviceRepository;

  setUp(() {
    mockDeviceRepository = MockDeviceRepository();
    usecase = RegisterDeviceUseCase(mockDeviceRepository);
  });

  group('RegisterDeviceUseCase', () {
    test('should return void when device registration is successful', () async {
      // arrange
      when(mockDeviceRepository.registerCurrentDevice())
          .thenAnswer((_) async => Right(null));

      // act
      final result = await usecase();

      // assert
      result.fold(
        (failure) => fail('Expected Right but got Left'),
        (_) => {}, // Success
      );
      verify(mockDeviceRepository.registerCurrentDevice());
      verifyNoMoreInteractions(mockDeviceRepository);
    });

    test('should return ServerFailure when device registration fails', () async {
      // arrange
      final tFailure = ServerFailure('Device registration failed');
      when(mockDeviceRepository.registerCurrentDevice())
          .thenAnswer((_) async => Left(tFailure));

      // act
      final result = await usecase();

      // assert
      expect(result.isLeft, true);
      result.fold(
        (failure) => expect(failure, isA<ServerFailure>()),
        (_) => fail('Expected Left but got Right'),
      );
      verify(mockDeviceRepository.registerCurrentDevice());
      verifyNoMoreInteractions(mockDeviceRepository);
    });

    test('should return NetworkFailure when there is a network error', () async {
      // arrange
      final tFailure = NetworkFailure();
      when(mockDeviceRepository.registerCurrentDevice())
          .thenAnswer((_) async => Left(tFailure));

      // act
      final result = await usecase();

      // assert
      expect(result.isLeft, true);
      result.fold(
        (failure) => expect(failure, isA<NetworkFailure>()),
        (_) => fail('Expected Left but got Right'),
      );
      verify(mockDeviceRepository.registerCurrentDevice());
      verifyNoMoreInteractions(mockDeviceRepository);
    });

    test('should return ServerFailure when device already exists', () async {
      // arrange
      final tFailure = ServerFailure('Device already registered');
      when(mockDeviceRepository.registerCurrentDevice())
          .thenAnswer((_) async => Left(tFailure));

      // act
      final result = await usecase();

      // assert
      expect(result.isLeft, true);
      result.fold(
        (failure) => expect(failure, isA<ServerFailure>()),
        (_) => fail('Expected Left but got Right'),
      );
      verify(mockDeviceRepository.registerCurrentDevice());
      verifyNoMoreInteractions(mockDeviceRepository);
    });
  });
}
