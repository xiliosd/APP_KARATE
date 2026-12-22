import 'package:flutter/services.dart';

import 'sound_synth.dart';

/// The dojo's sounds during practice, heard from 2–3 m away: the gong that
/// ends a hold and the wooden clap (hyoshigi) that counts down.
abstract class SoundService {
  Future<void> playGong();
  Future<void> playHyoshigi();
}

/// Plays the synthesised sounds with Android's AudioTrack through a method
/// channel of `MainActivity`; no audio package or asset file is needed.
class PlatformSoundService implements SoundService {
  static const MethodChannel channel = MethodChannel(
    'co.appkarate.app_karate/sound',
  );

  // Built on first use: the gong takes a few tens of milliseconds to
  // synthesise, so nothing is paid at startup.
  late final Uint8List _gongBytes = pcmToBytes(gongPcm());
  late final Uint8List _hyoshigiBytes = pcmToBytes(hyoshigiPcm());

  @override
  Future<void> playGong() => _play(_gongBytes);

  @override
  Future<void> playHyoshigi() => _play(_hyoshigiBytes);

  /// Returns once the sound has started; a missing platform side (tests,
  /// other platforms) or a failing audio track is just silence.
  Future<void> _play(Uint8List pcm) async {
    try {
      await channel.invokeMethod<void>('playPcm', {
        'pcm': pcm,
        'sampleRate': soundSampleRate,
      });
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }
}
