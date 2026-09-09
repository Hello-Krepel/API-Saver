import 'package:http/http.dart' as http;
import '../models/api_key.dart';

class KeyTesterService {
  /// Attempts to test an API key against its service.
  /// Returns 'valid', 'invalid', 'unsupported', or an error message.
  static Future<String> testKey(ApiKey key) async {
    final value = key.keyValue;
    
    // Determine provider via token prefix
    if (value.startsWith('sk-')) {
      return _testOpenAI(value);
    } else if (value.startsWith('ghp_') || value.startsWith('gho_') || value.startsWith('ghu_') || value.startsWith('ghs_') || value.startsWith('ghr_')) {
      return _testGitHub(value);
    }
    
    // Fallback: determine provider via service name
    final svc = key.service.toLowerCase();
    if (svc.contains('openai')) {
      return _testOpenAI(value);
    } else if (svc.contains('github')) {
      return _testGitHub(value);
    }
    
    return 'unsupported';
  }

  static Future<String> _testOpenAI(String key) async {
    try {
      final response = await http.get(
        Uri.parse('https://api.openai.com/v1/models'),
        headers: {
          'Authorization': 'Bearer $key',
        },
      );
      
      if (response.statusCode == 200) {
        return 'valid';
      } else if (response.statusCode == 401) {
        return 'invalid';
      }
      return 'error: ${response.statusCode}';
    } catch (e) {
      return 'network_error';
    }
  }

  static Future<String> _testGitHub(String key) async {
    try {
      final response = await http.get(
        Uri.parse('https://api.github.com/user'),
        headers: {
          'Authorization': 'Bearer $key',
          'Accept': 'application/vnd.github+json',
          'X-GitHub-Api-Version': '2022-11-28',
        },
      );
      
      if (response.statusCode == 200) {
        return 'valid';
      } else if (response.statusCode == 401) {
        return 'invalid';
      }
      return 'error: ${response.statusCode}';
    } catch (e) {
      return 'network_error';
    }
  }
}
