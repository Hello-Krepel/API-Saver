import '../models/api_key.dart';

class EnvParser {
  static final RegExp _excludeRegex = RegExp(r'(password|pwd|pass|db|database|port|host|url|uri)', caseSensitive: false);
  static final RegExp _includeRegex = RegExp(r'(key|token|api|secret|auth|client_id|access)', caseSensitive: false);

  static List<ApiKey> parseEnv(String content) {
    final lines = content.split(RegExp(r'\r?\n'));
    final List<ApiKey> parsedKeys = [];

    for (var line in lines) {
      line = line.trim();
      if (line.isEmpty || line.startsWith('#')) continue;

      final parts = line.split('=');
      if (parts.length >= 2) {
        final keyName = parts[0].trim();
        final keyValue = parts.sublist(1).join('=').trim().replaceAll('"', '').replaceAll("'", "");

        if (_isProbablyApiKey(keyName)) {
          parsedKeys.add(
            ApiKey(
              name: keyName,
              service: _inferService(keyName),
              keyValue: keyValue,
            ),
          );
        }
      }
    }
    return parsedKeys;
  }

  static bool _isProbablyApiKey(String keyName) {
    if (_excludeRegex.hasMatch(keyName)) return false;
    if (_includeRegex.hasMatch(keyName)) return true;
    return false;
  }

  static String _inferService(String keyName) {
    keyName = keyName.toLowerCase();
    if (keyName.contains('github')) return 'GitHub';
    if (keyName.contains('openai')) return 'OpenAI';
    if (keyName.contains('stripe')) return 'Stripe';
    if (keyName.contains('aws')) return 'AWS';
    if (keyName.contains('google')) return 'Google Cloud';
    if (keyName.contains('sendgrid')) return 'SendGrid';
    if (keyName.contains('twilio')) return 'Twilio';
    if (keyName.contains('anthropic')) return 'Anthropic';
    if (keyName.contains('nvidia') || keyName.contains('nim')) return 'NVIDIA';
    if (keyName.contains('grok') || keyName.contains('xai')) return 'xAI / Grok';
    return 'Other';
  }
}