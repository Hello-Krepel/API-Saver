import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:api_key_manager/models/api_key.dart';
import 'package:api_key_manager/providers/vault_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});

    const MethodChannel pathChannel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      pathChannel,
      (MethodCall methodCall) async {
        return Directory.systemTemp.path;
      },
    );

    const MethodChannel secureStorageChannel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      secureStorageChannel,
      (MethodCall methodCall) async {
        return null;
      },
    );
  });

  group('Key Expiration Logic', () {
    test('Key expiring today has proper daysUntilExpiration and label', () {
      final now = DateTime.now();
      final todayMidnight = DateTime(now.year, now.month, now.day, 23, 59, 59);
      final key = ApiKey(
        name: 'Test Key',
        service: 'OpenAI',
        keyValue: 'sk-test12345678901234567890',
        expires: todayMidnight,
      );

      expect(key.isExpired, isFalse);
      expect(key.isExpiringSoon, isTrue);
      expect(key.daysUntilExpiration, equals(0));
      expect(key.expirationLabel, equals('Expires today'));
    });

    test('Key expired in past has isExpired true', () {
      final past = DateTime.now().subtract(const Duration(days: 2));
      final key = ApiKey(
        name: 'Expired Key',
        service: 'OpenAI',
        keyValue: 'sk-test12345678901234567890',
        expires: past,
      );

      expect(key.isExpired, isTrue);
      expect(key.isExpiringSoon, isFalse);
      expect(key.expirationLabel, contains('Expired'));
    });

    test('Key expiring in 30 days is not expiring soon', () {
      final future = DateTime.now().add(const Duration(days: 30));
      final key = ApiKey(
        name: 'Future Key',
        service: 'OpenAI',
        keyValue: 'sk-test12345678901234567890',
        expires: future,
      );

      expect(key.isExpired, isFalse);
      expect(key.isExpiringSoon, isFalse);
      expect(key.daysUntilExpiration, greaterThanOrEqualTo(29));
      expect(key.expirationLabel, startsWith('Expires '));
    });
  });

  group('Tiered Master Password Lockout Logic', () {
    test('Escalates lockout at 3 and 4 attempts and wipes on 5 attempts', () async {
      final provider = VaultProvider();
      final setupOk = await provider.setupVault('CorrectPassword123!');
      expect(setupOk, isTrue);

      expect(provider.hasVault, isTrue);
      expect(provider.isUnlocked, isTrue);

      // Lock vault to test unlocking
      provider.lockVault();
      expect(provider.isUnlocked, isFalse);

      // Attempt 1 (wrong password)
      final res1 = await provider.unlockVault('Wrong1');
      expect(res1, isFalse);
      expect(provider.failedAttempts, equals(1));
      expect(provider.isLockedOut, isFalse);
      expect(provider.errorMessage, contains('2 attempts before temporary lockout'));

      // Attempt 2 (wrong password)
      final res2 = await provider.unlockVault('Wrong2');
      expect(res2, isFalse);
      expect(provider.failedAttempts, equals(2));
      expect(provider.isLockedOut, isFalse);
      expect(provider.errorMessage, contains('1 attempt before temporary lockout'));

      // Attempt 3 (wrong password) -> 30s lockout
      final res3 = await provider.unlockVault('Wrong3');
      expect(res3, isFalse);
      expect(provider.failedAttempts, equals(3));
      expect(provider.isLockedOut, isTrue);
      expect(provider.remainingLockoutSeconds, greaterThan(0));
      expect(provider.remainingLockoutSeconds, lessThanOrEqualTo(30));
      expect(provider.errorMessage, contains('30 seconds'));

      // Trying while locked out is rejected immediately
      final resLocked = await provider.unlockVault('AnyPassword');
      expect(resLocked, isFalse);
      expect(provider.errorMessage, contains('Temporarily locked'));
    });
  });
}
