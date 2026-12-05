import 'package:flutter_tts/flutter_tts.dart';

/// Reads text aloud. Urdu voice depends on the voices installed on the phone.
class Speaker {
  static final FlutterTts _tts = FlutterTts();
  static String _code(String lang) => lang == 'ur' ? 'ur-PK' : (lang == 'ps' ? 'ps-AF' : 'en-US');

  static Future<void> say(String text, String lang) async {
    try {
      await _tts.stop();
      await _tts.setLanguage(_code(lang));
      await _tts.setSpeechRate(0.42);
      await _tts.speak(text);
    } catch (_) {}
  }

  static Future<void> stop() async {
    try { await _tts.stop(); } catch (_) {}
  }
}
