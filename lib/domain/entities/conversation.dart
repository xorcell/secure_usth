import 'message.dart';

class Conversation {
  final String recipient;
  final List<Message> messages;
  final DateTime lastMessageTime;

  Conversation({
    required this.recipient,
    required this.messages,
    required this.lastMessageTime,
  });

  Conversation copyWith({
    String? recipient,
    List<Message>? messages,
    DateTime? lastMessageTime,
  }) {
    return Conversation(
      recipient: recipient ?? this.recipient,
      messages: messages ?? this.messages,
      lastMessageTime: lastMessageTime ?? this.lastMessageTime,
    );
  }
   @override
  String toString() => 'Conversation(with: $recipient, messages: ${messages.length})';
}