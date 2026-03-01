import 'package:flutter_test/flutter_test.dart';
import 'package:usth_secure/core/security/encryption_service_impl.dart';

void main() {
  group('EncryptionService Tests', () {
    late EncryptionServiceImpl encryptionService;

    setUp(() {
      encryptionService = EncryptionServiceImpl();
    });

    test('should generate valid RSA key pair', () async {
      // Arrange & Act
      final keyPair = await encryptionService.genRSAKeyPair();

      // Assert
      expect(keyPair.publicKey, isNotNull);
      expect(keyPair.privateKey, isNotNull);
      expect(keyPair.publicKey.modulus, isNotNull);
      expect(keyPair.privateKey.modulus, isNotNull);
    });

    test('should export and import public key in PEM format', () async {
      // Arrange
      final keyPair = await encryptionService.genRSAKeyPair();

      // Act
      final publicKeyPem = encryptionService.exportPublicKeyToPem(keyPair.publicKey);
      final importedPublicKey = encryptionService.importPublicKeyFromPem(publicKeyPem);

      // Assert
      expect(publicKeyPem, contains('-----BEGIN PUBLIC KEY-----'));
      expect(publicKeyPem, contains('-----END PUBLIC KEY-----'));
      expect(importedPublicKey.modulus, equals(keyPair.publicKey.modulus));
      expect(importedPublicKey.exponent, equals(keyPair.publicKey.exponent));
    });

    test('should export and import private key in PEM format', () async {
      // Arrange
      final keyPair = await encryptionService.genRSAKeyPair();

      // Act
      final privateKeyPem = encryptionService.exportPrivateKeyToPem(keyPair.privateKey);
      final importedPrivateKey = encryptionService.importPrivateKeyFromPem(privateKeyPem);

      // Assert
      expect(privateKeyPem, contains('-----BEGIN PRIVATE KEY-----'));
      expect(privateKeyPem, contains('-----END PRIVATE KEY-----'));
      expect(importedPrivateKey.modulus, equals(keyPair.privateKey.modulus));
    });

    test('should encrypt and decrypt message successfully', () async {
      // Arrange
      const plaintext = 'Hello, this is a secret message!';
      final recipientKeyPair = await encryptionService.genRSAKeyPair();
      final recipientPublicKeyPem = encryptionService.exportPublicKeyToPem(recipientKeyPair.publicKey);

      // Act - Encrypt
      final encryptedPayload = await encryptionService.encryptMsgForRpt(
        plaintext: plaintext,
        recipientPublicKeyPem: recipientPublicKeyPem,
        fromUsername: 'alice',
        fromDeviceId: 'device-alice-1',
        toUsername: 'bob',
        toDeviceId: 'device-bob-1',
      );

      // Act - Decrypt (simulating the recipient side)
      // First, we need to store and retrieve the private key
      const deviceId = 'device-bob-1';
      final privateKeyPem = encryptionService.exportPrivateKeyToPem(recipientKeyPair.privateKey);
      await encryptionService.storePrivateKey(deviceId, privateKeyPem);

      final decryptedMessage = await encryptionService.decryptMsg(
        payload: encryptedPayload,
        deviceId: deviceId,
      );

      // Assert
      expect(decryptedMessage, equals(plaintext));
      expect(encryptedPayload.type, equals('message.payload'));
      expect(encryptedPayload.alg, equals('RSA-OAEP+AES-256-GCM'));
      expect(encryptedPayload.from.username, equals('alice'));
      expect(encryptedPayload.to.username, equals('bob'));
    });

    test('should generate different ciphertext for same plaintext', () async {
      // Arrange
      const plaintext = 'Test message';
      final recipientKeyPair = await encryptionService.genRSAKeyPair();
      final recipientPublicKeyPem = encryptionService.exportPublicKeyToPem(recipientKeyPair.publicKey);

      // Act
      final encryptedPayload1 = await encryptionService.encryptMsgForRpt(
        plaintext: plaintext,
        recipientPublicKeyPem: recipientPublicKeyPem,
        fromUsername: 'alice',
        fromDeviceId: 'device-1',
        toUsername: 'bob',
        toDeviceId: 'device-2',
      );

      final encryptedPayload2 = await encryptionService.encryptMsgForRpt(
        plaintext: plaintext,
        recipientPublicKeyPem: recipientPublicKeyPem,
        fromUsername: 'alice',
        fromDeviceId: 'device-1',
        toUsername: 'bob',
        toDeviceId: 'device-2',
      );

      // Assert - Different IV and ciphertext due to randomness
      expect(encryptedPayload1.iv, isNot(equals(encryptedPayload2.iv)));
      expect(encryptedPayload1.ciphertext, isNot(equals(encryptedPayload2.ciphertext)));
      expect(encryptedPayload1.wrappedKey, isNot(equals(encryptedPayload2.wrappedKey)));
    });
  });
}
