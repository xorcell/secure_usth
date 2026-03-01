import '../../core/errors/exceptions.dart';
import '../../core/errors/failures.dart';
import '../../core/network/network_info.dart';
import '../../core/utils/either.dart';
import '../../core/security/encryption_service.dart';
import '../../core/utils/device_info_helper.dart';
import '../../domain/entities/conversation.dart';
import '../../domain/entities/device.dart';
import '../../domain/entities/message.dart';
import '../../domain/repositories/conversation_repository.dart';
import '../datasources/local/auth_local_datasource.dart';
import '../datasources/local/conversation_local_datasource.dart';
import '../datasources/remote/conversation_remote_datasource.dart';
import '../datasources/remote/device_remote_datasource.dart';
import '../models/websocket/encrypted_payload.dart';
import '../models/conversation/message_model.dart';
import '../models/conversation/conversation_model.dart';

class ConversationRepositoryImpl implements ConversationRepository {
  final ConversationRemoteDataSource remoteDataSource;
  final ConversationLocalDataSource localDataSource;
  final DeviceRemoteDataSource deviceRemoteDataSource;
  final AuthLocalDataSource authLocalDataSource;
  final NetworkInfo networkInfo;
  final EncryptionService encryptionService;

  ConversationRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.deviceRemoteDataSource,
    required this.authLocalDataSource,
    required this.networkInfo,
    required this.encryptionService,
  });

  @override
  Future<Either<Failure, List<Conversation>>> getConversations() async {
    try {
      if (await networkInfo.isConnected) {
        final token = await authLocalDataSource.getToken();
        if (token == null) {
          return Left(ServerFailure('No authentication token found'));
        }

        final conversationModels = await remoteDataSource.getConversations(
          token: token,
        );

        final conversations = await _decryptConversations(conversationModels);

        await localDataSource.cacheConversations(conversationModels);

        return Right(conversations);
      } else {
        final cachedModels = await localDataSource.getCachedConversations();
        final conversations = await _decryptConversations(cachedModels);
        return Right(conversations);
      }
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } on NetworkException {
      return Left(NetworkFailure());
    } on CacheException {
      return Left(CacheFailure());
    } catch (e) {
      return Left(ServerFailure('Unexpected error getting conversations: $e'));
    }
  }

  Future<List<Conversation>> _decryptConversations(List<ConversationModel> models) async {
    final List<Conversation> decryptedConversations = [];

    for (final model in models) {
      final decryptedMessages = await _decryptMessages(model.messages);
      decryptedConversations.add(Conversation(
        recipient: model.recipient,
        messages: decryptedMessages,
        lastMessageTime: DateTime.parse(model.lastMessageTime),
      ));
    }

    return decryptedConversations;
  }

  @override
  Future<Either<Failure, List<Message>>> getConversationHistory(
      String recipientUsername) async {
    try {
      if (await networkInfo.isConnected) {
        final token = await authLocalDataSource.getToken();
        if (token == null) {
          return Left(ServerFailure('No authentication token found'));
        }

        final messageModels = await remoteDataSource.getConversationHistory(
          token: token,
          username: recipientUsername,
        );

        // Déchiffrer les messages
        final messages = await _decryptMessages(messageModels);

        await localDataSource.cacheMessages(recipientUsername, messageModels);

        return Right(messages);
      } else {
        final cachedModels = await localDataSource.getCachedMessages(recipientUsername);
        final messages = await _decryptMessages(cachedModels);
        return Right(messages);
      }
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } on NetworkException {
      return Left(NetworkFailure());
    } on CacheException {
      return Left(CacheFailure());
    } catch (e) {
      return Left(ServerFailure('Unexpected error getting conversation history: $e'));
    }
  }

  Future<List<Message>> _decryptMessages(List<MessageModel> messageModels) async {
    final deviceId = await DeviceInfoHelper.getOrCreateDeviceId();
    final List<Message> decryptedMessages = [];

    for (final model in messageModels) {
      try {
        String content = model.encryptedContent;

        // Si le message a un payload complet, on peut le déchiffrer
        if (model.rawPayload != null) {
          final payload = EncryptedPayload.fromJson(model.rawPayload!);

          // Déchiffrer seulement si c'est un message qu'on a reçu
          final currentUsername = await authLocalDataSource.getUsername();
          if (payload.to.username == currentUsername) {
            try {
              content = await encryptionService.decryptMsg(
                payload: payload,
                deviceId: deviceId,
              );
              print('Decrypted: $content');
            } catch (e) {
              print('Decrypt failed: $e');
              content = '[Encrypted message]';
            }
          } else {
            // Message qu'on a envoyé - essayer de récupérer le plaintext du cache local
            final cachedPlaintext = await localDataSource.getSentMessagePlaintext(
              model.recipient,
              model.timestamp,
            );
            if (cachedPlaintext != null) {
              content = cachedPlaintext;
              print('From cache: $content');
            } else {
              content = '[Sent message]';
            }
          }
        }

        decryptedMessages.add(Message(
          sender: model.sender,
          recipient: model.recipient,
          content: content,
          timestamp: DateTime.parse(model.timestamp),
          isSent: model.isSent,
        ));
      } catch (e) {
        print('Message error: $e');
        // En cas d'erreur, ajouter le message sans déchiffrement
        decryptedMessages.add(model.toEntity());
      }
    }

    return decryptedMessages;
  }

  @override
  Future<Either<Failure, List<Device>>> getUserDevices(String username) async {
    if (!await networkInfo.isConnected) {
      return Left(NetworkFailure());
    }

    try {
      final token = await authLocalDataSource.getToken();
      if (token == null) {
        return Left(ServerFailure('No authentication token found'));
      }

      final devicesMap = await deviceRemoteDataSource.getUserPublicKeys(
        token: token,
        username: username,
      );

      final devices = devicesMap.entries.map((entry) {
        return Device(
          id: entry.key,
          username: username,
          publicKey: entry.value,
          registeredAt: DateTime.now(),
        );
      }).toList();

      return Right(devices);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } on NetworkException {
      return Left(NetworkFailure());
    } catch (e) {
      return Left(ServerFailure('Unexpected error getting user devices: $e'));
    }
  }

  @override
  Future<void> cacheSentMessage(String recipient, String timestamp, String plaintext) async {
    await localDataSource.cacheSentMessage(recipient, timestamp, plaintext);
  }
}
