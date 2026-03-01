import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:pointycastle/export.dart';
import 'package:asn1lib/asn1lib.dart';
import '../../data/models/websocket/encrypted_payload.dart';
import '../../data/models/websocket/message_participant.dart';
import 'encryption_service.dart';

class EncryptionServiceImpl implements EncryptionService {

  final FlutterSecureStorage _secureStorage;
  final SecureRandom _secureRandom;

  EncryptionServiceImpl({FlutterSecureStorage? secureStorage})
      : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
        _secureRandom = _createSecureRandom();

  static SecureRandom _createSecureRandom() {
    final secureRandom = SecureRandom('Fortuna'); // A voir si ça fonctionne bien
    final seedSource = Random.secure();
    final seeds = <int>[];

    for (int i = 0; i < 32; i++) {
      seeds.add(seedSource.nextInt(255));
    }

    secureRandom.seed(KeyParameter(Uint8List.fromList(seeds)));

    return secureRandom;
  }

  @override
  Future<EncryptedPayload> encryptMsgForRpt({
    required String plaintext,
    required String recipientPublicKeyPem,
    required String fromUsername,
    required String fromDeviceId,
    required String toUsername,
    required String toDeviceId,
  }) async {
    
    final aesKey = _generateRandomBytes(32); 
    final iv = _generateRandomBytes(12); 

    
    final encryptedData = _encryptAESGCM(
      plaintext: utf8.encode(plaintext),
      key: aesKey,
      iv: iv,
    );

    
    final recipientPublicKey = importPublicKeyFromPem(recipientPublicKeyPem);

  
    final wrappedKey = _wrapKeyWithRSA(aesKey, recipientPublicKey);

    return EncryptedPayload(
      type: 'message.payload',
      alg: 'RSA-OAEP+AES-256-GCM',
      from: MessageParticipant(username: fromUsername, deviceId: fromDeviceId),
      to: MessageParticipant(username: toUsername, deviceId: toDeviceId),
      wrappedKey: base64Encode(wrappedKey),
      iv: base64Encode(iv),
      ciphertext: base64Encode(encryptedData),
      timestamp: DateTime.now().millisecondsSinceEpoch,
    );
  }

  Future<String> decryptMsg({
    required EncryptedPayload payload,
    required String deviceId,
  }) async {
    
    final privateKeyPem = await getPrivateKey(deviceId);
    if (privateKeyPem == null) {
      throw Exception('no private key for device $deviceId');
    }

    final privateKey = importPrivateKeyFromPem(privateKeyPem);

    
    final wrappedKeyBytes = base64Decode(payload.wrappedKey);
    final aesKey = _unwrapKeyWithRSA(wrappedKeyBytes, privateKey);

    
    final iv = base64Decode(payload.iv);
    final ciphertext = base64Decode(payload.ciphertext);

    final plaintext = _decryptAESGCM(
      ciphertext: ciphertext,
      key: aesKey,
      iv: iv,
    );

    return utf8.decode(plaintext);
  }



  Uint8List _encryptAESGCM({
    required List<int> plaintext,
    required Uint8List key,
    required Uint8List iv,
  }) {
    final cipher = GCMBlockCipher(AESEngine());
    final params = AEADParameters(
      KeyParameter(key),
      128, // Là j'ai juste suivi la docu et ça foncitonne
      iv,
      Uint8List(0), 
    );

    cipher.init(true, params);

    final ciphertext = cipher.process(Uint8List.fromList(plaintext));
    return ciphertext;
  }

  Uint8List _decryptAESGCM({
    required Uint8List ciphertext,
    required Uint8List key,
    required Uint8List iv,
  }) {
    final cipher = GCMBlockCipher(AESEngine());
    final params = AEADParameters(
      KeyParameter(key),
      128, 
      iv,
      Uint8List(0), 
    );

    cipher.init(false, params);

    final plaintext = cipher.process(ciphertext);
    return plaintext;
  }

  

  Uint8List _wrapKeyWithRSA(Uint8List key, RSAPublicKey publicKey) {
    // 256 bits d'après notre copain
    final cipher = OAEPEncoding.withCustomDigest(
      () => SHA256Digest(),
      RSAEngine(),
    );
    cipher.init(true, PublicKeyParameter<RSAPublicKey>(publicKey));

    return cipher.process(key);
  }

  Uint8List _unwrapKeyWithRSA(Uint8List wrappedKey, RSAPrivateKey privateKey) {
    
    final cipher = OAEPEncoding.withCustomDigest(
      () => SHA256Digest(),
      RSAEngine(),
    );
    cipher.init(false, PrivateKeyParameter<RSAPrivateKey>(privateKey));

    return cipher.process(wrappedKey);
  }

  

  Future<AsymmetricKeyPair<RSAPublicKey, RSAPrivateKey>> genRSAKeyPair() async {
    final keyGen = RSAKeyGenerator();
    keyGen.init(
      ParametersWithRandom(
        RSAKeyGeneratorParameters(
          BigInt.parse('65537'), // nombre standard askip faudra changer ça peut être
          2048, 
          64, 
        ),
        _secureRandom,
      ),
    );

    final pair = keyGen.generateKeyPair();
    return AsymmetricKeyPair<RSAPublicKey, RSAPrivateKey>(
      pair.publicKey,
      pair.privateKey,
    );
  }



  String exportPublicKeyToPem(RSAPublicKey publicKey) {
    final algorithmSeq = ASN1Sequence();
    final algorithmAsn1Obj = ASN1Object.fromBytes( // affreux mais on a pas le choix
      Uint8List.fromList([0x06, 0x09, 0x2a, 0x86, 0x48, 0x86, 0xf7, 0x0d, 0x01, 0x01, 0x01]), // j'ai juste copié la docu les gars
    );
    final paramsAsn1Obj = ASN1Object.fromBytes(Uint8List.fromList([0x05, 0x00]));
    algorithmSeq.add(algorithmAsn1Obj);
    algorithmSeq.add(paramsAsn1Obj);

    final publicKeySeq = ASN1Sequence();
    publicKeySeq.add(ASN1Integer(publicKey.modulus!));
    publicKeySeq.add(ASN1Integer(publicKey.exponent!));
    final publicKeySeqBitString = ASN1BitString(Uint8List.fromList(publicKeySeq.encodedBytes));

    final topLevelSeq = ASN1Sequence();
    topLevelSeq.add(algorithmSeq);
    topLevelSeq.add(publicKeySeqBitString);

    final dataBase64 = base64Encode(topLevelSeq.encodedBytes);
    return '-----BEGIN PUBLIC KEY-----\n${_chunk(dataBase64, 64)}\n-----END PUBLIC KEY-----';
  }

  String exportPrivateKeyToPem(RSAPrivateKey privateKey) {
    final topLevelSeq = ASN1Sequence();
    topLevelSeq.add(ASN1Integer(BigInt.from(0))); // Version

    final algorithmSeq = ASN1Sequence();
    final algorithmAsn1Obj = ASN1Object.fromBytes(
      Uint8List.fromList([0x06, 0x09, 0x2a, 0x86, 0x48, 0x86, 0xf7, 0x0d, 0x01, 0x01, 0x01]),
    );
    final paramsAsn1Obj = ASN1Object.fromBytes(Uint8List.fromList([0x05, 0x00]));
    algorithmSeq.add(algorithmAsn1Obj);
    algorithmSeq.add(paramsAsn1Obj);
    topLevelSeq.add(algorithmSeq);

    final privateKeySeq = ASN1Sequence();
    privateKeySeq.add(ASN1Integer(BigInt.from(0))); 
    privateKeySeq.add(ASN1Integer(privateKey.modulus!));
    privateKeySeq.add(ASN1Integer(privateKey.exponent!));
    privateKeySeq.add(ASN1Integer(privateKey.privateExponent!));
    privateKeySeq.add(ASN1Integer(privateKey.p!));
    privateKeySeq.add(ASN1Integer(privateKey.q!));

    final dP = privateKey.privateExponent! % (privateKey.p! - BigInt.one);
    final dQ = privateKey.privateExponent! % (privateKey.q! - BigInt.one);
    final iQ = privateKey.q!.modInverse(privateKey.p!);

    privateKeySeq.add(ASN1Integer(dP));
    privateKeySeq.add(ASN1Integer(dQ));
    privateKeySeq.add(ASN1Integer(iQ));

    final privateKeyOctetString = ASN1OctetString(Uint8List.fromList(privateKeySeq.encodedBytes));
    topLevelSeq.add(privateKeyOctetString);

    final dataBase64 = base64Encode(topLevelSeq.encodedBytes);
    return '-----BEGIN PRIVATE KEY-----\n${_chunk(dataBase64, 64)}\n-----END PRIVATE KEY-----';
  }

  RSAPublicKey importPublicKeyFromPem(String pem) {
    final bytes = _decodePem(pem);
    final asn1Parser = ASN1Parser(Uint8List.fromList(bytes));
    final topLevelSeq = asn1Parser.nextObject() as ASN1Sequence;

    final publicKeyBitString = topLevelSeq.elements[1] as ASN1BitString;
    final publicKeyAsn = ASN1Parser(publicKeyBitString.contentBytes());
    final publicKeySeq = publicKeyAsn.nextObject() as ASN1Sequence;

    final modulus = (publicKeySeq.elements[0] as ASN1Integer).valueAsBigInteger;
    final exponent = (publicKeySeq.elements[1] as ASN1Integer).valueAsBigInteger;

    return RSAPublicKey(modulus, exponent);
  }

  RSAPrivateKey importPrivateKeyFromPem(String pem) {
    final bytes = _decodePem(pem);
    final asn1Parser = ASN1Parser(Uint8List.fromList(bytes));
    final topLevelSeq = asn1Parser.nextObject() as ASN1Sequence;

    final privateKeyOctetString = topLevelSeq.elements[2] as ASN1OctetString;
    final privateKeyAsn = ASN1Parser(privateKeyOctetString.octets);
    final privateKeySeq = privateKeyAsn.nextObject() as ASN1Sequence;

    final modulus = (privateKeySeq.elements[1] as ASN1Integer).valueAsBigInteger;
    final exponent = (privateKeySeq.elements[2] as ASN1Integer).valueAsBigInteger;
    final p = (privateKeySeq.elements[4] as ASN1Integer).valueAsBigInteger;
    final q = (privateKeySeq.elements[5] as ASN1Integer).valueAsBigInteger;

    return RSAPrivateKey(modulus, exponent, p, q);
  }

  List<int> _decodePem(String pem) { // c'est dégueu mais osef ça fonctionne et c'est minimaliste
    final rows = pem
        .split('\n')
        .where((row) => !row.startsWith('-----'))
        .map((row) => row.trim())
        .where((row) => row.isNotEmpty);
    final base64String = rows.join('');
    return base64Decode(base64String);
  }

  String _chunk(String str, int chunkSize) {
    final chunks = <String>[];
    for (var i = 0; i < str.length; i += chunkSize) {
      final end = (i + chunkSize < str.length) ? i + chunkSize : str.length;
      chunks.add(str.substring(i, end));
    }
    return chunks.join('\n');
  }

  @override
  Future<void> storePublicKey(String deviceId, String publicKeyPem) async {
    await _secureStorage.write(key: 'public_key_$deviceId', value: publicKeyPem);
  }

  @override
  Future<void> storePrivateKey(String deviceId, String privateKeyPem) async {
    await _secureStorage.write(key: 'private_key_$deviceId', value: privateKeyPem);
  }

  @override
  Future<String?> getPublicKey(String deviceId) async {
    return await _secureStorage.read(key: 'public_key_$deviceId');
  }

  @override
  Future<String?> getPrivateKey(String deviceId) async {
    return await _secureStorage.read(key: 'private_key_$deviceId');
  }

  Future<void> deleteKeys(String deviceId) async {
    await _secureStorage.delete(key: 'public_key_$deviceId');
    await _secureStorage.delete(key: 'private_key_$deviceId');
  }


  Uint8List _generateRandomBytes(int length) {
    return _secureRandom.nextBytes(length);
  }
}
