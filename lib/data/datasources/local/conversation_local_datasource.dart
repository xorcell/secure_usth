import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/errors/exceptions.dart';
import '../../models/conversation/conversation_model.dart';
import '../../models/conversation/message_model.dart';

abstract class ConversationLocalDataSource {
  Future<void> cacheConversations(List<ConversationModel> conversations);
  Future<List<ConversationModel>> getCachedConversations();

  Future<void> cacheMessages(String recipient, List<MessageModel> messages);
  Future<List<MessageModel>> getCachedMessages(String recipient);

  Future<void> addMessage(String recipient, MessageModel message);

  /// Cache a sent message with its plaintext content for later retrieval
  Future<void> cacheSentMessage(String recipient, String timestamp, String plaintext);
  /// get the plaintext content for a sent message
  Future<String?> getSentMessagePlaintext(String recipient, String timestamp);
  Future<void> clearCache();
}

class ConversationLocalDataSourceImpl implements ConversationLocalDataSource {
  final SharedPreferences sharedPreferences;
  static const String _conversationsKey = 'cached_conversations';
  static const String _messagesKeyPrefix = 'cached_messages_';
  static const String _sentMessagesKeyPrefix = 'sent_messages_';
  ConversationLocalDataSourceImpl({required this.sharedPreferences});

  @override
  Future<void> cacheConversations(List<ConversationModel> conversations) async {
    try {
      final jsonList = conversations.map((c) => c.toJson()).toList();
      await sharedPreferences.setString(_conversationsKey, jsonEncode(jsonList));
    } catch (e) {
      throw CacheException('failed to cache conversations: $e');
    }
  }

  @override
  Future<List<ConversationModel>> getCachedConversations() async {
    try {
      final jsonString = sharedPreferences.getString(_conversationsKey);
      if (jsonString == null) return [];

      final jsonList = jsonDecode(jsonString) as List<dynamic>;
      return jsonList
          .map((json) => ConversationModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw CacheException('Failed to get cached conversations: $e');
    }
  }

  @override
  Future<void> cacheMessages(String recipient, List<MessageModel> messages) async {
    try {
      final key = '$_messagesKeyPrefix$recipient';
      final jsonList = messages.map((m) => m.toJson()).toList();
      await sharedPreferences.setString(key, jsonEncode(jsonList));
    } catch (e) {
      throw CacheException('Failed to cache messages: $e');
    }
  }

  @override
  Future<List<MessageModel>> getCachedMessages(String recipient) async {
    try {
      final key = '$_messagesKeyPrefix$recipient';
      final jsonString = sharedPreferences.getString(key);
      if (jsonString == null) return [];

      final jsonList = jsonDecode(jsonString) as List<dynamic>;
      return jsonList
          .map((json) => MessageModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw CacheException('Failed to get cached messages: $e');
    }
  }

  @override
  Future<void> addMessage(String recipient, MessageModel message) async {
    try {
      final messages = await getCachedMessages(recipient);
      messages.add(message);
      await cacheMessages(recipient, messages);
    } catch (e) {
      throw CacheException('Failed to add message: $e');
    }
  }

  /// Normalize timestamp to milliseconds since epoch for consistent key matching
  int _normalizeTimestamp(String timestamp) {
    try {
      return DateTime.parse(timestamp).millisecondsSinceEpoch;
    } catch (e) {
      return 0;
    }
  }

  @override
  Future<void> cacheSentMessage(String recipient, String timestamp, String plaintext) async {
    try {
      final key = '$_sentMessagesKeyPrefix$recipient';
      final jsonString = sharedPreferences.getString(key);
      Map<String, String> sentMessages = {};

      if (jsonString != null) {
        final decoded = jsonDecode(jsonString) as Map<String, dynamic>;
        sentMessages = decoded.map((k, v) => MapEntry(k, v.toString()));
      }

      // Use milliseconds as key for consistent matching
      final normalizedKey = _normalizeTimestamp(timestamp).toString();
      sentMessages[normalizedKey] = plaintext;
      await sharedPreferences.setString(key, jsonEncode(sentMessages));
      print('Cached sent message: key=$normalizedKey');
    } catch (e) {
      throw CacheException('Failed to cache sent message: $e');
    }
  }

  @override
  Future<String?> getSentMessagePlaintext(String recipient, String timestamp) async {
    try {
      final key = '$_sentMessagesKeyPrefix$recipient';
      final jsonString = sharedPreferences.getString(key);
      if (jsonString == null) return null;

      final decoded = jsonDecode(jsonString) as Map<String, dynamic>;
      final targetMs = _normalizeTimestamp(timestamp);

      // First try exact match
      final exactKey = targetMs.toString();
      if (decoded.containsKey(exactKey)) {
        return decoded[exactKey] as String?;
      }

      // Try fuzzy match within 10 seconds window
      for (final entry in decoded.entries) {
        final cachedMs = int.tryParse(entry.key) ?? 0;
        if ((cachedMs - targetMs).abs() < 10000) {
          print('Fuzzy match: cached=$cachedMs target=$targetMs');
          return entry.value as String?;
        }
      }

      print('No cache match for timestamp: $targetMs');
      return null;
    } catch (e) {
      return null;
    }
  }

  @override
  Future<void> clearCache() async {
    try {
      final keys = sharedPreferences.getKeys();
      for (final key in keys) {
        if (key == _conversationsKey ||
            key.startsWith(_messagesKeyPrefix) ||
            key.startsWith(_sentMessagesKeyPrefix)) {
          await sharedPreferences.remove(key);
        }
      }
    } catch (e) {
      throw CacheException('Failed to clear cache: $e');
    }
  }
}
