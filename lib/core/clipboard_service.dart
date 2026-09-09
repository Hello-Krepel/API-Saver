import 'dart:async';
import 'package:flutter/services.dart';

class ClipboardService {
  static Timer? _timer;

  static void copyToClipboard(String text, {bool clearAfter30s = true}) {
    Clipboard.setData(ClipboardData(text: text));
    
    _timer?.cancel();
    if (clearAfter30s) {
      _timer = Timer(const Duration(seconds: 30), () {
        Clipboard.setData(const ClipboardData(text: ''));
      });
    }
  }
}
