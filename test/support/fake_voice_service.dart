import 'package:app_karate/data/voice/voice_service.dart';

/// [VoiceService] that records what was said instead of speaking.
class FakeVoiceService implements VoiceService {
  final List<String> spoken = [];
  final List<String> languageCodes = [];
  int stopCount = 0;

  /// Every call to [speak] or [stop], in order.
  int get callCount => spoken.length + stopCount;

  @override
  Future<void> speak(String text, {required String languageCode}) async {
    spoken.add(text);
    languageCodes.add(languageCode);
  }

  @override
  Future<void> stop() async {
    stopCount++;
  }
}
