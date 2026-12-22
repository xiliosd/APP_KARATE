import 'package:app_karate/data/sound/sound_service.dart';

/// [SoundService] that records what was played instead of playing it.
class FakeSoundService implements SoundService {
  static const String gong = 'gong';
  static const String hyoshigi = 'hyoshigi';

  /// [gong] and [hyoshigi], in the order they were played.
  final List<String> played = [];

  /// When set, every call records itself and then fails with it: as a
  /// failed future, or thrown before returning one if [failSynchronously].
  Object? error;
  bool failSynchronously = false;

  int warmUpCount = 0;

  @override
  Future<void> warmUp() async => warmUpCount++;

  @override
  Future<void> playGong() => _play(gong);

  @override
  Future<void> playHyoshigi() => _play(hyoshigi);

  Future<void> _play(String sound) {
    played.add(sound);
    final failure = error;
    if (failure == null) {
      return Future<void>.value();
    }
    if (failSynchronously) {
      throw failure;
    }
    return Future<void>.error(failure);
  }
}
