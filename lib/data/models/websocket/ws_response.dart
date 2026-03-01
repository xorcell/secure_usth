import 'encrypted_payload.dart';

class WsResponse {
  final String type;
  final String? status;
  final String? to;
  final int? deliveredTo;
  final EncryptedPayload? payload;

  WsResponse({
    required this.type,
    this.status,
    this.to,
    this.deliveredTo,
    this.payload,
  });

  factory WsResponse.fromJson(Map<String, dynamic> json) {
    final type = json['type'] as String;

    if (type == 'identified') {
      return WsResponse(
        type: type,
        status: json['status'] as String?,
      );
    } else if (type == 'message-sent') {
      return WsResponse(
        type: type,
        to: json['to'] as String?,
        deliveredTo: json['deliveredTo'] as int?,
      );
    } else if (type == 'message.payload') {
      return WsResponse(
        type: type,
        payload: EncryptedPayload.fromJson(json),
      );
    }

    return WsResponse(type: type);
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{'type': type};
    if (status != null) data['status'] = status;
    if (to != null) data['to'] = to;
    if (deliveredTo != null) data['deliveredTo'] = deliveredTo;
    if (payload != null) data.addAll(payload!.toJson());
    return data;
  }
}
