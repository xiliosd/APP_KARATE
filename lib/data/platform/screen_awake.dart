import 'package:flutter/services.dart';

/// Keeps the phone's screen on while the practitioner trains meters away
/// from it. Uses a window flag on Android; no package is needed.
class ScreenAwake {
  const ScreenAwake._();

  static const MethodChannel _channel = MethodChannel(
    'co.appkarate.app_karate/screen',
  );

  /// A missing platform side (tests, other platforms) is not an error: the
  /// screen just may dim.
  static Future<void> keepOn(bool enabled) async {
    try {
      await _channel.invokeMethod<void>('keepOn', enabled);
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }
}
