import 'package:pointycastle/export.dart';
import '../../data/models/websocket/encrypted_payload.dart';
import 'encryption_service.dart';

class KeyPair {
  final String publicKey;
  final String privateKey;
  
  KeyPair({
    required this.publicKey,
    required this.privateKey,
  });
}

class KeyManager {
  final EncryptionService encryptionService;
  
  KeyManager({required this.encryptionService});

  Future<KeyPair> initKeysForDevice(String deviceId) async {
    print('KeyManager: init keys for $deviceId');
    final existingPrivateKey = await encryptionService.getPrivateKey(deviceId);
    final existingPublicKey = await encryptionService.getPublicKey(deviceId);
    if (existingPrivateKey != null && existingPublicKey != null) {
      print('KeyManager: keys exist');
      return KeyPair(
        publicKey: existingPublicKey,
        privateKey: existingPrivateKey,
      );
    }
    
    print('KeyManager: generate RSA keys');
    final keyPair = await encryptionService.genRSAKeyPair();
    final publicKeyPem = encryptionService.exportPublicKeyToPem(keyPair.publicKey);
    final privateKeyPem = encryptionService.exportPrivateKeyToPem(keyPair.privateKey);
    await encryptionService.storePublicKey(deviceId, publicKeyPem);
    await encryptionService.storePrivateKey(deviceId, privateKeyPem);
    print('KeyManager: keys stored');

    return KeyPair(
      publicKey: publicKeyPem,
      privateKey: privateKeyPem,
    );
  }


  Future<String?> getPublicKeyForDevice(String deviceId) async {
    return await encryptionService.getPublicKey(deviceId);
  }

  Future<RSAPrivateKey?> getPrivateKeyForDevice(String deviceId) async {
    final privateKeyPem = await encryptionService.getPrivateKey(deviceId);
    if (privateKeyPem == null) return null;
    return encryptionService.importPrivateKeyFromPem(privateKeyPem);
  }


  Future<List<EncryptedPayload>> encryptForMultipleRecipients({
    required String plaintext,
    required List<String> recipientPublicKeys,
    required String fromUsername,
    required String fromDeviceId,
    required String toUsername,
    required List<String> toDeviceIds,
  }) async {
    final encryptedPayloads = <EncryptedPayload>[];
    
    for (var i = 0; i < recipientPublicKeys.length; i++) {
      final payload = await encryptionService.encryptMsgForRpt(
        plaintext: plaintext,
        recipientPublicKeyPem:recipientPublicKeys[i],
        fromUsername: fromUsername,
        fromDeviceId: fromDeviceId,
        toUsername: toUsername,
        toDeviceId: toDeviceIds[i],
      );
      encryptedPayloads.add(payload);
    }
    return encryptedPayloads;
  }
}