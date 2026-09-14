import 'package:flutter/services.dart';

class ClipboardScanner {
  static String? _lastProcessedKey;

  // Common API Key Regex Patterns
  static final List<RegExp> _patterns = [
    RegExp(r'sk-[a-zA-Z0-9]{32,}'), // OpenAI, Stripe, etc.
    RegExp(r'AIza[0-9A-Za-z-_]{35}'), // Google
    RegExp(r'nvapi-[a-zA-Z0-9_-]{32,}'), // NVIDIA NIM
    RegExp(r'xai-[a-zA-Z0-9_-]{32,}'), // xAI (Grok)
    RegExp(r'(ghp|gho|ghu|ghs|ghr)_[a-zA-Z0-9]{36}'), // GitHub
    RegExp(r'(AKIA|A3T|AGPA|AIDA|AROA|AIPA|ANPA|ANVA|ASIA)[A-Z0-9]{16}'), // AWS
    // Generic long alphanumeric key (strict matching to avoid noise)
    RegExp(r'^[a-zA-Z0-9-_]{32,64}$'), 
  ];

  /// Scans the clipboard for recognized API key formats.
  /// Returns the extracted key if found and not previously processed, otherwise null.
  static Future<String?> scanClipboard() async {
    try {
      final clipboardData = await Clipboard.getData(Clipboard.kTextPlain);
      final text = clipboardData?.text?.trim();
      
      if (text == null || text.isEmpty) return null;

      for (final pattern in _patterns) {
        final match = pattern.firstMatch(text);
        if (match != null) {
          final extractedKey = match.group(0)!;
          
          if (extractedKey != _lastProcessedKey) {
            _lastProcessedKey = extractedKey;
            return extractedKey;
          }
          break; // Avoid checking other patterns if one already matched
        }
      }
    } catch (e) {
      // Ignore clipboard access errors (e.g. denied permissions)
    }
    
    return null;
  }
  
  /// Resets the last processed key (useful for testing or manual overrides)
  static void reset() {
    _lastProcessedKey = null;
  }
}
