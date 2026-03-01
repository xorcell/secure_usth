import 'package:usth_secure/domain/repositories/conversation_repository.dart';
import 'package:usth_secure/domain/entities/message.dart';
import 'package:usth_secure/core/utils/either.dart';
import 'package:usth_secure/core/errors/failures.dart';
class GetConversationHistoryUseCase {
  final ConversationRepository repository;
  
  GetConversationHistoryUseCase(this.repository);
  
  Future<Either<Failure, List<Message>>> call(String recipientUsername) async {
    print('GetHistory: fetching $recipientUsername');
    final result = await repository.getConversationHistory(recipientUsername);
    result.fold(
      (failure) => print('GetHistory: failed - ${failure.message}'),
      (msgs) => print('GetHistory: ${msgs.length} messages'),
    );
    return result;
  }
}