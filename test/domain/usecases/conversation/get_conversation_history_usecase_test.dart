import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';
import 'package:usth_secure/core/errors/failures.dart';
import 'package:usth_secure/core/utils/either.dart';
import 'package:usth_secure/domain/entities/message.dart';
import 'package:usth_secure/domain/repositories/conversation_repository.dart';
import 'package:usth_secure/domain/usecases/conversation/get_conversation_history_usecase.dart';

import 'get_conversation_history_usecase_test.mocks.dart';

@GenerateMocks([ConversationRepository])
void main() {
  late GetConversationHistoryUseCase usecase;
  late MockConversationRepository mockConversationRepository;

  setUp(() {
    mockConversationRepository = MockConversationRepository();
    usecase = GetConversationHistoryUseCase(mockConversationRepository);
  });

  const tRecipientUsername = 'user1';
  final tMessages = [
    Message(
      sender: 'currentUser',
      recipient: tRecipientUsername,
      content: 'Hello',
      timestamp: DateTime(2024, 1, 1, 10, 0),
      isSent: true,
    ),
    Message(
      sender: tRecipientUsername,
      recipient: 'currentUser',
      content: 'Hi',
      timestamp: DateTime(2024, 1, 1, 10, 1),
      isSent: true,
    ),
  ];

  group('GetConversationHistoryUseCase', () {
    test('should return list of messages when repository call is successful', () async {
      // arrange
      when(mockConversationRepository.getConversationHistory(any))
          .thenAnswer((_) async => Right(tMessages));

      // act
      final result = await usecase(tRecipientUsername);

      // assert
      expect(result.isRight, true);
      result.fold(
        (failure) => fail('Expected Right but got Left'),
        (messages) => expect(messages.length, 2),
      );
      verify(mockConversationRepository.getConversationHistory(tRecipientUsername));
      verifyNoMoreInteractions(mockConversationRepository);
    });

    test('should return empty list when no messages exist', () async {
      // arrange
      when(mockConversationRepository.getConversationHistory(any))
          .thenAnswer((_) async => Right([]));

      // act
      final result = await usecase(tRecipientUsername);

      // assert
      expect(result.isRight, true);
      result.fold(
        (failure) => fail('Expected Right but got Left'),
        (messages) => expect(messages, isEmpty),
      );
      verify(mockConversationRepository.getConversationHistory(tRecipientUsername));
      verifyNoMoreInteractions(mockConversationRepository);
    });

    test('should return ServerFailure when repository call fails', () async {
      // arrange
      final tFailure = ServerFailure('Failed to fetch conversation history');
      when(mockConversationRepository.getConversationHistory(any))
          .thenAnswer((_) async => Left(tFailure));

      // act
      final result = await usecase(tRecipientUsername);

      // assert
      expect(result.isLeft, true);
      result.fold(
        (failure) => expect(failure, isA<ServerFailure>()),
        (_) => fail('Expected Left but got Right'),
      );
      verify(mockConversationRepository.getConversationHistory(tRecipientUsername));
      verifyNoMoreInteractions(mockConversationRepository);
    });

    test('should return NetworkFailure when there is a network error', () async {
      // arrange
      final tFailure = NetworkFailure();
      when(mockConversationRepository.getConversationHistory(any))
          .thenAnswer((_) async => Left(tFailure));

      // act
      final result = await usecase(tRecipientUsername);

      // assert
      expect(result.isLeft, true);
      result.fold(
        (failure) => expect(failure, isA<NetworkFailure>()),
        (_) => fail('Expected Left but got Right'),
      );
      verify(mockConversationRepository.getConversationHistory(tRecipientUsername));
      verifyNoMoreInteractions(mockConversationRepository);
    });

    test('should return CacheFailure when cache access fails', () async {
      // arrange
      final tFailure = CacheFailure();
      when(mockConversationRepository.getConversationHistory(any))
          .thenAnswer((_) async => Left(tFailure));

      // act
      final result = await usecase(tRecipientUsername);

      // assert
      expect(result.isLeft, true);
      result.fold(
        (failure) => expect(failure, isA<CacheFailure>()),
        (_) => fail('Expected Left but got Right'),
      );
      verify(mockConversationRepository.getConversationHistory(tRecipientUsername));
      verifyNoMoreInteractions(mockConversationRepository);
    });
  });
}
