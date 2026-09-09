import 'dart:convert';
import 'dart:math';
import 'package:cryptography/cryptography.dart';

class SecurityService {
  final _argon2 = Argon2id(
    memory: 65536, // 64 MB
    iterations: 2,
    parallelism: 1,
    hashLength: 32,
  );
  
  final _aesGcm = AesGcm.with256bits();

  /// Derives a cryptographic key from the user's master password and a salt.
  /// If [salt] is null, a new salt is generated (useful for initial setup).
  /// Returns a map containing the 'key' (SecretKey) and 'salt' (`List<int>`).
  Future<Map<String, dynamic>> deriveKey(String masterPassword, {List<int>? salt}) async {
    final effectiveSalt = salt ?? List<int>.generate(32, (i) => Random.secure().nextInt(256));

    final secretKey = await _argon2.deriveKeyFromPassword(
      password: masterPassword,
      nonce: effectiveSalt,
    );

    return {
      'key': secretKey,
      'salt': effectiveSalt,
    };
  }

  /// Encrypts plaintext using AES-256-GCM.
  /// Returns a Base64 string combining the nonce, mac, and ciphertext.
  Future<String> encryptData(String plaintext, SecretKey secretKey) async {
    final clearTextBytes = utf8.encode(plaintext);
    
    final secretBox = await _aesGcm.encrypt(
      clearTextBytes,
      secretKey: secretKey,
    );

    // Combine nonce + mac + ciphertext
    final combined = <int>[
      ...secretBox.nonce,
      ...secretBox.mac.bytes,
      ...secretBox.cipherText,
    ];

    return base64Encode(combined);
  }

  /// Decrypts a Base64 string that was encrypted with [encryptData].
  Future<String> decryptData(String encryptedBase64, SecretKey secretKey) async {
    final combined = base64Decode(encryptedBase64);
    
    // AES-GCM nonce is 12 bytes
    final nonce = combined.sublist(0, 12);
    // MAC is 16 bytes
    final macBytes = combined.sublist(12, 28);
    // Ciphertext is the rest
    final cipherText = combined.sublist(28);

    final secretBox = SecretBox(
      cipherText,
      nonce: nonce,
      mac: Mac(macBytes),
    );

    final clearTextBytes = await _aesGcm.decrypt(
      secretBox,
      secretKey: secretKey,
    );

    return utf8.decode(clearTextBytes);
  }

  /// Packages and encrypts a vault JSON string into a self-contained export bundle.
  Future<String> createExportBundle(String vaultJson, String password) async {
    final keyData = await deriveKey(password);
    final secretKey = keyData['key'] as SecretKey;
    final salt = keyData['salt'] as List<int>;

    final encryptedPayload = await encryptData(vaultJson, secretKey);

    final bundle = {
      'version': 1,
      'app': 'ds_api_saver',
      'exported_at': DateTime.now().toIso8601String(),
      'salt': base64Encode(salt),
      'payload': encryptedPayload,
    };

    return const JsonEncoder.withIndent('  ').convert(bundle);
  }

  /// Decrypts a self-contained export bundle JSON string using the export password.
  Future<String> decryptExportBundle(String bundleJson, String password) async {
    final Map<String, dynamic> bundle;
    try {
      bundle = jsonDecode(bundleJson);
    } catch (_) {
      throw Exception('Invalid backup file format.');
    }

    if (bundle['app'] != 'ds_api_saver' || bundle['payload'] == null || bundle['salt'] == null) {
      throw Exception('Not a valid D\'s API Saver backup file.');
    }

    final salt = base64Decode(bundle['salt'] as String);
    final keyData = await deriveKey(password, salt: salt);
    final secretKey = keyData['key'] as SecretKey;

    try {
      final decryptedJson = await decryptData(bundle['payload'] as String, secretKey);
      return decryptedJson;
    } catch (_) {
      throw Exception('Incorrect backup password or corrupted file.');
    }
  }
}

