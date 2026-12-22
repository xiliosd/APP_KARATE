import 'dart:isolate';

import 'package:flutter/services.dart';

import 'sound_synth.dart';

/// The dojo's sounds during practice, heard from 2–3 m away: the gong that
/// ends a hold and the wooden clap (hyoshigi) that counts down.
abstract class SoundService {
  /// Prepares the sounds ahead of time, so the first one is not late.
  Future<void> warmUp();
  Future<void> playGong();
  Future<void> playHyoshigi();
}

/// Plays the synthesised sounds with Android's AudioTrack through a method
/// channel of `MainActivity`; no audio package or asset file is needed.
class PlatformSoundService implements SoundService {
  static const MethodChannel channel = MethodChannel(
    'co.appkarate.app_karate/sound',
  );

  Future<_SoundBytes>? _bytes;

  /// Synthesis takes millions of sin/exp calls: it runs on another isolate
  /// so neither the UI nor the gong at the end of a hold waits for it.
  @override
  Future<void> warmUp() async {
    try {
      await _loadBytes();
    } on Object {
      // A failed synthesis is retried on the next play.
      return;
    }
  }

  @override
  Future<void> playGong() => _play((bytes) => bytes.gong);

  @override
  Future<void> playHyoshigi() => _play((bytes) => bytes.hyoshigi);

  Future<_SoundBytes> _loadBytes() {
    return _bytes ??= Isolate.run(_SoundBytes.synthesize)
        .catchError((Object error) {
          _bytes = null;
          throw error;
        });
  }

  /// Returns once the sound has started; a missing platform side (tests,
  /// other platforms), a failing audio track or synthesis is just silence.
  Future<void> _play(Uint8List Function(_SoundBytes bytes) choose) async {
    try {
      final bytes = await _loadBytes();
      await channel.invokeMethod<void>('playPcm', {
        'pcm': choose(bytes),
        'sampleRate': soundSampleRate,
      });
    } on Object {
      // MissingPluginException, PlatformException or a failed synthesis.
      return;
    }
  }
}

/// Both sounds as the bytes the platform side plays.
class _SoundBytes {
  const _SoundBytes(this.gong, this.hyoshigi);

  /// Runs on a background isolate; the result is moved back, not copied.
  static _SoundBytes synthesize() => _SoundBytes(
    pcmToBytes(synthesizeGong()),
    pcmToBytes(synthesizeHyoshigi()),
  );

  final Uint8List gong;
  final Uint8List hyoshigi;
}
