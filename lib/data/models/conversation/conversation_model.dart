import '../../../domain/entities/conversation.dart';
import 'message_model.dart';

class ConversationModel {
  final String recipient;
  final List<MessageModel> messages;
  final String lastMessageTime;

  ConversationModel({
    required this.recipient,
    required this.messages,
    required this.lastMessageTime,
  });

  // TODO: Need refactoring bc shitty and based on old version
  factory ConversationModel.fromJson(Map<String, dynamic> json) {
    // Le serveur envoie 'username' au lieu de 'recipient'
    final recipient = json['username'] as String? ?? json['recipient'] as String? ?? '';

    // Le serveur envoie 'lastMessage' qui contient un seul message, pas une liste
    final List<MessageModel> messages = [];
    final lastMessageData = json['lastMessage'] as Map<String, dynamic>?;
    if (lastMessageData != null) {
      final payload = lastMessageData['payload'] as Map<String, dynamic>?;
      if (payload != null) {
        messages.add(MessageModel(
          sender: payload['from']?['username'] as String? ?? '',
          recipient: payload['to']?['username'] as String? ?? '',
          encryptedContent: payload['ciphertext'] as String? ?? '',
          timestamp: DateTime.fromMillisecondsSinceEpoch(
            lastMessageData['timestamp'] as int? ?? DateTime.now().millisecondsSinceEpoch,
          ).toIso8601String(),
          isSent: true,
          rawPayload: payload,
        ));
      }
    }

    // Si des messages sont fournis directement 
    if (json['messages'] != null) {
      final msgList = (json['messages'] as List<dynamic>?)
              ?.map((m) => MessageModel.fromJson(m as Map<String, dynamic>))
              .toList() ?? [];
      messages.addAll(msgList);
    }

    // Le timestamp du dernier message
    final lastMessageTime = lastMessageData != null
        ? DateTime.fromMillisecondsSinceEpoch(
            lastMessageData['timestamp'] as int? ?? DateTime.now().millisecondsSinceEpoch,
          ).toIso8601String()
        : json['lastMessageTime'] as String? ?? DateTime.now().toIso8601String();

    return ConversationModel(
      recipient: recipient,
      messages: messages,
      lastMessageTime: lastMessageTime,
    );
  }

  Map<String, dynamic> toJson() => {
        'recipient': recipient,
        'messages' : messages.map((m) => m.toJson()).toList(),
        'lastMessageTime': lastMessageTime,
      };

  Conversation toEntity() {
    return Conversation(
      recipient: recipient,
      messages: messages.map((m) => m.toEntity()).toList(),
      lastMessageTime: DateTime.parse(lastMessageTime),
    );
  }

  factory ConversationModel.fromEntity(Conversation conversation) {
    return ConversationModel(
      recipient: conversation.recipient,
      messages: conversation.messages.map((m) => MessageModel.fromEntity(m)).toList(),
      lastMessageTime:conversation.lastMessageTime.toIso8601String(),
    );
  }
}
