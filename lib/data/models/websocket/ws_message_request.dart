import 'encrypted_payload.dart';

class WsMessageRequest {
  final String type;
  final String toUsername;
  final EncryptedPayload payload;

  WsMessageRequest({
    required this.type,
    required this.toUsername,
    required this.payload,
  });

  Map<String, dynamic> toJson() => {
        'type': type,
        'toUsername': toUsername,
        'payload': payload.toJson(),
      };

  factory WsMessageRequest.fromJson(Map<String, dynamic> json) {
    return WsMessageRequest(
      type: json['type'] as String,
      toUsername: json['toUsername'] as String,
      payload: EncryptedPayload.fromJson(json['payload'] as Map<String, dynamic>),
    );
  }
}
