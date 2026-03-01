import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';
import 'package:usth_secure/core/errors/failures.dart';
import 'package:usth_secure/core/utils/either.dart';
import 'package:usth_secure/domain/repositories/auth_repository.dart';
import 'package:usth_secure/domain/usecases/auth/logout_usecase.dart';

import 'logout_usecase_test.mocks.dart';

@GenerateMocks([AuthRepository])
void main() {
  late LogoutUseCase usecase;
  late MockAuthRepository mockAuthRepository;

  setUp(() {
    mockAuthRepository = MockAuthRepository();
    usecase = LogoutUseCase(mockAuthRepository);
  });

  group('LogoutUseCase', () {
    test('should return void when logout is successful', () async {
      // arrange
      when(mockAuthRepository.logout())
          .thenAnswer((_) async => Right(null));

      // act
      final result = await usecase();

      // assert
      result.fold(
        (failure) => fail('Expected Right but got Left'),
        (_) => {}, // Success
      );
      verify(mockAuthRepository.logout());
      verifyNoMoreInteractions(mockAuthRepository);
    });

    test('should return ServerFailure when logout fails', () async {
      // arrange
      final tFailure = ServerFailure('Logout failed');
      when(mockAuthRepository.logout())
          .thenAnswer((_) async => Left(tFailure));

      // act
      final result = await usecase();

      // assert
      expect(result.isLeft, true);
      result.fold(
        (failure) => expect(failure, isA<ServerFailure>()),
        (_) => fail('Expected Left but got Right'),
      );
      verify(mockAuthRepository.logout());
      verifyNoMoreInteractions(mockAuthRepository);
    });

    test('should return NetworkFailure when there is a network error', () async {
      // arrange
      final tFailure = NetworkFailure();
      when(mockAuthRepository.logout())
          .thenAnswer((_) async => Left(tFailure));

      // act
      final result = await usecase();

      // assert
      expect(result.isLeft, true);
      result.fold(
        (failure) => expect(failure, isA<NetworkFailure>()),
        (_) => fail('Expected Left but got Right'),
      );
      verify(mockAuthRepository.logout());
      verifyNoMoreInteractions(mockAuthRepository);
    });
  });
}
