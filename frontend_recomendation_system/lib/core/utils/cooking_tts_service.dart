import 'package:flutter/services.dart';

/// Dịch vụ đọc to hướng dẫn nấu ăn bằng tiếng Việt qua Native Android `TextToSpeech`.
class CookingTtsService {
  CookingTtsService._();

  static const MethodChannel _channel = MethodChannel('bep_que/tts');

  static Future<bool> speak(String text) async {
    final String clean = text.trim();
    if (clean.isEmpty) return false;
    try {
      await _channel.invokeMethod<void>(
        'speak',
        <String, String>{'text': clean},
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> stop() async {
    try {
      await _channel.invokeMethod<void>('stop');
    } catch (_) {
      // Bỏ qua an toàn trên Web / iOS / môi trường test.
    }
  }
}
