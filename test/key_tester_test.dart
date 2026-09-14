import 'package:flutter_test/flutter_test.dart';
import 'package:api_key_manager/core/key_tester_service.dart';
import 'package:api_key_manager/models/api_key.dart';

void main() {
  group('KeyTesterService Provider Recognition & Fallbacks', () {
    test('Recognizes Anthropic key via sk-ant- prefix', () async {
      final key = ApiKey(
        name: 'My Claude Key',
        service: 'Custom LLM',
        keyValue: 'sk-ant-api03-test-1234567890',
      );
      final result = await KeyTesterService.testKey(key);
      // Because it's a dummy key, endpoint will return invalid or network/timeout
      expect(['invalid', 'valid', 'network_error', 'timeout'], contains(result));
    });

    test('Recognizes Google Gemini key via AIza prefix', () async {
      final key = ApiKey(
        name: 'Gemini Flash',
        service: 'AI Provider',
        keyValue: 'AIzaSyDummyTestKey1234567890abcdef',
      );
      final result = await KeyTesterService.testKey(key);
      expect(['invalid', 'valid', 'network_error', 'timeout'], contains(result));
    });

    test('Recognizes Groq key via gsk_ prefix', () async {
      final key = ApiKey(
        name: 'Groq Llama',
        service: 'Fast Inference',
        keyValue: 'gsk_dummyGroqKey1234567890',
      );
      final result = await KeyTesterService.testKey(key);
      expect(['invalid', 'valid', 'network_error', 'timeout'], contains(result));
    });

    test('Recognizes Hugging Face key via hf_ prefix', () async {
      final key = ApiKey(
        name: 'HF Token',
        service: 'ML Hub',
        keyValue: 'hf_dummyHuggingFaceToken12345',
      );
      final result = await KeyTesterService.testKey(key);
      expect(['invalid', 'valid', 'network_error', 'timeout'], contains(result));
    });

    test('Recognizes NVIDIA key via nvapi- prefix', () async {
      final key = ApiKey(
        name: 'NVIDIA NIM Key',
        service: 'AI Provider',
        keyValue: 'nvapi-dummyNvidiaToken1234567890abcdef',
      );
      final result = await KeyTesterService.testKey(key);
      expect(['invalid', 'valid', 'network_error', 'timeout'], contains(result));
    });

    test('Recognizes Grok key via xai- prefix', () async {
      final key = ApiKey(
        name: 'Grok Key',
        service: 'LLM Service',
        keyValue: 'xai-dummyGrokToken1234567890abcdef',
      );
      final result = await KeyTesterService.testKey(key);
      expect(['invalid', 'valid', 'network_error', 'timeout'], contains(result));
    });

    test('Returns unsupported for unknown provider with generic key', () async {
      final key = ApiKey(
        name: 'Internal Secret',
        service: 'MyInternalService',
        keyValue: 'secret_token_abcdef12345',
      );
      final result = await KeyTesterService.testKey(key);
      expect(result, 'unsupported');
    });

    test('Fallback: recognizes service name when key has no recognizable prefix', () async {
      final key = ApiKey(
        name: 'Mistral Medium',
        service: 'Mistral AI',
        keyValue: 'customformattoken12345',
      );
      final result = await KeyTesterService.testKey(key);
      expect(['invalid', 'valid', 'network_error', 'timeout'], contains(result));
    });
  });
}
