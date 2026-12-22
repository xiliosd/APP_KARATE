import 'dart:async';
import 'dart:typed_data';

import 'package:app_karate/data/pose/pose_camera.dart';
import 'package:app_karate/domain/pose/pose_frame.dart';
import 'package:flutter/widgets.dart';

/// In-memory [PoseCamera] for tests: frames are pushed with [emit].
///
/// Like the real camera, it only delivers frames while started, so tests
/// catch consumers that keep listening after stopping it.
class FakePoseCamera implements PoseCamera {
  final StreamController<PoseFrame> _frames =
      StreamController<PoseFrame>.broadcast(sync: true);

  bool isRunning = false;
  bool isDisposed = false;
  int startCount = 0;
  int stopCount = 0;

  /// Returned by [captureCurrentJpeg].
  Uint8List? jpeg;

  /// When set, [captureCurrentJpeg] throws it.
  Object? captureError;

  int captureCount = 0;

  /// When set, [dispose] throws it without releasing anything.
  Object? disposeError;

  /// Called when [captureCurrentJpeg] is requested, before it answers.
  void Function()? onCapture;

  /// How long [captureCurrentJpeg] takes, like the real JPEG encoding.
  Duration captureDelay = Duration.zero;

  /// When set, [start] throws it, like a camera another app holds.
  Object? startError;

  /// How long [start] takes, like opening the real camera.
  Duration startDelay = Duration.zero;

  /// Key of the live preview, which (like the real camera's) only exists
  /// while the camera is running.
  static const Key livePreviewKey = ValueKey('fake-live-preview');

  @override
  Stream<PoseFrame> get frames => _frames.stream;

  @override
  Future<void> start() async {
    if (startDelay > Duration.zero) {
      await Future<void>.delayed(startDelay);
    }
    if (isDisposed) {
      throw StateError('Camera disposed');
    }
    final error = startError;
    if (error != null) {
      throw error;
    }
    isRunning = true;
    startCount++;
  }

  @override
  Future<void> stop() async {
    isRunning = false;
    stopCount++;
  }

  @override
  Future<void> dispose() async {
    final failure = disposeError;
    if (failure != null) {
      throw failure;
    }
    if (isDisposed) {
      return;
    }
    await stop();
    isDisposed = true;
    await _frames.close();
  }

  /// Delivers [frame] to listeners, as the real camera does after detection;
  /// ignored while the camera is not running.
  void emit(PoseFrame frame) {
    if (isRunning) {
      _frames.add(frame);
    }
  }

  /// Delivers a detection error, as the real camera does for a failed image.
  void emitError(Object error) {
    if (isRunning) {
      _frames.addError(error);
    }
  }

  @override
  Future<Uint8List?> captureCurrentJpeg() async {
    captureCount++;
    onCapture?.call();
    if (captureDelay > Duration.zero) {
      await Future<void>.delayed(captureDelay);
    }
    final error = captureError;
    if (error != null) {
      throw error;
    }
    return jpeg;
  }

  @override
  Widget buildPreview() => isRunning
      ? const SizedBox.expand(key: livePreviewKey)
      : const SizedBox.expand();
}
