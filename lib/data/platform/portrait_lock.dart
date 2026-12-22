import 'package:flutter/services.dart';

/// Keeps the camera screens upright while the phone rests meters away: a
/// rotation mid-session would rebuild the camera and turn the body points.
class PortraitLock {
  const PortraitLock._();

  static Future<void> lock() => _apply(const [DeviceOrientation.portraitUp]);

  /// Back to the orientations the rest of the app allows.
  static Future<void> release() => _apply(const []);

  /// A missing platform side (tests, other platforms) is not an error.
  static Future<void> _apply(List<DeviceOrientation> orientations) async {
    try {
      await SystemChrome.setPreferredOrientations(orientations);
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }
}
