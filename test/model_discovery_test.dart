import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:api_key_manager/models/api_key.dart';
import 'package:api_key_manager/core/model_discovery_service.dart';

void main() {
  group('AccessibleModel and ModelDiscoveryService', () {
    test('Correctly parses OpenAI models response', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.toString(), 'https://api.openai.com/v1/models');
        expect(request.headers['Authorization'], 'Bearer sk-testkey12345');

        final responseJson = {
          "object": "list",
          "data": [
            {"id": "gpt-4o", "object": "model", "created": 1715368132, "owned_by": "system"},
            {"id": "gpt-4o-mini", "object": "model", "created": 1721290114, "owned_by": "system"},
            {"id": "text-embedding-3-small", "object": "model", "created": 1705948997, "owned_by": "system"}
          ]
        };

        return http.Response(jsonEncode(responseJson), 200, headers: {'content-type': 'application/json'});
      });

      final service = ModelDiscoveryService(client: mockClient);
      final key = ApiKey(id: '1', name: 'OpenAI Test', service: 'OpenAI', keyValue: 'sk-testkey12345');

      final result = await service.fetchAccessibleModels(key);

      expect(result.isSuccess, isTrue);
      expect(result.providerName, 'OpenAI');
      expect(result.models.length, 3);
      expect(result.models.first.id, 'gpt-4o');
      expect(result.models[1].id, 'gpt-4o-mini');
    });

    test('Correctly parses Google Gemini models response', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.toString(), contains('generativelanguage.googleapis.com'));
        expect(request.url.queryParameters['key'], 'AIzaSyFakeKey123');

        final responseJson = {
          "models": [
            {
              "name": "models/gemini-1.5-flash",
              "version": "001",
              "displayName": "Gemini 1.5 Flash",
              "description": "Fast and versatile multimodal model",
              "inputTokenLimit": 1048576,
              "supportedGenerationMethods": ["generateContent", "countTokens"]
            },
            {
              "name": "models/gemini-1.5-pro",
              "version": "001",
              "displayName": "Gemini 1.5 Pro",
              "description": "Mid-size multimodal model",
              "inputTokenLimit": 2097152,
              "supportedGenerationMethods": ["generateContent", "countTokens"]
            }
          ]
        };

        return http.Response(jsonEncode(responseJson), 200, headers: {'content-type': 'application/json'});
      });

      final service = ModelDiscoveryService(client: mockClient);
      final key = ApiKey(id: '2', name: 'Gemini Key', service: 'Google Gemini', keyValue: 'AIzaSyFakeKey123');

      final result = await service.fetchAccessibleModels(key);

      expect(result.isSuccess, isTrue);
      expect(result.providerName, 'Google Gemini');
      expect(result.models.length, 2);
      expect(result.models.first.id, 'gemini-1.5-flash');
      expect(result.models.first.contextWindow, 1048576);
      expect(result.models.first.capabilities, contains('generateContent'));
    });

    test('Correctly parses Anthropic Claude models response', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.toString(), 'https://api.anthropic.com/v1/models');
        expect(request.headers['x-api-key'], 'sk-ant-fakekey987');

        final responseJson = {
          "data": [
            {
              "id": "claude-3-5-sonnet-20241022",
              "display_name": "Claude 3.5 Sonnet",
              "type": "model",
              "created_at": "2024-10-22T00:00:00Z"
            },
            {
              "id": "claude-3-5-haiku-20241022",
              "display_name": "Claude 3.5 Haiku",
              "type": "model",
              "created_at": "2024-10-22T00:00:00Z"
            }
          ]
        };

        return http.Response(jsonEncode(responseJson), 200, headers: {'content-type': 'application/json'});
      });

      final service = ModelDiscoveryService(client: mockClient);
      final key = ApiKey(id: '3', name: 'Claude Key', service: 'Anthropic', keyValue: 'sk-ant-fakekey987');

      final result = await service.fetchAccessibleModels(key);

      expect(result.isSuccess, isTrue);
      expect(result.providerName, 'Anthropic');
      expect(result.models.length, 2);
      expect(result.models.any((m) => m.id == 'claude-3-5-sonnet-20241022'), isTrue);
    });

    test('Handles 401 Unauthorized error response gracefully', () async {
      final mockClient = MockClient((request) async {
        return http.Response('{"error":{"message":"Incorrect API key provided"}}', 401);
      });

      final service = ModelDiscoveryService(client: mockClient);
      final key = ApiKey(id: '4', name: 'Bad Key', service: 'OpenAI', keyValue: 'sk-invalid');

      final result = await service.fetchAccessibleModels(key);

      expect(result.isSuccess, isFalse);
      expect(result.errorMessage, contains('Authentication failed'));
      expect(result.models, isEmpty);
    });

    test('Reports unsupported providers cleanly', () async {
      final service = ModelDiscoveryService();
      final key = ApiKey(id: '5', name: 'DB Key', service: 'PostgreSQL', keyValue: 'postgres://user:pass@host');

      final result = await service.fetchAccessibleModels(key);

      expect(result.isSuccess, isFalse);
      expect(result.errorMessage, contains('not supported'));
    });

    test('Correctly parses NVIDIA NIM models response', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.toString(), 'https://integrate.api.nvidia.com/v1/models');
        expect(request.headers['Authorization'], 'Bearer nvapi-test12345');

        final responseJson = {
          "object": "list",
          "data": [
            {"id": "meta/llama-3.1-70b-instruct", "object": "model", "owned_by": "nvidia"},
            {"id": "mistralai/mistral-large", "object": "model", "owned_by": "nvidia"},
            {"id": "nvidia/nemotron-4-340b-instruct", "object": "model", "owned_by": "nvidia"}
          ]
        };

        return http.Response(jsonEncode(responseJson), 200, headers: {'content-type': 'application/json'});
      });

      final service = ModelDiscoveryService(client: mockClient);
      final key = ApiKey(id: '6', name: 'NVIDIA Key', service: 'NVIDIA', keyValue: 'nvapi-test12345');

      final result = await service.fetchAccessibleModels(key);

      expect(result.isSuccess, isTrue);
      expect(result.providerName, 'NVIDIA NIM');
      expect(result.models.length, 3);
      expect(result.models.first.id, 'meta/llama-3.1-70b-instruct');
    });

    test('Correctly parses xAI Grok models response', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.toString(), 'https://api.x.ai/v1/models');
        expect(request.headers['Authorization'], 'Bearer xai-test67890');

        final responseJson = {
          "object": "list",
          "data": [
            {"id": "grok-beta", "created": 1710000000, "object": "model", "owned_by": "xai"},
            {"id": "grok-2-1212", "created": 1715000000, "object": "model", "owned_by": "xai"},
            {"id": "grok-2-vision-1212", "created": 1715000000, "object": "model", "owned_by": "xai"}
          ]
        };

        return http.Response(jsonEncode(responseJson), 200, headers: {'content-type': 'application/json'});
      });

      final service = ModelDiscoveryService(client: mockClient);
      final key = ApiKey(id: '7', name: 'Grok Key', service: 'xAI', keyValue: 'xai-test67890');

      final result = await service.fetchAccessibleModels(key);

      expect(result.isSuccess, isTrue);
      expect(result.providerName, 'xAI (Grok)');
      expect(result.models.length, 3);
      expect(result.models.any((m) => m.id == 'grok-beta'), isTrue);
    });
  });
}
