import 'package:flutter_test/flutter_test.dart';
import 'package:api_key_manager/models/api_key.dart';
import 'package:api_key_manager/models/usage_log.dart';
import 'package:api_key_manager/models/vault.dart';

void main() {
  group('ApiKey Model & Expiration Logic', () {
    test('Serializes to and from JSON accurately', () {
      final key = ApiKey(
        id: 'test-uuid-1234',
        name: 'Production OpenAI',
        service: 'OpenAI',
        keyValue: 'sk-proj-prod12345',
        environment: 'prod',
        notes: 'High volume tier key',
        tags: ['ai', 'prod', 'gpt4'],
        color: '#FF5722',
        isFavorite: true,
      );

      final json = key.toJson();
      final restored = ApiKey.fromJson(json);

      expect(restored.id, 'test-uuid-1234');
      expect(restored.name, 'Production OpenAI');
      expect(restored.service, 'OpenAI');
      expect(restored.keyValue, 'sk-proj-prod12345');
      expect(restored.environment, 'prod');
      expect(restored.isFavorite, isTrue);
      expect(restored.tags, containsAll(['ai', 'prod', 'gpt4']));
    });

    test('Correctly identifies expired keys', () {
      final expiredKey = ApiKey(
        name: 'Old Key',
        service: 'GitHub',
        keyValue: 'ghp_oldkey12345',
        expires: DateTime.now().subtract(const Duration(days: 3)),
      );

      expect(expiredKey.isExpired, isTrue);
      expect(expiredKey.isExpiringSoon, isFalse);
      expect(expiredKey.expirationLabel, contains('Expired 3 days ago'));
    });

    test('Correctly identifies keys expiring soon (< 7 days)', () {
      final expiringSoonKey = ApiKey(
        name: 'Soon Expiring',
        service: 'AWS',
        keyValue: 'AKIA1234567890ABCDEF',
        expires: DateTime.now().add(const Duration(days: 4, hours: 2)),
      );

      expect(expiringSoonKey.isExpired, isFalse);
      expect(expiringSoonKey.isExpiringSoon, isTrue);
      expect(expiringSoonKey.daysUntilExpiration, equals(4));
      expect(expiringSoonKey.expirationLabel, contains('Expires in 4 days'));
    });

    test('UsageLog history records actions and trims at 50 entries', () {
      final key = ApiKey(
        name: 'Logged Key',
        service: 'OpenAI',
        keyValue: 'sk-test-log',
      );

      expect(key.usageHistory.isEmpty, isTrue);

      for (int i = 0; i < 60; i++) {
        key.addUsageLog(UsageLog(
          timestamp: DateTime.now(),
          action: 'copied',
          details: 'Copy #$i',
        ));
      }

      expect(key.usageHistory.length, 50); // Capped at 50
      expect(key.usageHistory.first.details, 'Copy #59'); // Most recent at index 0
    });
  });

  group('Vault Model', () {
    test('Vault serialization handles keys and folders', () {
      final vault = Vault(
        keys: [
          ApiKey(name: 'Key 1', service: 'Svc 1', keyValue: 'val1'),
        ],
        folders: [
          VaultFolder(name: 'Work', color: '#7C4DFF'),
        ],
      );

      final json = vault.toJson();
      final restored = Vault.fromJson(json);

      expect(restored.keys.length, 1);
      expect(restored.folders.length, 1);
      expect(restored.folders.first.name, 'Work');
      expect(restored.folders.first.color, '#7C4DFF');
    });
  });
}
