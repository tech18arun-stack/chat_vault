import 'package:flutter_test/flutter_test.dart';
import 'package:cryptography/cryptography.dart';
import 'package:chat_vault/services/encryption_service.dart';

void main() {
  group('EncryptionService Tests', () {
    late EncryptionService encryptionService;

    setUp(() {
      encryptionService = EncryptionService();
    });

    test('X25519 Key Pair Generation', () async {
      final keyPair = await encryptionService.generateKeyPair();
      final publicKey = await keyPair.extractPublicKey();
      
      if (publicKey is SimplePublicKey) {
        expect(publicKey.bytes.length, 32);
      } else {
        fail('Not a SimplePublicKey');
      }
      
      final pubBase64 = await encryptionService.getPublicKeyBase64(keyPair);
      expect(pubBase64.isNotEmpty, true);
    });

    test('AES-GCM Encryption and Decryption', () async {
      // Create a dummy secret key
      final secretKey = SecretKey(List.generate(32, (i) => i));
      const plaintext = 'Hello, ChatVault E2EE!';
      
      final encrypted = await encryptionService.encryptMessage(plaintext, secretKey);
      expect(encrypted.contains(':'), true);
      expect(encrypted.split(':').length, 3);
      
      final decrypted = await encryptionService.decryptMessage(encrypted, secretKey);
      expect(decrypted, plaintext);
    });

    test('Decryption with wrong key should fail', () async {
      final secretKey1 = SecretKey(List.generate(32, (i) => i));
      final secretKey2 = SecretKey(List.generate(32, (i) => i + 1));
      const plaintext = 'Secret message';
      
      final encrypted = await encryptionService.encryptMessage(plaintext, secretKey1);
      final decrypted = await encryptionService.decryptMessage(encrypted, secretKey2);
      
      expect(decrypted, '[Encrypted Message]');
    });
    
    test('Group Secret Key generation', () async {
      final key1 = await encryptionService.getGroupSecretKey('chat_123');
      final key2 = await encryptionService.getGroupSecretKey('chat_123');
      final key3 = await encryptionService.getGroupSecretKey('chat_456');
      
      final bytes1 = await key1.extractBytes();
      final bytes2 = await key2.extractBytes();
      final bytes3 = await key3.extractBytes();
      
      expect(bytes1, bytes2);
      expect(bytes1, isNot(bytes3));
      expect(bytes1.length, 32);
    });
  });
}
