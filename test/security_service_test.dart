import 'dart:convert';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:api_key_manager/core/security.dart';

void main() {
  group('SecurityService Cryptography & Vault Bundling', () {
    late SecurityService security;

    setUp(() {
      security = SecurityService();
    });

    test('Derives key and generates 32-byte salt when salt is omitted', () async {
      final keyData = await security.deriveKey('MasterPassword123!');
      expect(keyData['key'], isA<SecretKey>());
      expect(keyData['salt'], isA<List<int>>());
      expect((keyData['salt'] as List<int>).length, 32);
    });

    test('Derives identical key when given the same password and salt', () async {
      final keyData1 = await security.deriveKey('ConsistentPassword456!');
      final salt = keyData1['salt'] as List<int>;

      final keyData2 = await security.deriveKey('ConsistentPassword456!', salt: salt);
      
      final key1Bytes = await (keyData1['key'] as SecretKey).extractBytes();
      final key2Bytes = await (keyData2['key'] as SecretKey).extractBytes();

      expect(key1Bytes, equals(key2Bytes));
    });

    test('Encrypts and decrypts string data with AES-256-GCM', () async {
      final keyData = await security.deriveKey('SecretVaultKey');
      final secretKey = keyData['key'] as SecretKey;

      const plainText = 'sk-proj-my-ultra-secret-key-to-encrypt';
      final encrypted = await security.encryptData(plainText, secretKey);

      expect(encrypted, isNot(equals(plainText)));
      expect(encrypted.isNotEmpty, isTrue);

      final decrypted = await security.decryptData(encrypted, secretKey);
      expect(decrypted, equals(plainText));
    });

    test('Fails decryption when encrypted payload is corrupted or tampered', () async {
      final keyData = await security.deriveKey('TamperTestKey');
      final secretKey = keyData['key'] as SecretKey;

      const plainText = 'Sensitive data to be corrupted';
      final encryptedBase64 = await security.encryptData(plainText, secretKey);

      // Corrupt the ciphertext bytes
      final rawBytes = base64Decode(encryptedBase64);
      rawBytes[rawBytes.length - 1] ^= 0xFF; // flip last bit
      final corruptedBase64 = base64Encode(rawBytes);

      expect(
        () => security.decryptData(corruptedBase64, secretKey),
        throwsException,
      );
    });

    test('Creates and decrypts self-contained export bundle', () async {
      const sampleVaultJson = '{"keys":[{"name":"Test Key","service":"OpenAI"}]}';
      const exportPassword = 'ExportPassword@999';

      final bundleJson = await security.createExportBundle(sampleVaultJson, exportPassword);
      final bundle = jsonDecode(bundleJson);

      expect(bundle['app'], 'ds_api_saver');
      expect(bundle['version'], 1);
      expect(bundle['salt'], isNotNull);
      expect(bundle['payload'], isNotNull);

      // Decrypt with correct password
      final restoredJson = await security.decryptExportBundle(bundleJson, exportPassword);
      expect(restoredJson, equals(sampleVaultJson));

      // Decrypt with incorrect password should throw
      expect(
        () => security.decryptExportBundle(bundleJson, 'WrongPassword!'),
        throwsException,
      );
    });

    test('Rejects invalid bundle format gracefully', () async {
      expect(
        () => security.decryptExportBundle('{"app":"other_app"}', 'pwd'),
        throwsException,
      );
      expect(
        () => security.decryptExportBundle('not valid json', 'pwd'),
        throwsException,
      );
    });
  });
}
