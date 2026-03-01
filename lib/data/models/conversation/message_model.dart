import '../../../domain/entities/message.dart';

class MessageModel {
  final String sender;
  final String recipient;
  final String encryptedContent;
  final String timestamp;
  final bool isSent;
  final Map<String, dynamic>? rawPayload; // Pour le déchiffrement

  MessageModel({
    required this.sender,
    required this.recipient,
    required this.encryptedContent,
    required this.timestamp,
    this.isSent = false,
    this.rawPayload,
  });

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    // Format du serveur: {from: "username", to: "username", payload: {...}, timestamp: 123}
    if (json['from'] != null && json['to'] != null && json['payload'] != null) {
      final payload = json['payload'] as Map<String, dynamic>;
      final timestampValue = json['timestamp'] as int?;

      return MessageModel(
        sender: json['from'] as String? ?? '',
        recipient: json['to'] as String? ?? '',
        encryptedContent: payload['ciphertext'] as String? ?? '',
        timestamp: timestampValue != null
            ? DateTime.fromMillisecondsSinceEpoch(timestampValue).toIso8601String()
            : DateTime.now().toIso8601String(),
        isSent: true,
        rawPayload: payload, // Stocker le payload complet pour le déchiffrement
      );
    }

    // Format alternatif (pour rétro-compatibilité)
    return MessageModel(
      sender: json['senderId'] as String? ?? json['sender_id'] as String? ?? json['sender'] as String? ?? '',
      recipient: json['recipientId'] as String? ?? json['recipient_id'] as String? ?? json['recipient'] as String? ?? '',
      encryptedContent: json['encryptedContent'] as String? ?? json['encrypted_content'] as String? ?? json['content'] as String? ?? '',
      timestamp: json['timestamp'] as String? ?? DateTime.now().toIso8601String(),
      isSent: json['isSent'] as bool? ?? json['is_sent'] as bool? ?? false,
      rawPayload: null,
    );
  }

  Map<String, dynamic> toJson() => {
        'senderId': sender,
        'recipientId': recipient,
        'encryptedContent': encryptedContent,
        'timestamp': timestamp,
        'isSent': isSent,
      };

  Message toEntity() {
    return Message(
      sender: sender,
      recipient: recipient,
      content: encryptedContent,
      timestamp: DateTime.parse(timestamp),
      isSent: isSent,
    );
  }

  factory MessageModel.fromEntity(Message message) {
    return MessageModel(
      sender: message.sender,
      recipient: message.recipient,
      encryptedContent: message.content,
      timestamp: message.timestamp.toIso8601String(),
      isSent: message.isSent,
    );
  }
}
