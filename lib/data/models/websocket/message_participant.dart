class MessageParticipant {
  final String username;
  final String deviceId;

  MessageParticipant({
    required this.username,
    required this.deviceId,
  });

  Map<String, dynamic> toJson() => {
        'username': username,
        'deviceId': deviceId,
      };

  factory MessageParticipant.fromJson(Map<String, dynamic> json) {
    return MessageParticipant(
      username: json['username'] as String,
      deviceId: json['deviceId'] as String,
    );
  }
}
