import 'package:dio/dio.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/errors/exceptions.dart';
import '../../models/conversation/conversation_model.dart';
import '../../models/conversation/message_model.dart';

abstract class ConversationRemoteDataSource {
  Future<List<ConversationModel>> getConversations({
    required String token,
  });

  Future<List<MessageModel>> getConversationHistory({
    required String token,
    required String username,
  });
}

class ConversationRemoteDataSourceImpl implements ConversationRemoteDataSource {
  final Dio dio;

  ConversationRemoteDataSourceImpl({required this.dio});

  @override
  Future<List<ConversationModel>> getConversations({
    required String token,
  }) async {
    try {
      final response = await dio.get(
        '${ApiConstants.baseUrl}${ApiConstants.getConversations}',
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        final conversations = data['conversations'] as List<dynamic>? ?? [];

        return conversations
            .map((c) => ConversationModel.fromJson(c as Map<String, dynamic>))
            .toList();
      } else {
        throw ServerException('failed to get conversations: ${response.statusCode}');
      }
    } on DioException catch (e) {
      if (e.response != null) {
        throw ServerException(
          e.response?.data['message'] ?? 'Failed to get conversations',
        );
      } else {
        throw ServerException('network error: ${e.message}');
      }
    } catch (e) {
      if (e is ServerException) rethrow;
      throw ServerException('unexpected error: $e'); //TODO: try to refactor exceptions i'm always writing the same things
    }
  }

  @override
  Future<List<MessageModel>> getConversationHistory({
    required String token,
    required String username,
  }) async {
    try {
      final url = ApiConstants.getConversationHistory.replaceAll(':username', username);
      final response = await dio.get(
        '${ApiConstants.baseUrl}$url',
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        final messages = data['messages'] as List<dynamic>? ?? [];

        return messages
            .map((m) => MessageModel.fromJson(m as Map<String, dynamic>))
            .toList();
      } else {
        throw ServerException('failed to get conversation history: ${response.statusCode}');
      }
    } on DioException catch (e) {
      if (e.response != null) {
        throw ServerException(
          e.response?.data['message'] ?? 'Failed to get conversation history',
        );
      } else {
        throw ServerException('network error: ${e.message}');
      }
    } catch (e) {
      if (e is ServerException) rethrow;
      throw ServerException('unexpected error: $e');
    }
  }
}
