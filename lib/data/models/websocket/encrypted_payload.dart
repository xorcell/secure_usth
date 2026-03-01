import 'message_participant.dart';

class EncryptedPayload {
  final String type;
  final String alg;
  final MessageParticipant from;
  final MessageParticipant to;
  final String wrappedKey;
  final String iv;
  final String ciphertext;
  final int timestamp;

  EncryptedPayload({
    required this.type,
    required this.alg,
    required this.from,
    required this.to,
    required this.wrappedKey,
    required this.iv,
    required this.ciphertext,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'type': type,
        'alg': alg,
        'from': from.toJson(),
        'to': to.toJson(),
        'wrappedKey': wrappedKey,
        'iv': iv,
        'ciphertext': ciphertext,
        'timestamp': timestamp,
      };

  factory EncryptedPayload.fromJson(Map<String, dynamic> json) {
    return EncryptedPayload(
      type: json['type'] as String,
      alg: json['alg'] as String,
      from: MessageParticipant.fromJson(json['from'] as Map<String, dynamic>),
      to: MessageParticipant.fromJson(json['to'] as Map<String, dynamic>),
      wrappedKey: json['wrappedKey'] as String,
      iv: json['iv'] as String,
      ciphertext: json['ciphertext'] as String,
      timestamp: json['timestamp'] as int,
    );
  }
}
