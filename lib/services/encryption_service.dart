import 'dart:convert';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/foundation.dart';

class EncryptionService {
  static final EncryptionService _instance = EncryptionService._internal();
  factory EncryptionService() => _instance;
  EncryptionService._internal();

  final _storage = const FlutterSecureStorage();
  final _algorithm = X25519();
  final _cipher = AesGcm.with256bits();

  /// Generate a new X25519 key pair for E2EE
  Future<KeyPair> generateKeyPair() async {
    return await _algorithm.newKeyPair();
  }

  /// Save private key locally and securely
  Future<void> savePrivateKey(KeyPair keyPair) async {
    final keyPairData = await keyPair.extract();
    if (keyPairData is SimpleKeyPairData) {
      final privateKeyBytes = keyPairData.bytes;
      await _storage.write(key: 'e2ee_private_key', value: base64Encode(privateKeyBytes));
    }
  }

  /// Get public key as base64 string for sharing
  Future<String> getPublicKeyBase64(KeyPair keyPair) async {
    final publicKey = await keyPair.extractPublicKey();
    if (publicKey is SimplePublicKey) {
      return base64Encode(publicKey.bytes);
    }
    throw Exception('Unsupported public key type');
  }

  /// Derive a shared secret between current user and another user
  Future<SecretKey> deriveSharedSecret(String otherPublicKeyBase64) async {
    final privateKeyBase64 = await _storage.read(key: 'e2ee_private_key');
    if (privateKeyBase64 == null) throw Exception('Private key not found');

    final privateKeyBytes = base64Decode(privateKeyBase64);
    final otherPublicKeyBytes = base64Decode(otherPublicKeyBase64);

    final myKeyPairData = SimpleKeyPairData(
      privateKeyBytes,
      publicKey: await (await _algorithm.newKeyPairFromSeed(privateKeyBytes)).extractPublicKey(),
      type: KeyPairType.x25519,
    );
    
    final otherPublicKey = SimplePublicKey(
      otherPublicKeyBytes,
      type: KeyPairType.x25519,
    );

    return await _algorithm.sharedSecretKey(
      keyPair: myKeyPairData,
      remotePublicKey: otherPublicKey,
    );
  }

  /// Encrypt a message using a shared secret
  Future<String> encryptMessage(String plaintext, SecretKey secretKey) async {
    final nonce = _cipher.newNonce();
    
    final secretBox = await _cipher.encrypt(
      utf8.encode(plaintext),
      secretKey: secretKey,
      nonce: nonce,
    );

    // Return as nonce:ciphertext:mac
    return '${base64Encode(secretBox.nonce)}:${base64Encode(secretBox.cipherText)}:${base64Encode(secretBox.mac.bytes)}';
  }

  /// Decrypt a message using a shared secret
  Future<String> decryptMessage(String encryptedText, SecretKey secretKey) async {
    try {
      final parts = encryptedText.split(':');
      if (parts.length != 3) return encryptedText;

      final nonce = base64Decode(parts[0]);
      final ciphertext = base64Decode(parts[1]);
      final mac = base64Decode(parts[2]);

      final secretBox = SecretBox(
        ciphertext,
        nonce: nonce,
        mac: Mac(mac),
      );

      final cleartextBytes = await _cipher.decrypt(
        secretBox,
        secretKey: secretKey,
      );

      return utf8.decode(cleartextBytes);
    } catch (e) {

      return '[Encrypted Message]';
    }
  }

  /// Special case for group chats: currently uses a shared chatId-based key
  /// until full group E2EE (Sender Keys) is implemented.
  Future<SecretKey> getGroupSecretKey(String chatId) async {
    final bytes = utf8.encode(chatId.padRight(32).substring(0, 32));
    return SecretKey(bytes);
  }
}
