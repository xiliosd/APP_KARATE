import 'dart:async';
import 'dart:math';

import 'package:flutter_tts/flutter_tts.dart';

abstract class VoiceService {
  /// Completes when the phrase has been spoken (or gave up, see
  /// [FlutterTtsVoiceService.timeoutFor]); never throws for a missing engine.
  Future<void> speak(String text, {required String languageCode});
  Future<void> stop();
}

/// Thin wrapper over the platform text-to-speech engine.
class FlutterTtsVoiceService implements VoiceService {
  FlutterTtsVoiceService([FlutterTts? tts]) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;
  bool _configured = false;

  /// Longest wait for a phrase: at least 5 s, plus 100 ms per character, so
  /// a missing or failing engine cannot block the practice flow forever.
  static Duration timeoutFor(String text) {
    return Duration(milliseconds: max(5000, text.length * 100));
  }

  @override
  Future<void> speak(String text, {required String languageCode}) async {
    try {
      if (!_configured) {
        await _tts.awaitSpeakCompletion(true);
        _configured = true;
      }
      // An unsupported language quietly keeps the engine's current voice.
      await _tts.setLanguage(languageCode);
      await _tts.speak(text).timeout(timeoutFor(text));
    } on TimeoutException {
      await stop();
    } on Object {
      // Voice is a convenience: any engine failure must not break practice.
      return;
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _tts.stop();
    } on Object {
      return;
    }
  }
}
