import 'dart:async';
import 'package:http/http.dart' as http;
import '../models/api_key.dart';

class KeyTesterService {
  static const Duration _timeoutDuration = Duration(seconds: 10);

  /// Attempts to test an API key against its service.
  /// Returns 'valid', 'invalid', 'unsupported', 'timeout', or an error status code.
  static Future<String> testKey(ApiKey key) async {
    var value = key.keyValue.trim();
    if ((value.startsWith('"') && value.endsWith('"')) ||
        (value.startsWith("'") && value.endsWith("'"))) {
      value = value.substring(1, value.length - 1).trim();
    }
    final svc = key.service.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

    // 1. Determine provider via token prefix first (most reliable)
    if (value.startsWith('sk-ant-')) {
      return _testAnthropic(value);
    } else if (value.startsWith('AIza')) {
      return _testGoogleGemini(value);
    } else if (value.startsWith('gsk_')) {
      return _testGroq(value);
    } else if (value.startsWith('nvapi-')) {
      return _testNvidia(value);
    } else if (value.startsWith('xai-')) {
      return _testGrok(value);
    } else if (value.startsWith('hf_')) {
      return _testHuggingFace(value);
    } else if (value.startsWith('sk-or-')) {
      return _testOpenRouter(value);
    } else if (value.startsWith('ghp_') ||
        value.startsWith('gho_') ||
        value.startsWith('ghu_') ||
        value.startsWith('ghs_') ||
        value.startsWith('ghr_')) {
      return _testGitHub(value);
    } else if (value.startsWith('sk-')) {
      return _testOpenAI(value);
    }

    // 2. Fallback: determine provider via service name
    if (svc.contains('gemini') || svc.contains('google')) {
      return _testGoogleGemini(value);
    } else if (svc.contains('anthropic') || svc.contains('claude')) {
      return _testAnthropic(value);
    } else if (svc.contains('groq')) {
      return _testGroq(value);
    } else if (svc.contains('nvidia') || svc.contains('nim')) {
      return _testNvidia(value);
    } else if (svc.contains('grok') || svc.contains('xai') || svc == 'x.ai') {
      return _testGrok(value);
    } else if (svc.contains('huggingface') ||
        svc.contains('hugging face') ||
        svc == 'hf') {
      return _testHuggingFace(value);
    } else if (svc.contains('mistral')) {
      return _testMistral(value);
    } else if (svc.contains('cohere')) {
      return _testCohere(value);
    } else if (svc.contains('openrouter')) {
      return _testOpenRouter(value);
    } else if (svc.contains('openai')) {
      return _testOpenAI(value);
    } else if (svc.contains('github')) {
      return _testGitHub(value);
    }

    return 'unsupported';
  }

  /// Helper for standard Bearer-authenticated endpoints
  static Future<String> _testBearerEndpoint({
    required String url,
    required String key,
    Map<String, String>? extraHeaders,
  }) async {
    try {
      final headers = {
        'Authorization': 'Bearer $key',
        ...?extraHeaders,
      };

      final response = await http
          .get(Uri.parse(url), headers: headers)
          .timeout(_timeoutDuration);

      if (response.statusCode == 200) {
        return 'valid';
      } else if (response.statusCode == 400 ||
          response.statusCode == 401 ||
          response.statusCode == 403) {
        return 'invalid';
      }
      return 'error: ${response.statusCode}';
    } on TimeoutException {
      return 'timeout';
    } catch (_) {
      return 'network_error';
    }
  }

  static Future<String> _testOpenAI(String key) {
    return _testBearerEndpoint(
      url: 'https://api.openai.com/v1/models',
      key: key,
    );
  }

  static Future<String> _testAnthropic(String key) async {
    try {
      final response = await http.get(
        Uri.parse('https://api.anthropic.com/v1/models'),
        headers: {
          'x-api-key': key,
          'anthropic-version': '2023-06-01',
        },
      ).timeout(_timeoutDuration);

      if (response.statusCode == 200) {
        return 'valid';
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        return 'invalid';
      }
      return 'error: ${response.statusCode}';
    } on TimeoutException {
      return 'timeout';
    } catch (_) {
      return 'network_error';
    }
  }

  static Future<String> _testGoogleGemini(String key) async {
    try {
      final response = await http
          .get(Uri.parse(
              'https://generativelanguage.googleapis.com/v1beta/models?key=$key'))
          .timeout(_timeoutDuration);

      if (response.statusCode == 200) {
        return 'valid';
      } else if (response.statusCode == 400 || response.statusCode == 403) {
        return 'invalid';
      }
      return 'error: ${response.statusCode}';
    } on TimeoutException {
      return 'timeout';
    } catch (_) {
      return 'network_error';
    }
  }

  static Future<String> _testGroq(String key) {
    return _testBearerEndpoint(
      url: 'https://api.groq.com/openai/v1/models',
      key: key,
    );
  }

  static Future<String> _testHuggingFace(String key) {
    return _testBearerEndpoint(
      url: 'https://huggingface.co/api/whoami-v2',
      key: key,
    );
  }

  static Future<String> _testMistral(String key) {
    return _testBearerEndpoint(
      url: 'https://api.mistral.ai/v1/models',
      key: key,
    );
  }

  static Future<String> _testCohere(String key) {
    return _testBearerEndpoint(
      url: 'https://api.cohere.com/v1/models',
      key: key,
    );
  }

  static Future<String> _testOpenRouter(String key) {
    return _testBearerEndpoint(
      url: 'https://openrouter.ai/api/v1/auth/key',
      key: key,
    );
  }

  static Future<String> _testGitHub(String key) {
    return _testBearerEndpoint(
      url: 'https://api.github.com/user',
      key: key,
      extraHeaders: {
        'Accept': 'application/vnd.github+json',
        'X-GitHub-Api-Version': '2022-11-28',
      },
    );
  }

  static Future<String> _testNvidia(String key) {
    return _testBearerEndpoint(
      url: 'https://integrate.api.nvidia.com/v1/models',
      key: key,
    );
  }

  static Future<String> _testGrok(String key) {
    return _testBearerEndpoint(
      url: 'https://api.x.ai/v1/models',
      key: key,
    );
  }
}
