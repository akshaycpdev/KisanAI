import 'package:flutter_tts/flutter_tts.dart';

class TTSService {
  static final FlutterTts _tts = FlutterTts();

  static Future<void> speak({
    required String crop,
    required String disease,
    required double confidence,
  }) async {
    await _tts.setLanguage("en-US");
    await _tts.setSpeechRate(0.45);

    await _tts.speak(
      "Plant identified as $crop. "
      "Detected disease is $disease. "
      "Confidence is ${confidence.toStringAsFixed(1)} percent.",
    );
  }

  static Future<void> stop() async {
    await _tts.stop();
  }
}