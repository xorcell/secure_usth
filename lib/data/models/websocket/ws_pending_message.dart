import 'ws_message_request.dart';

class WsPendingMessage {
  final String id;
  final WsMessageRequest request;
  final DateTime createdAt;
  final int retryCount;

  WsPendingMessage({
    required this.id,
    required this.request,
    required this.createdAt,
    this.retryCount = 0,
  });

  WsPendingMessage copyWith({
    String? id,
    WsMessageRequest? request,
    DateTime? createdAt,
    int? retryCount,
  }) {
    return WsPendingMessage(
      id: id ?? this.id,
      request: request ?? this.request,
      createdAt: createdAt ?? this.createdAt,
      retryCount: retryCount ?? this.retryCount,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'request': request.toJson(),
        'createdAt': createdAt.toIso8601String(),
        'retryCount': retryCount,
      };

  factory WsPendingMessage.fromJson(Map<String, dynamic> json) {
    return WsPendingMessage(
      id: json['id'] as String,
      request: WsMessageRequest.fromJson(json['request'] as Map<String, dynamic>),
      createdAt: DateTime.parse(json['createdAt'] as String),
      retryCount: json['retryCount'] as int? ?? 0,
    );
  }
}
