import 'dart:async';

import 'package:flutter/services.dart';

/// The silent part of the end of a hold: a strong vibration, felt even
/// with the sounds off. The gong is played by the `SoundService`.
void signalHoldEnd() {
  unawaited(HapticFeedback.heavyImpact().catchError((Object _) {}));
}
