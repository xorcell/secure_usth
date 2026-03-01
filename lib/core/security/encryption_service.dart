import 'package:pointycastle/export.dart';
import '../../data/models/websocket/encrypted_payload.dart';

abstract class EncryptionService {
  Future<EncryptedPayload> encryptMsgForRpt({
    required String plaintext,
    required String recipientPublicKeyPem,
    required String fromUsername,
    required String fromDeviceId,
    required String toUsername,
    required String toDeviceId,
  });

  Future<String> decryptMsg({
    required EncryptedPayload payload,
    required String deviceId,
  });

  Future<String?> getPrivateKey(String deviceId);
  Future<String?> getPublicKey(String deviceId);
  Future<AsymmetricKeyPair<RSAPublicKey, RSAPrivateKey>> genRSAKeyPair();
  String exportPublicKeyToPem(RSAPublicKey publicKey);
  String exportPrivateKeyToPem(RSAPrivateKey privateKey);
  Future<void> storePublicKey(String deviceId, String publicKeyPem);
  Future<void> storePrivateKey(String deviceId, String privateKeyPem);
  RSAPrivateKey importPrivateKeyFromPem(String privateKeyPem);
}