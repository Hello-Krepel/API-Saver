import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:api_key_manager/core/clipboard_scanner.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  String? mockClipboardText;

  setUp(() {
    ClipboardScanner.reset();
    mockClipboardText = null;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (MethodCall methodCall) async {
      if (methodCall.method == 'Clipboard.setData') {
        mockClipboardText = (methodCall.arguments as Map)['text'] as String?;
        return null;
      } else if (methodCall.method == 'Clipboard.getData') {
        if (mockClipboardText == null) return null;
        return {'text': mockClipboardText};
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  group('ClipboardScanner', () {
    test('Detects OpenAI API key format from clipboard', () async {
      const openAiKey = 'sk-1234567890abcdef1234567890abcdef12';
      await Clipboard.setData(const ClipboardData(text: openAiKey));

      final detected = await ClipboardScanner.scanClipboard();
      expect(detected, equals(openAiKey));
    });

    test('Detects GitHub token format from clipboard', () async {
      const githubToken = 'ghp_1234567890abcdef1234567890abcdef1234';
      await Clipboard.setData(const ClipboardData(text: githubToken));

      final detected = await ClipboardScanner.scanClipboard();
      expect(detected, equals(githubToken));
    });

    test('Detects Google API key format from clipboard', () async {
      const googleKey = 'AIzaSyDummyKeyFormat1234567890abcde123';
      await Clipboard.setData(const ClipboardData(text: googleKey));

      final detected = await ClipboardScanner.scanClipboard();
      expect(detected, equals(googleKey));
    });

    test('Detects NVIDIA API key format from clipboard', () async {
      const nvidiaKey = 'nvapi-dummyNvidiaKey1234567890abcdef12345';
      await Clipboard.setData(const ClipboardData(text: nvidiaKey));

      final detected = await ClipboardScanner.scanClipboard();
      expect(detected, equals(nvidiaKey));
    });

    test('Detects xAI Grok API key format from clipboard', () async {
      const grokKey = 'xai-dummyGrokKey1234567890abcdef12345678';
      await Clipboard.setData(const ClipboardData(text: grokKey));

      final detected = await ClipboardScanner.scanClipboard();
      expect(detected, equals(grokKey));
    });

    test('Does not re-trigger on the same key twice consecutively', () async {
      const key = 'sk-1234567890abcdef1234567890abcdef12';
      await Clipboard.setData(const ClipboardData(text: key));

      final firstScan = await ClipboardScanner.scanClipboard();
      expect(firstScan, equals(key));

      final secondScan = await ClipboardScanner.scanClipboard();
      expect(secondScan, isNull);
    });

    test('Ignores standard prose or short sentences', () async {
      await Clipboard.setData(const ClipboardData(text: 'Hello world this is just normal text'));
      final detected = await ClipboardScanner.scanClipboard();
      expect(detected, isNull);
    });
  });
}
