import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';
import 'package:usth_secure/core/errors/failures.dart';
import 'package:usth_secure/core/utils/either.dart';
import 'package:usth_secure/core/security/encryption_service.dart';
import 'package:usth_secure/domain/entities/device.dart';
import 'package:usth_secure/domain/entities/message.dart';
import 'package:usth_secure/domain/repositories/conversation_repository.dart';
import 'package:usth_secure/domain/repositories/websocket_repository.dart';
import 'package:usth_secure/domain/usecases/conversation/send_message_usecase.dart';
import 'package:usth_secure/data/models/websocket/encrypted_payload.dart';
import 'package:usth_secure/data/models/websocket/message_participant.dart';

import 'send_message_usecase_test.mocks.dart';

@GenerateMocks([ConversationRepository, WebSocketRepository, EncryptionService])
void main() {
  late SendMessageUseCase usecase;
  late MockConversationRepository mockConversationRepository;
  late MockWebSocketRepository mockWebSocketRepository;
  late MockEncryptionService mockEncryptionService;

  setUp(() {
    mockConversationRepository = MockConversationRepository();
    mockWebSocketRepository = MockWebSocketRepository();
    mockEncryptionService = MockEncryptionService();
    usecase = SendMessageUseCase(
      conversationRepository: mockConversationRepository,
      wsRepository: mockWebSocketRepository,
    );
  });

  const tCurrentUsername = 'currentUser';
  const tCurrentDeviceId = 'device123';
  const tRecipientUsername = 'recipientUser';
  const tContent = 'Hello World';
  const tPublicKey = 'public-key-pem';

  final tDevice = Device(
    id: 'recipient-device-1',
    username: tRecipientUsername,
    publicKey: tPublicKey,
    registeredAt: DateTime(2024, 1, 1),
  );

  final tEncryptedPayload = EncryptedPayload(
    type: 'message',
    alg: 'RSA-OAEP',
    from: MessageParticipant(username: tCurrentUsername, deviceId: tCurrentDeviceId),
    to: MessageParticipant(username: tRecipientUsername, deviceId: tDevice.id),
    wrappedKey: 'encrypted-key',
    iv: 'iv-value',
    ciphertext: 'encrypted-content',
    timestamp: DateTime(2024, 1, 1).millisecondsSinceEpoch,
  );

  group('SendMessageUseCase', () {
    test('should return Message when message is sent successfully', () async {
      // arrange
      when(mockConversationRepository.getUserDevices(any))
          .thenAnswer((_) async => Right([tDevice]));
      when(mockEncryptionService.encryptMsgForRpt(
        plaintext: anyNamed('plaintext'),
        recipientPublicKeyPem: anyNamed('recipientPublicKeyPem'),
        fromUsername: anyNamed('fromUsername'),
        fromDeviceId: anyNamed('fromDeviceId'),
        toUsername: anyNamed('toUsername'),
        toDeviceId: anyNamed('toDeviceId'),
      )).thenAnswer((_) async => tEncryptedPayload);
      when(mockWebSocketRepository.sendMessage(any))
          .thenAnswer((_) async => Right(null));

      // act
      final result = await usecase(
        currentUsername: tCurrentUsername,
        currentDeviceId: tCurrentDeviceId,
        recipientUsername: tRecipientUsername,
        content: tContent,
        encryptionService: mockEncryptionService,
      );

      // assert
      expect(result.isRight, true);
      result.fold(
        (failure) => fail('Expected Right but got Left'),
        (message) {
          expect(message.sender, tCurrentUsername);
          expect(message.recipient, tRecipientUsername);
          expect(message.content, tContent);
          expect(message.isSent, false);
        },
      );
      verify(mockConversationRepository.getUserDevices(tRecipientUsername));
      verify(mockEncryptionService.encryptMsgForRpt(
        plaintext: tContent,
        recipientPublicKeyPem: tPublicKey,
        fromUsername: tCurrentUsername,
        fromDeviceId: tCurrentDeviceId,
        toUsername: tRecipientUsername,
        toDeviceId: tDevice.id,
      ));
      verify(mockWebSocketRepository.sendMessage(any));
    });

    test('should return ServerFailure when recipient has no devices', () async {
      // arrange
      when(mockConversationRepository.getUserDevices(any))
          .thenAnswer((_) async => Right([]));

      // act
      final result = await usecase(
        currentUsername: tCurrentUsername,
        currentDeviceId: tCurrentDeviceId,
        recipientUsername: tRecipientUsername,
        content: tContent,
        encryptionService: mockEncryptionService,
      );

      // assert
      expect(result.isLeft, true);
      result.fold(
        (failure) {
          expect(failure, isA<ServerFailure>());
          expect(failure.message, contains('no registered devices'));
        },
        (_) => fail('Expected Left but got Right'),
      );
      verify(mockConversationRepository.getUserDevices(tRecipientUsername));
      verifyNever(mockEncryptionService.encryptMsgForRpt(
        plaintext: anyNamed('plaintext'),
        recipientPublicKeyPem: anyNamed('recipientPublicKeyPem'),
        fromUsername: anyNamed('fromUsername'),
        fromDeviceId: anyNamed('fromDeviceId'),
        toUsername: anyNamed('toUsername'),
        toDeviceId: anyNamed('toDeviceId'),
      ));
      verifyNever(mockWebSocketRepository.sendMessage(any));
    });

    test('should return Failure when getUserDevices fails', () async {
      // arrange
      final tFailure = ServerFailure('Failed to get devices');
      when(mockConversationRepository.getUserDevices(any))
          .thenAnswer((_) async => Left(tFailure));

      // act
      final result = await usecase(
        currentUsername: tCurrentUsername,
        currentDeviceId: tCurrentDeviceId,
        recipientUsername: tRecipientUsername,
        content: tContent,
        encryptionService: mockEncryptionService,
      );

      // assert
      expect(result.isLeft, true);
      result.fold(
        (failure) => expect(failure, isA<ServerFailure>()),
        (_) => fail('Expected Left but got Right'),
      );
      verify(mockConversationRepository.getUserDevices(tRecipientUsername));
      verifyNever(mockEncryptionService.encryptMsgForRpt(
        plaintext: anyNamed('plaintext'),
        recipientPublicKeyPem: anyNamed('recipientPublicKeyPem'),
        fromUsername: anyNamed('fromUsername'),
        fromDeviceId: anyNamed('fromDeviceId'),
        toUsername: anyNamed('toUsername'),
        toDeviceId: anyNamed('toDeviceId'),
      ));
      verifyNever(mockWebSocketRepository.sendMessage(any));
    });

    test('should return Failure when WebSocket send fails', () async {
      // arrange
      final tFailure = NetworkFailure();
      when(mockConversationRepository.getUserDevices(any))
          .thenAnswer((_) async => Right([tDevice]));
      when(mockEncryptionService.encryptMsgForRpt(
        plaintext: anyNamed('plaintext'),
        recipientPublicKeyPem: anyNamed('recipientPublicKeyPem'),
        fromUsername: anyNamed('fromUsername'),
        fromDeviceId: anyNamed('fromDeviceId'),
        toUsername: anyNamed('toUsername'),
        toDeviceId: anyNamed('toDeviceId'),
      )).thenAnswer((_) async => tEncryptedPayload);
      when(mockWebSocketRepository.sendMessage(any))
          .thenAnswer((_) async => Left(tFailure));

      // act
      final result = await usecase(
        currentUsername: tCurrentUsername,
        currentDeviceId: tCurrentDeviceId,
        recipientUsername: tRecipientUsername,
        content: tContent,
        encryptionService: mockEncryptionService,
      );

      // assert
      expect(result.isLeft, true);
      result.fold(
        (failure) => expect(failure, isA<NetworkFailure>()),
        (_) => fail('Expected Left but got Right'),
      );
      verify(mockConversationRepository.getUserDevices(tRecipientUsername));
      verify(mockEncryptionService.encryptMsgForRpt(
        plaintext: tContent,
        recipientPublicKeyPem: tPublicKey,
        fromUsername: tCurrentUsername,
        fromDeviceId: tCurrentDeviceId,
        toUsername: tRecipientUsername,
        toDeviceId: tDevice.id,
      ));
      verify(mockWebSocketRepository.sendMessage(any));
    });

    test('should use first device when recipient has multiple devices', () async {
      // arrange
      final tDevice2 = Device(
        id: 'recipient-device-2',
        username: tRecipientUsername,
        publicKey: 'another-public-key',
        registeredAt: DateTime(2024, 1, 2),
      );
      when(mockConversationRepository.getUserDevices(any))
          .thenAnswer((_) async => Right([tDevice, tDevice2]));
      when(mockEncryptionService.encryptMsgForRpt(
        plaintext: anyNamed('plaintext'),
        recipientPublicKeyPem: anyNamed('recipientPublicKeyPem'),
        fromUsername: anyNamed('fromUsername'),
        fromDeviceId: anyNamed('fromDeviceId'),
        toUsername: anyNamed('toUsername'),
        toDeviceId: anyNamed('toDeviceId'),
      )).thenAnswer((_) async => tEncryptedPayload);
      when(mockWebSocketRepository.sendMessage(any))
          .thenAnswer((_) async => Right(null));

      // act
      final result = await usecase(
        currentUsername: tCurrentUsername,
        currentDeviceId: tCurrentDeviceId,
        recipientUsername: tRecipientUsername,
        content: tContent,
        encryptionService: mockEncryptionService,
      );

      // assert
      expect(result.isRight, true);
      verify(mockConversationRepository.getUserDevices(tRecipientUsername));
      verify(mockEncryptionService.encryptMsgForRpt(
        plaintext: tContent,
        recipientPublicKeyPem: tPublicKey, // First device's key
        fromUsername: tCurrentUsername,
        fromDeviceId: tCurrentDeviceId,
        toUsername: tRecipientUsername,
        toDeviceId: tDevice.id, // First device's ID
      ));
      verify(mockWebSocketRepository.sendMessage(any));
    });
  });
}
