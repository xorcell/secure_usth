import 'dart:convert';
import 'package:usth_secure/domain/repositories/conversation_repository.dart';
import 'package:usth_secure/domain/repositories/websocket_repository.dart';

import 'package:usth_secure/domain/entities/message.dart';

import 'package:usth_secure/core/utils/either.dart';
import 'package:usth_secure/core/errors/failures.dart';
import 'package:usth_secure/core/security/encryption_service.dart';


class SendMessageUseCase {
  final ConversationRepository conversationRepository;
  final WebSocketRepository wsRepository;
  
  SendMessageUseCase({
    required this.conversationRepository,
    required this.wsRepository,
  });
  
  Future<Either<Failure, Message>> call({
    required String currentUsername,
    required String currentDeviceId,
    required String recipientUsername,
    required String content,
    required EncryptionService encryptionService,
  }) async {
    print('SendMsg: to $recipientUsername');
    
    try {
      // 1. Get recipient's devices with public keys
      final devicesResult = await conversationRepository.getUserDevices(recipientUsername);
      
      final recipientDevices = await devicesResult.fold(
        (failure) {
          print('SendMsg: devices failed - ${failure.message}');
          throw Exception(failure.message);
        },
        (devices) {
          print('SendMsg: ${devices.length} device(s)');
          return devices;
        },
      );
      
      if (recipientDevices.isEmpty) {
        print('SendMsg: no devices');
        return Left(ServerFailure('Recipient has no registered devices'));
      }
      
      // 2. Take first device (matching web client behavior)
      final recipientDevice = recipientDevices.first;
      print('SendMsg: encrypting');
      
      // 3. Encrypt message
      final encryptedPayload = await encryptionService.encryptMsgForRpt(
        plaintext: content,
        recipientPublicKeyPem: recipientDevice.publicKey,
        fromUsername: currentUsername,
        fromDeviceId: currentDeviceId,
        toUsername: recipientUsername,
        toDeviceId: recipientDevice.id,
      );
      
      print('SendMsg: encrypted');
      
      // 4. Create WebSocket message
      final wsMessage = {
        'type': 'message',
        'toUsername': recipientUsername,
        'payload': encryptedPayload.toJson(),
      };
      
      print('SendMsg: sending');
      
      // 5. Send via WebSocket
      final sendResult = await wsRepository.sendMessage(jsonEncode(wsMessage));

      if (sendResult.isLeft) {
        final failure = sendResult.fold((f) => f, (_) => null)!;
        print('SendMsg: failed - ${failure.message}');
        return Left(failure);
      }

      print('SendMsg: sent');

      // 6. Create local message for UI
      final timestamp = DateTime.fromMillisecondsSinceEpoch(encryptedPayload.timestamp);
      final message = Message(
        sender: currentUsername,
        recipient: recipientUsername,
        content: content, // Store decrypted for display
        timestamp: timestamp,
        isSent: false, // Will be true when we receive 'message-sent'
      );

      // 7. Cache the sent message plaintext for later retrieval
      await conversationRepository.cacheSentMessage(
        recipientUsername,
        timestamp.toIso8601String(),
        content,
      );

      return Right(message);
    } catch (e) {
      print('SendMsg: error - $e');
      return Left(ServerFailure('Failed to send message: $e'));
    }
  }
}
