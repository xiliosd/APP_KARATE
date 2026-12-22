import 'package:app_karate/data/sound/sound_service.dart';
import 'package:app_karate/data/sound/sound_synth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const channel = PlatformSoundService.channel;

  late List<MethodCall> calls;

  setUp(() {
    calls = [];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
  });

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('uses the app sound channel', () {
    expect(channel.name, 'co.appkarate.app_karate/sound');
  });

  test('playGong sends the gong PCM and the sample rate', () async {
    await PlatformSoundService().playGong();

    final call = calls.single;
    expect(call.method, 'playPcm');
    final arguments = call.arguments as Map<Object?, Object?>;
    expect(arguments['sampleRate'], soundSampleRate);
    expect(arguments['pcm'], isA<Uint8List>());
    expect(arguments['pcm'], pcmToBytes(gongPcm()));
  });

  test('playHyoshigi sends the hyoshigi PCM and the sample rate', () async {
    await PlatformSoundService().playHyoshigi();

    final arguments = calls.single.arguments as Map<Object?, Object?>;
    expect(calls.single.method, 'playPcm');
    expect(arguments['sampleRate'], soundSampleRate);
    expect(arguments['pcm'], pcmToBytes(hyoshigiPcm()));
  });

  test('a missing platform side is a no-op', () async {
    messenger.setMockMethodCallHandler(channel, null);

    await expectLater(PlatformSoundService().playGong(), completes);
  });

  test('a platform error is swallowed', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      throw PlatformException(code: 'audio', message: 'no track');
    });

    await expectLater(PlatformSoundService().playHyoshigi(), completes);
  });
}
