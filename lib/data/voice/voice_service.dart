import 'package:flutter_tts/flutter_tts.dart';

abstract class VoiceService {
  /// Completes when the phrase has been spoken.
  Future<void> speak(String text, {required String languageCode});
  Future<void> stop();
}

/// Thin wrapper over the platform text-to-speech engine.
class FlutterTtsVoiceService implements VoiceService {
  FlutterTtsVoiceService([FlutterTts? tts]) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;
  bool _configured = false;

  @override
  Future<void> speak(String text, {required String languageCode}) async {
    if (!_configured) {
      await _tts.awaitSpeakCompletion(true);
      _configured = true;
    }
    await _tts.setLanguage(languageCode);
    await _tts.speak(text);
  }

  @override
  Future<void> stop() async {
    await _tts.stop();
  }
}
