import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';
import 'package:usth_secure/core/errors/failures.dart';
import 'package:usth_secure/core/utils/either.dart';
import 'package:usth_secure/domain/entities/conversation.dart';
import 'package:usth_secure/domain/repositories/conversation_repository.dart';
import 'package:usth_secure/domain/usecases/conversation/get_conversations_usecase.dart';

import 'get_conversations_usecase_test.mocks.dart';

@GenerateMocks([ConversationRepository])
void main() {
  late GetConversationsUseCase usecase;
  late MockConversationRepository mockConversationRepository;

  setUp(() {
    mockConversationRepository = MockConversationRepository();
    usecase = GetConversationsUseCase(mockConversationRepository);
  });

  final tConversations = [
    Conversation(
      recipient: 'user1',
      messages: [],
      lastMessageTime: DateTime(2024, 1, 1),
    ),
    Conversation(
      recipient: 'user2',
      messages: [],
      lastMessageTime: DateTime(2024, 1, 2),
    ),
  ];

  group('GetConversationsUseCase', () {
    test('should return list of conversations when repository call is successful', () async {
      // arrange
      when(mockConversationRepository.getConversations())
          .thenAnswer((_) async => Right(tConversations));

      // act
      final result = await usecase();

      // assert
      expect(result.isRight, true);
      result.fold(
        (failure) => fail('Expected Right but got Left'),
        (conversations) => expect(conversations.length, 2),
      );
      verify(mockConversationRepository.getConversations());
      verifyNoMoreInteractions(mockConversationRepository);
    });

    test('should return empty list when no conversations exist', () async {
      // arrange
      when(mockConversationRepository.getConversations())
          .thenAnswer((_) async => Right([]));

      // act
      final result = await usecase();

      // assert
      expect(result.isRight, true);
      result.fold(
        (failure) => fail('Expected Right but got Left'),
        (conversations) => expect(conversations, isEmpty),
      );
      verify(mockConversationRepository.getConversations());
      verifyNoMoreInteractions(mockConversationRepository);
    });

    test('should return ServerFailure when repository call fails', () async {
      // arrange
      final tFailure = ServerFailure('Failed to fetch conversations');
      when(mockConversationRepository.getConversations())
          .thenAnswer((_) async => Left(tFailure));

      // act
      final result = await usecase();

      // assert
      expect(result.isLeft, true);
      result.fold(
        (failure) => expect(failure, isA<ServerFailure>()),
        (_) => fail('Expected Left but got Right'),
      );
      verify(mockConversationRepository.getConversations());
      verifyNoMoreInteractions(mockConversationRepository);
    });

    test('should return NetworkFailure when there is a network error', () async {
      // arrange
      final tFailure = NetworkFailure();
      when(mockConversationRepository.getConversations())
          .thenAnswer((_) async => Left(tFailure));

      // act
      final result = await usecase();

      // assert
      expect(result.isLeft, true);
      result.fold(
        (failure) => expect(failure, isA<NetworkFailure>()),
        (_) => fail('Expected Left but got Right'),
      );
      verify(mockConversationRepository.getConversations());
      verifyNoMoreInteractions(mockConversationRepository);
    });

    test('should return CacheFailure when cache access fails', () async {
      // arrange
      final tFailure = CacheFailure();
      when(mockConversationRepository.getConversations())
          .thenAnswer((_) async => Left(tFailure));

      // act
      final result = await usecase();

      // assert
      expect(result.isLeft, true);
      result.fold(
        (failure) => expect(failure, isA<CacheFailure>()),
        (_) => fail('Expected Left but got Right'),
      );
      verify(mockConversationRepository.getConversations());
      verifyNoMoreInteractions(mockConversationRepository);
    });
  });
}
