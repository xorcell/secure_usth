import '../../../domain/entities/device.dart';

class DeviceInfoModel {
  final String id;
  final String username;
  final String publicKey;
  final String registeredAt;

  DeviceInfoModel({
    required this.id,
    required this.username,
    required this.publicKey,
    required this.registeredAt,
  });

  factory DeviceInfoModel.fromJson(Map<String, dynamic> json) {
    return DeviceInfoModel(
      id: json['id'] as String? ?? json['deviceId'] as String,
      username: json['username'] as String,
      publicKey: json['publicKey'] as String,
      registeredAt: json['registeredAt'] as String? ?? json['registered_at'] as String? ?? DateTime.now().toIso8601String(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'publicKey': publicKey,
        'registeredAt': registeredAt,
      };

  Device toEntity() {
    return Device(
      id: id,
      username: username,
      publicKey: publicKey,
      registeredAt: DateTime.parse(registeredAt),
    );
  }

  factory DeviceInfoModel.fromEntity(Device device) {
    return DeviceInfoModel(
      id: device.id,
      username: device.username,
      publicKey: device.publicKey,
      registeredAt: device.registeredAt.toIso8601String(),
    );
  }
}
