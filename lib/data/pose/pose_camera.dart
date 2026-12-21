import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../../domain/pose/pose_frame.dart';

/// A camera that detects body points on the phone.
///
/// Uses the back camera by default: the phone rests at a distance while the
/// practitioner trains. Images stay on the device; only [frames] (body
/// points) leave this layer.
abstract class PoseCamera {
  /// Opens the camera and begins emitting [frames]. Throws if the camera
  /// cannot be opened (for example, permission denied).
  Future<void> start();

  /// Releases the camera. [start] may be called again afterwards.
  Future<void> stop();

  /// Stops the camera for good and closes [frames]; the instance cannot be
  /// started again. Safe to call more than once.
  Future<void> dispose();

  /// Detected poses; a broadcast stream that only emits while started. A
  /// frame whose detection failed arrives as an error event and the stream
  /// stays open, so listeners must handle errors.
  Stream<PoseFrame> get frames;

  /// The latest camera image as an upright JPEG, or `null` if none yet.
  Future<Uint8List?> captureCurrentJpeg();

  /// Live camera preview, upright, with the same aspect as [frames].
  Widget buildPreview();
}
