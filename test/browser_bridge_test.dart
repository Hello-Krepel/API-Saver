import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:api_key_manager/core/browser_bridge_service.dart';
import 'package:api_key_manager/models/api_key.dart';
import 'package:api_key_manager/providers/settings_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('BrowserBridgeService & local access token tests', () {
    late BrowserBridgeService bridge;
    const testPin = '839201';
    const testToken = '0123456789abcdef0123456789abcdef';
    late List<ApiKey> sampleKeys;

    setUp(() async {
      HttpOverrides.global = null;
      bridge = BrowserBridgeService();
      sampleKeys = [
        ApiKey(
          id: 'test-openai-1',
          name: 'OpenAI GPT-4',
          keyValue: 'sk-proj-1234567890abcdef',
          service: 'OpenAI',
          environment: 'prod',
          created: DateTime.now(),
        ),
      ];

      bridge.configure(
        pairingToken: testToken,
        pairingPin: testPin,
        keysFetcher: () => sampleKeys,
        keyUpdater: (key) async {
          final idx = sampleKeys.indexWhere((k) => k.id == key.id);
          if (idx != -1) sampleKeys[idx] = key;
        },
      );
      bridge.setVaultUnlocked(false);
      await bridge.start();
    });

    tearDown(() async {
      await bridge.stop();
    });

    test('OPTIONS preflight returns CORS and Private Network Access headers',
        () async {
      final client = HttpClient();
      final request = await client.openUrl(
          'OPTIONS', Uri.parse('http://127.0.0.1:41233/status'));
      request.headers.set('Origin', 'chrome-extension://testextensionid');
      request.headers.set('Access-Control-Request-Method', 'GET');
      request.headers.set('Access-Control-Request-Private-Network', 'true');
      final response = await request.close();

      expect(response.statusCode, equals(HttpStatus.ok));
      expect(response.headers.value('access-control-allow-private-network'),
          equals('true'));
      expect(
          response.headers.value('access-control-allow-origin'), equals('*'));
      client.close();
    });

    test('OPTIONS preflight on multi-segment route /keys/test-id succeeds',
        () async {
      final client = HttpClient();
      final request = await client.openUrl(
          'OPTIONS', Uri.parse('http://127.0.0.1:41233/keys/test-openai-1'));
      request.headers.set('Access-Control-Request-Private-Network', 'true');
      final response = await request.close();

      expect(response.statusCode, equals(HttpStatus.ok));
      expect(response.headers.value('access-control-allow-private-network'),
          equals('true'));
      client.close();
    });

    test('Rejects request with missing or incorrect PIN with 401', () async {
      final client = HttpClient();

      // No header
      final req1 =
          await client.getUrl(Uri.parse('http://127.0.0.1:41233/status'));
      final res1 = await req1.close();
      expect(res1.statusCode, equals(HttpStatus.unauthorized));

      // Wrong PIN
      final req2 =
          await client.getUrl(Uri.parse('http://127.0.0.1:41233/status'));
      req2.headers.set('Authorization', 'Bearer 000000');
      final res2 = await req2.close();
      expect(res2.statusCode, equals(HttpStatus.unauthorized));

      client.close();
    });

    test('Accepts both 6-digit PIN and 32-character token with or without Bearer prefix', () async {
      final client = HttpClient();

      // 1. Accepts 6-digit PIN
      final req1 =
          await client.getUrl(Uri.parse('http://127.0.0.1:41233/status'));
      req1.headers.set('Authorization', 'Bearer $testPin');
      final res1 = await req1.close();
      expect(res1.statusCode, equals(HttpStatus.ok));

      final body1 = jsonDecode(await res1.transform(utf8.decoder).join());
      expect(body1['port'], equals(41233));
      expect(body1['status'], equals('locked'));

      // 2. Accepts 32-character token
      final req2 =
          await client.getUrl(Uri.parse('http://127.0.0.1:41233/status'));
      req2.headers.set('Authorization', 'Bearer $testToken');
      final res2 = await req2.close();
      expect(res2.statusCode, equals(HttpStatus.ok));

      // 3. Accepts 6-digit PIN without Bearer prefix
      final req3 =
          await client.getUrl(Uri.parse('http://127.0.0.1:41233/status'));
      req3.headers.set('Authorization', testPin);
      final res3 = await req3.close();
      expect(res3.statusCode, equals(HttpStatus.ok));

      client.close();
    });

    test(
        'Returns keys when vault is unlocked and logs usage when key is accessed',
        () async {
      bridge.setVaultUnlocked(true);
      final client = HttpClient();

      // List keys
      final listReq =
          await client.getUrl(Uri.parse('http://127.0.0.1:41233/keys'));
      listReq.headers.set('Authorization', 'Bearer $testPin');
      final listRes = await listReq.close();
      expect(listRes.statusCode, equals(HttpStatus.ok));

      final keysData =
          jsonDecode(await listRes.transform(utf8.decoder).join()) as List;
      expect(keysData.length, equals(1));
      expect(keysData[0]['name'], equals('OpenAI GPT-4'));
      expect(keysData[0]['preview'], contains('••••'));

      // Get single key
      final keyReq = await client
          .getUrl(Uri.parse('http://127.0.0.1:41233/keys/test-openai-1'));
      keyReq.headers.set('Authorization', 'Bearer $testPin');
      final keyRes = await keyReq.close();
      expect(keyRes.statusCode, equals(HttpStatus.ok));

      final keyData = jsonDecode(await keyRes.transform(utf8.decoder).join());
      expect(keyData['keyValue'], equals('sk-proj-1234567890abcdef'));

      // Verify usage log was added
      expect(sampleKeys.first.usageHistory.length, equals(1));
      expect(sampleKeys.first.usageHistory.first.action, contains('extension'));

      client.close();
    });

    test(
        'SettingsProvider generates strong local tokens, 6-digit PINs, and migrates legacy tokens',
        () async {
      SharedPreferences.setMockInitialValues({
        'browser_pairing_token':
            'old_very_long_48_character_pairing_token_abc123456',
      });

      final settings = SettingsProvider();
      await Future.delayed(const Duration(milliseconds: 50));

      expect(settings.browserPairingToken, matches(RegExp(r'^[a-f0-9]{32}$')));
      expect(settings.browserPairingPin, matches(RegExp(r'^[0-9]{6}$')));

      // Test regenerate token
      await settings.regeneratePairingToken();
      expect(settings.browserPairingToken, matches(RegExp(r'^[a-f0-9]{32}$')));

      // Test regenerate PIN
      await settings.regeneratePairingPin();
      expect(settings.browserPairingPin, matches(RegExp(r'^[0-9]{6}$')));
    });

    test('Does not connect to the public cloud relay', () async {
      await bridge.start();
      expect(bridge.isCloudConnected, isFalse);
    });

    test('Local HTTP POST /keys adds a key when unlocked', () async {
      bridge.setVaultUnlocked(true);
      final client = HttpClient();
      final request = await client.openUrl(
          'POST', Uri.parse('http://127.0.0.1:41233/keys'));
      request.headers.set('Authorization', 'Bearer $testPin');
      request.headers.set('Content-Type', 'application/json');
      request.write(jsonEncode({
        'name': 'Local Anthropic',
        'keyValue': 'sk-ant-1234567890',
        'service': 'Anthropic',
        'environment': 'dev',
      }));

      final response = await request.close();
      expect(response.statusCode, equals(201));
      final responseBody = await response.transform(utf8.decoder).join();
      final data = jsonDecode(responseBody) as Map<String, dynamic>;
      expect(data['success'], isTrue);
      expect(data['key']['name'], equals('Local Anthropic'));
      client.close();
    });

    test(
        'Local HTTP POST /keys deduplicates identical key and does not invoke keyAdder twice',
        () async {
      bridge.setVaultUnlocked(true);
      int addCallCount = 0;
      bridge.configure(
        pairingToken: testPin,
        keysFetcher: () => sampleKeys,
        keyUpdater: (key) async {},
        keyAdder: (key) async {
          addCallCount++;
        },
      );

      final client = HttpClient();
      for (int i = 0; i < 2; i++) {
        final request = await client.openUrl(
            'POST', Uri.parse('http://127.0.0.1:41233/keys'));
        request.headers.set('Authorization', 'Bearer $testPin');
        request.headers.set('Content-Type', 'application/json');
        request.write(jsonEncode({
          'id': 'test_dup_client_id',
          'name': 'Duplicate Test Key',
          'keyValue': 'sk-dup-1234567890',
          'service': 'OpenAI',
          'environment': 'prod',
        }));
        final response = await request.close();
        expect(response.statusCode, equals(201));
      }
      client.close();

      // keyAdder must be called only ONCE, second request is deduplicated
      expect(addCallCount, equals(1));
    });
  });
}
