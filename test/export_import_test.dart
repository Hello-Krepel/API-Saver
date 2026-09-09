import 'package:flutter_test/flutter_test.dart';
import 'package:api_key_manager/core/security.dart';
import 'package:api_key_manager/models/api_key.dart';
import 'package:api_key_manager/models/vault.dart';
import 'dart:convert';

void main() {
  test('Encrypted Export and Import bundle round-trip', () async {
    final security = SecurityService();

    final originalVault = Vault(
      keys: [
        ApiKey(
          name: 'OpenAI Dev',
          service: 'OpenAI',
          keyValue: 'sk-proj-test1234567890',
          environment: 'dev',
          notes: 'Test note for backup',
        ),
        ApiKey(
          name: 'Anthropic Prod',
          service: 'Anthropic',
          keyValue: 'sk-ant-api03-testabcdef',
          environment: 'prod',
        ),
      ],
    );

    const exportPassword = 'SuperSecretBackupPassword!123';
    final vaultJson = jsonEncode(originalVault.toJson());

    // 1. Export bundle
    final bundleString = await security.createExportBundle(vaultJson, exportPassword);
    expect(bundleString, contains('ds_api_saver'));
    expect(bundleString, isNot(contains('sk-proj-test1234567890'))); // Must be encrypted!

    // 2. Import bundle with correct password
    final decryptedJson = await security.decryptExportBundle(bundleString, exportPassword);
    final restoredVault = Vault.fromJson(jsonDecode(decryptedJson));

    expect(restoredVault.keys.length, 2);
    expect(restoredVault.keys.first.name, 'OpenAI Dev');
    expect(restoredVault.keys.first.keyValue, 'sk-proj-test1234567890');
    expect(restoredVault.keys.last.service, 'Anthropic');

    // 3. Import bundle with incorrect password should throw
    expect(
      () => security.decryptExportBundle(bundleString, 'WrongPassword'),
      throwsException,
    );
  });
}
