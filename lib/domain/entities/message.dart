class Message {
  final String sender;
  final String recipient;
  final String content; 
  final DateTime timestamp;
  final bool isSent;

  Message({
    required this.sender,
    required this.recipient,
    required this.content,
    required this.timestamp,
    this.isSent = false,
  });

  Message copyWith({
    String? id,
    String? senderId,
    String? recipientId,
    String? content,
    DateTime? timestamp,
    bool? isSent,
  }) {
    return Message(
      sender: senderId ?? this.sender,
      recipient: recipientId ?? this.recipient,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
      isSent: isSent ?? this.isSent,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Message && runtimeType == other.runtimeType;

  @override
  int get hashCode => sender.hashCode ^ timestamp.hashCode;

  @override
  String toString() => 'Message(from: $sender, to: $recipient, sent: $isSent)';
}