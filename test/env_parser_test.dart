import 'package:flutter_test/flutter_test.dart';
import 'package:api_key_manager/core/env_parser.dart';

void main() {
  group('EnvParser', () {
    test('Parses standard AI and service API keys from .env content', () {
      const sampleEnv = '''
# Comments should be ignored
OPENAI_API_KEY="sk-proj-test12345"
ANTHROPIC_API_KEY='sk-ant-api03-test67890'
GITHUB_TOKEN=ghp_abcdef12345
STRIPE_SECRET_KEY=sk_live_stripe98765
GOOGLE_API_KEY="AIzaSyDummyTestGoogle"
NVIDIA_API_KEY="nvapi-test12345"
GROK_API_KEY="xai-test67890"
''';

      final keys = EnvParser.parseEnv(sampleEnv);
      expect(keys.length, 7);

      expect(keys[0].name, 'OPENAI_API_KEY');
      expect(keys[0].service, 'OpenAI');
      expect(keys[0].keyValue, 'sk-proj-test12345');

      expect(keys[1].name, 'ANTHROPIC_API_KEY');
      expect(keys[1].service, 'Anthropic');
      expect(keys[1].keyValue, 'sk-ant-api03-test67890');

      expect(keys[2].name, 'GITHUB_TOKEN');
      expect(keys[2].service, 'GitHub');
      expect(keys[2].keyValue, 'ghp_abcdef12345');

      expect(keys[3].name, 'STRIPE_SECRET_KEY');
      expect(keys[3].service, 'Stripe');

      expect(keys[4].name, 'GOOGLE_API_KEY');
      expect(keys[4].service, 'Google Cloud');

      expect(keys[5].name, 'NVIDIA_API_KEY');
      expect(keys[5].service, 'NVIDIA');

      expect(keys[6].name, 'GROK_API_KEY');
      expect(keys[6].service, 'xAI / Grok');
    });

    test('Ignores passwords, ports, database URLs, and hosts', () {
      const nonKeyEnv = '''
DATABASE_URL=postgres://user:password@localhost:5432/mydb
DB_PORT=5432
HOST=127.0.0.1
ADMIN_PASSWORD=SuperSecretPass123
APP_ENV=production
DEBUG=true
''';

      final keys = EnvParser.parseEnv(nonKeyEnv);
      expect(keys.isEmpty, isTrue);
    });

    test('Handles empty content and empty lines', () {
      expect(EnvParser.parseEnv('').isEmpty, isTrue);
      expect(EnvParser.parseEnv('\n\n   \n# comment only\n').isEmpty, isTrue);
    });

    test('Handles keys with equals sign in the value', () {
      const envWithEquals = 'CUSTOM_API_KEY=base64EncodedValueWithPadding==';
      final keys = EnvParser.parseEnv(envWithEquals);

      expect(keys.length, 1);
      expect(keys[0].keyValue, 'base64EncodedValueWithPadding==');
    });
  });
}
