import 'package:usth_secure/core/errors/failures.dart';
import 'package:usth_secure/domain/entities/message.dart';
import 'package:usth_secure/core/utils/either.dart';
import 'package:usth_secure/domain/entities/conversation.dart';
import 'package:usth_secure/domain/entities/device.dart';



abstract class ConversationRepository {
  Future<Either<Failure, List<Conversation>>> getConversations();
  Future<Either<Failure, List<Message>>> getConversationHistory(String recipientUsername);
  Future<Either<Failure, List<Device>>> getUserDevices(String username);
  Future<void> cacheSentMessage(String recipient, String timestamp, String plaintext);
}