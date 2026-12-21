import 'dart:async';

import 'package:app_karate/data/voice/voice_service.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tts/flutter_tts.dart';

class _FakeTts extends Fake implements FlutterTts {
  Completer<dynamic>? speaking;
  bool stopped = false;
  bool failSetLanguage = false;
  final List<String> spoken = [];

  @override
  Future<dynamic> awaitSpeakCompletion(bool awaitCompletion) async => 1;

  @override
  Future<dynamic> setLanguage(String language) async {
    if (failSetLanguage) throw Exception('unsupported');
    return 1;
  }

  @override
  Future<dynamic> speak(String text, {bool focus = false}) {
    spoken.add(text);
    return (speaking = Completer<dynamic>()).future;
  }

  @override
  Future<dynamic> stop() async {
    stopped = true;
    return 1;
  }
}

void main() {
  test('timeout grows with text length and has a 5 s floor', () {
    expect(
      FlutterTtsVoiceService.timeoutFor('hola'),
      const Duration(seconds: 5),
    );
    expect(
      FlutterTtsVoiceService.timeoutFor('a' * 100),
      const Duration(seconds: 10),
    );
  });

  test('speak completes when speaking finishes', () async {
    final tts = _FakeTts();
    final service = FlutterTtsVoiceService(tts);

    final future = service.speak('hola', languageCode: 'es');
    await pumpEventQueue();
    tts.speaking!.complete(1);
    await future;

    expect(tts.spoken, ['hola']);
    expect(tts.stopped, isFalse);
  });

  test('speak gives up after the timeout and stops the engine', () {
    fakeAsync((async) {
      final tts = _FakeTts();
      var done = false;
      FlutterTtsVoiceService(tts)
          .speak('hola', languageCode: 'es')
          .then((_) => done = true);

      async.elapse(const Duration(seconds: 4));
      expect(done, isFalse);
      async.elapse(const Duration(seconds: 2));

      expect(done, isTrue);
      expect(tts.stopped, isTrue);
    });
  });

  test('engine failure does not throw', () async {
    final tts = _FakeTts()..failSetLanguage = true;

    await FlutterTtsVoiceService(tts).speak('hola', languageCode: 'xx');
  });
}
