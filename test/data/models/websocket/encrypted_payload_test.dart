import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:usth_secure/data/models/websocket/encrypted_payload.dart';
import 'package:usth_secure/data/models/websocket/message_participant.dart';

void main() {
  group('EncryptedPayload', () {
    test('should deserialize from JSON correctly', () {
      // Arrange
      final json = {
        'type': 'message.payload',
        'alg': 'RSA-OAEP+AES-256-GCM',
        'from': {
          'username': 'alice',
          'deviceId': 'device-alice-1',
        },
        'to': {
          'username': 'bob',
          'deviceId': 'device-bob-1',
        },
        'wrappedKey': 'base64EncodedWrappedKey==',
        'iv': 'base64EncodedIV==',
        'ciphertext': 'base64EncodedCiphertext==',
        'timestamp': 1234567890,
      };

      // Act
      final payload = EncryptedPayload.fromJson(json);

      // Assert
      expect(payload.type, equals('message.payload'));
      expect(payload.alg, equals('RSA-OAEP+AES-256-GCM'));
      expect(payload.from.username, equals('alice'));
      expect(payload.from.deviceId, equals('device-alice-1'));
      expect(payload.to.username, equals('bob'));
      expect(payload.to.deviceId, equals('device-bob-1'));
      expect(payload.wrappedKey, equals('base64EncodedWrappedKey=='));
      expect(payload.iv, equals('base64EncodedIV=='));
      expect(payload.ciphertext, equals('base64EncodedCiphertext=='));
      expect(payload.timestamp, equals(1234567890));
    });

    test('should serialize to JSON correctly', () {
      // Arrange
      final payload = EncryptedPayload(
        type: 'message.payload',
        alg: 'RSA-OAEP+AES-256-GCM',
        from: MessageParticipant(
          username: 'alice',
          deviceId: 'device-alice-1',
        ),
        to: MessageParticipant(
          username: 'bob',
          deviceId: 'device-bob-1',
        ),
        wrappedKey: 'testWrappedKey',
        iv: 'testIV',
        ciphertext: 'testCiphertext',
        timestamp: 1234567890,
      );

      // Act
      final json = payload.toJson();

      // Assert
      expect(json['type'], equals('message.payload'));
      expect(json['alg'], equals('RSA-OAEP+AES-256-GCM'));
      expect(json['from']['username'], equals('alice'));
      expect(json['to']['username'], equals('bob'));
      expect(json['wrappedKey'], equals('testWrappedKey'));
      expect(json['timestamp'], equals(1234567890));
    });

    test('should handle round-trip JSON conversion', () {
      // Arrange
      final original = EncryptedPayload(
        type: 'message.payload',
        alg: 'RSA-OAEP+AES-256-GCM',
        from: MessageParticipant(username: 'user1', deviceId: 'dev1'),
        to: MessageParticipant(username: 'user2', deviceId: 'dev2'),
        wrappedKey: 'key123',
        iv: 'iv456',
        ciphertext: 'cipher789',
        timestamp: 9999999,
      );

      // Act
      final json = original.toJson();
      final restored = EncryptedPayload.fromJson(json);

      // Assert
      expect(restored.type, equals(original.type));
      expect(restored.from.username, equals(original.from.username));
      expect(restored.to.deviceId, equals(original.to.deviceId));
      expect(restored.wrappedKey, equals(original.wrappedKey));
      expect(restored.timestamp, equals(original.timestamp));
    });
  });
}
