import 'dart:async';

import 'package:flutter/services.dart';

/// Marks the end of a hold without words, for practice with the voice off:
/// a strong vibration and the system's click sound.
///
/// Android ignores [SystemSoundType.alert] (desktop only), so the click is
/// the only system sound available without an audio package; it plays when
/// the phone's touch sounds are on.
void signalHoldEnd() {
  _ignoreFailure(HapticFeedback.heavyImpact());
  _ignoreFailure(SystemSound.play(SystemSoundType.click));
}

void _ignoreFailure(Future<void> signal) {
  unawaited(signal.catchError((Object _) {}));
}
