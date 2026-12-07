import 'package:flutter_tts/flutter_tts.dart';

/// Phát âm từ vựng bằng Text-to-Speech của hệ điều hành.
class TtsService {
  late final FlutterTts _tts = FlutterTts();

  /// Trả về false nếu thiết bị không phát âm được (chưa cài bộ TTS...).
  /// [rate] là tốc độ đọc (0.0 - 1.0, mặc định 0.45), [pitch] là cao độ giọng (0.5 - 2.0).
  /// Với [wait] = true, hàm chỉ trả về khi đọc xong (dùng để phát nhiều câu liên tiếp).
  Future<bool> speak(
    String text, {
    String language = 'en-US',
    double rate = 0.45,
    double pitch = 1.0,
    bool wait = false,
  }) async {
    if (text.trim().isEmpty) return false;
    try {
      await _tts.setLanguage(language);
      await _tts.setSpeechRate(rate);
      await _tts.setPitch(pitch);
      await _tts.awaitSpeakCompletion(wait);
      await _tts.stop();
      await _tts.speak(text);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }

  Future<void> dispose() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
