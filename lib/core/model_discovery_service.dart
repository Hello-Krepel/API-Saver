import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/api_key.dart';
import '../models/accessible_model.dart';

class ModelDiscoveryService {
  static const Duration _timeoutDuration = Duration(seconds: 12);

  final http.Client _client;

  ModelDiscoveryService({http.Client? client})
      : _client = client ?? http.Client();

  /// Identifies the provider and queries the live models accessible with the given [key].
  Future<ModelDiscoveryResult> fetchAccessibleModels(ApiKey key) async {
    var value = key.keyValue.trim();
    if ((value.startsWith('"') && value.endsWith('"')) ||
        (value.startsWith("'") && value.endsWith("'"))) {
      value = value.substring(1, value.length - 1).trim();
    }
    final svc = key.service.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

    // 1. Identify by token prefix
    if (value.startsWith('sk-ant-')) {
      return _fetchAnthropic(value);
    } else if (value.startsWith('AIza')) {
      return _fetchGemini(value);
    } else if (value.startsWith('gsk_')) {
      return _fetchGroq(value);
    } else if (value.startsWith('nvapi-')) {
      return _fetchNvidia(value);
    } else if (value.startsWith('xai-')) {
      return _fetchGrok(value);
    } else if (value.startsWith('sk-or-')) {
      return _fetchOpenRouter(value);
    } else if (value.startsWith('sk-')) {
      return _fetchOpenAI(value);
    }

    // 2. Identify by service name
    if (svc.contains('gemini') || svc.contains('google')) {
      return _fetchGemini(value);
    } else if (svc.contains('anthropic') || svc.contains('claude')) {
      return _fetchAnthropic(value);
    } else if (svc.contains('groq')) {
      return _fetchGroq(value);
    } else if (svc.contains('nvidia') || svc.contains('nim')) {
      return _fetchNvidia(value);
    } else if (svc.contains('grok') || svc.contains('xai') || svc == 'x.ai') {
      return _fetchGrok(value);
    } else if (svc.contains('mistral')) {
      return _fetchMistral(value);
    } else if (svc.contains('cohere')) {
      return _fetchCohere(value);
    } else if (svc.contains('openrouter')) {
      return _fetchOpenRouter(value);
    } else if (svc.contains('openai')) {
      return _fetchOpenAI(value);
    }

    return ModelDiscoveryResult.failure(
      providerName: key.service,
      errorMessage:
          "Live model listing is not supported for '${key.service}'. Supported providers: OpenAI, Google Gemini, Anthropic, Groq, Mistral AI, Cohere, OpenRouter, NVIDIA NIM, and xAI (Grok).",
    );
  }

  // --- Provider Implementations ---

  Future<ModelDiscoveryResult> _fetchOpenAI(String key) async {
    const provider = 'OpenAI';
    try {
      final response = await _client.get(
        Uri.parse('https://api.openai.com/v1/models'),
        headers: {'Authorization': 'Bearer $key'},
      ).timeout(_timeoutDuration);

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final rawList = decoded['data'] as List<dynamic>? ?? [];
        final models = rawList
            .whereType<Map<String, dynamic>>()
            .map((m) => AccessibleModel.fromOpenAI(m))
            .toList();

        // Sort alphabetically by ID
        models.sort((a, b) => a.id.compareTo(b.id));
        return ModelDiscoveryResult.success(
            providerName: provider, models: models);
      }
      return _handleHttpError(provider, response.statusCode, response.body);
    } on TimeoutException {
      return ModelDiscoveryResult.failure(
          providerName: provider,
          errorMessage: 'Request timed out after 12 seconds.');
    } catch (e) {
      return ModelDiscoveryResult.failure(
          providerName: provider,
          errorMessage: 'Network error: ${e.toString()}');
    }
  }

  Future<ModelDiscoveryResult> _fetchGemini(String key) async {
    const provider = 'Google Gemini';
    try {
      final response = await _client
          .get(
            Uri.parse(
                'https://generativelanguage.googleapis.com/v1beta/models?key=$key&pageSize=100'),
          )
          .timeout(_timeoutDuration);

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final rawList = decoded['models'] as List<dynamic>? ?? [];
        final models = rawList
            .whereType<Map<String, dynamic>>()
            .map((m) => AccessibleModel.fromGemini(m))
            .toList();

        models.sort((a, b) => a.name.compareTo(b.name));
        return ModelDiscoveryResult.success(
            providerName: provider, models: models);
      }
      return _handleHttpError(provider, response.statusCode, response.body);
    } on TimeoutException {
      return ModelDiscoveryResult.failure(
          providerName: provider,
          errorMessage: 'Request timed out after 12 seconds.');
    } catch (e) {
      return ModelDiscoveryResult.failure(
          providerName: provider,
          errorMessage: 'Network error: ${e.toString()}');
    }
  }

  Future<ModelDiscoveryResult> _fetchAnthropic(String key) async {
    const provider = 'Anthropic';
    try {
      final response = await _client.get(
        Uri.parse('https://api.anthropic.com/v1/models'),
        headers: {
          'x-api-key': key,
          'anthropic-version': '2023-06-01',
        },
      ).timeout(_timeoutDuration);

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final rawList = decoded['data'] as List<dynamic>? ?? [];
        final models = rawList
            .whereType<Map<String, dynamic>>()
            .map((m) => AccessibleModel.fromAnthropic(m))
            .toList();

        models.sort((a, b) => a.name.compareTo(b.name));
        return ModelDiscoveryResult.success(
            providerName: provider, models: models);
      }
      return _handleHttpError(provider, response.statusCode, response.body);
    } on TimeoutException {
      return ModelDiscoveryResult.failure(
          providerName: provider,
          errorMessage: 'Request timed out after 12 seconds.');
    } catch (e) {
      return ModelDiscoveryResult.failure(
          providerName: provider,
          errorMessage: 'Network error: ${e.toString()}');
    }
  }

  Future<ModelDiscoveryResult> _fetchGroq(String key) async {
    const provider = 'Groq';
    try {
      final response = await _client.get(
        Uri.parse('https://api.groq.com/openai/v1/models'),
        headers: {'Authorization': 'Bearer $key'},
      ).timeout(_timeoutDuration);

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final rawList = decoded['data'] as List<dynamic>? ?? [];
        final models = rawList
            .whereType<Map<String, dynamic>>()
            .map((m) => AccessibleModel.fromGroq(m))
            .toList();

        models.sort((a, b) => a.id.compareTo(b.id));
        return ModelDiscoveryResult.success(
            providerName: provider, models: models);
      }
      return _handleHttpError(provider, response.statusCode, response.body);
    } on TimeoutException {
      return ModelDiscoveryResult.failure(
          providerName: provider,
          errorMessage: 'Request timed out after 12 seconds.');
    } catch (e) {
      return ModelDiscoveryResult.failure(
          providerName: provider,
          errorMessage: 'Network error: ${e.toString()}');
    }
  }

  Future<ModelDiscoveryResult> _fetchMistral(String key) async {
    const provider = 'Mistral AI';
    try {
      final response = await _client.get(
        Uri.parse('https://api.mistral.ai/v1/models'),
        headers: {'Authorization': 'Bearer $key'},
      ).timeout(_timeoutDuration);

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final rawList = decoded['data'] as List<dynamic>? ?? [];
        final models = rawList
            .whereType<Map<String, dynamic>>()
            .map((m) => AccessibleModel.fromMistral(m))
            .toList();

        models.sort((a, b) => a.name.compareTo(b.name));
        return ModelDiscoveryResult.success(
            providerName: provider, models: models);
      }
      return _handleHttpError(provider, response.statusCode, response.body);
    } on TimeoutException {
      return ModelDiscoveryResult.failure(
          providerName: provider,
          errorMessage: 'Request timed out after 12 seconds.');
    } catch (e) {
      return ModelDiscoveryResult.failure(
          providerName: provider,
          errorMessage: 'Network error: ${e.toString()}');
    }
  }

  Future<ModelDiscoveryResult> _fetchCohere(String key) async {
    const provider = 'Cohere';
    try {
      final response = await _client.get(
        Uri.parse('https://api.cohere.com/v1/models'),
        headers: {'Authorization': 'Bearer $key'},
      ).timeout(_timeoutDuration);

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final rawList = decoded['models'] as List<dynamic>? ?? [];
        final models = rawList
            .whereType<Map<String, dynamic>>()
            .map((m) => AccessibleModel.fromCohere(m))
            .toList();

        models.sort((a, b) => a.name.compareTo(b.name));
        return ModelDiscoveryResult.success(
            providerName: provider, models: models);
      }
      return _handleHttpError(provider, response.statusCode, response.body);
    } on TimeoutException {
      return ModelDiscoveryResult.failure(
          providerName: provider,
          errorMessage: 'Request timed out after 12 seconds.');
    } catch (e) {
      return ModelDiscoveryResult.failure(
          providerName: provider,
          errorMessage: 'Network error: ${e.toString()}');
    }
  }

  Future<ModelDiscoveryResult> _fetchOpenRouter(String key) async {
    const provider = 'OpenRouter';
    try {
      final response = await _client.get(
        Uri.parse('https://openrouter.ai/api/v1/models'),
        headers: {'Authorization': 'Bearer $key'},
      ).timeout(_timeoutDuration);

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final rawList = decoded['data'] as List<dynamic>? ?? [];
        final models = rawList
            .whereType<Map<String, dynamic>>()
            .map((m) => AccessibleModel.fromOpenRouter(m))
            .toList();

        models.sort((a, b) => a.name.compareTo(b.name));
        return ModelDiscoveryResult.success(
            providerName: provider, models: models);
      }
      return _handleHttpError(provider, response.statusCode, response.body);
    } on TimeoutException {
      return ModelDiscoveryResult.failure(
          providerName: provider,
          errorMessage: 'Request timed out after 12 seconds.');
    } catch (e) {
      return ModelDiscoveryResult.failure(
          providerName: provider,
          errorMessage: 'Network error: ${e.toString()}');
    }
  }

  Future<ModelDiscoveryResult> _fetchNvidia(String key) async {
    const provider = 'NVIDIA NIM';
    try {
      final response = await _client.get(
        Uri.parse('https://integrate.api.nvidia.com/v1/models'),
        headers: {'Authorization': 'Bearer $key'},
      ).timeout(_timeoutDuration);

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final rawList = decoded['data'] as List<dynamic>? ?? [];
        final models = rawList
            .whereType<Map<String, dynamic>>()
            .map((m) => AccessibleModel.fromNvidia(m))
            .toList();

        models.sort((a, b) => a.id.compareTo(b.id));
        return ModelDiscoveryResult.success(
            providerName: provider, models: models);
      }
      return _handleHttpError(provider, response.statusCode, response.body);
    } on TimeoutException {
      return ModelDiscoveryResult.failure(
          providerName: provider,
          errorMessage: 'Request timed out after 12 seconds.');
    } catch (e) {
      return ModelDiscoveryResult.failure(
          providerName: provider,
          errorMessage: 'Network error: ${e.toString()}');
    }
  }

  Future<ModelDiscoveryResult> _fetchGrok(String key) async {
    const provider = 'xAI (Grok)';
    try {
      final response = await _client.get(
        Uri.parse('https://api.x.ai/v1/models'),
        headers: {'Authorization': 'Bearer $key'},
      ).timeout(_timeoutDuration);

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final rawList = decoded['data'] as List<dynamic>? ?? [];
        final models = rawList
            .whereType<Map<String, dynamic>>()
            .map((m) => AccessibleModel.fromGrok(m))
            .toList();

        models.sort((a, b) => a.id.compareTo(b.id));
        return ModelDiscoveryResult.success(
            providerName: provider, models: models);
      }
      return _handleHttpError(provider, response.statusCode, response.body);
    } on TimeoutException {
      return ModelDiscoveryResult.failure(
          providerName: provider,
          errorMessage: 'Request timed out after 12 seconds.');
    } catch (e) {
      return ModelDiscoveryResult.failure(
          providerName: provider,
          errorMessage: 'Network error: ${e.toString()}');
    }
  }

  ModelDiscoveryResult _handleHttpError(
      String provider, int statusCode, String responseBody) {
    String? apiMessage;
    try {
      final parsed = jsonDecode(responseBody);
      if (parsed is Map && parsed.containsKey('error')) {
        final err = parsed['error'];
        if (err is Map && err.containsKey('message')) {
          apiMessage = err['message']?.toString();
        } else if (err is String) {
          apiMessage = err;
        }
      }
    } catch (_) {}

    if (statusCode == 401 || statusCode == 403) {
      return ModelDiscoveryResult.failure(
        providerName: provider,
        errorMessage: apiMessage != null
            ? 'Authentication failed ($statusCode): $apiMessage'
            : 'Authentication failed ($statusCode): The API key is invalid or lacks permission to view models.',
      );
    } else if (statusCode == 429) {
      return ModelDiscoveryResult.failure(
        providerName: provider,
        errorMessage: apiMessage != null
            ? 'Rate limit exceeded ($statusCode): $apiMessage'
            : 'Rate limit exceeded ($statusCode): Please wait a moment before trying again.',
      );
    }

    if (apiMessage != null) {
      return ModelDiscoveryResult.failure(
        providerName: provider,
        errorMessage: 'API Error ($statusCode): $apiMessage',
      );
    }

    return ModelDiscoveryResult.failure(
      providerName: provider,
      errorMessage: 'Server responded with status code $statusCode.',
    );
  }
}
