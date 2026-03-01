import 'package:usth_secure/domain/repositories/conversation_repository.dart';
import 'package:usth_secure/domain/entities/conversation.dart';
import 'package:usth_secure/core/utils/either.dart';
import 'package:usth_secure/core/errors/failures.dart';

class GetConversationsUseCase {
  final ConversationRepository repository;
  
  GetConversationsUseCase(this.repository);
  
  Future<Either<Failure, List<Conversation>>> call() async {
    print('GetConvos: fetching');
    final result = await repository.getConversations();
    result.fold(
      (failure) => print('GetConvos: failed - ${failure.message}'),
      (convs) => print('GetConvos: ${convs.length}'),
    );
    return result;
  }
}