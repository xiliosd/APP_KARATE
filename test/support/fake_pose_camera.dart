import 'dart:async';
import 'dart:typed_data';

import 'package:app_karate/data/pose/pose_camera.dart';
import 'package:app_karate/domain/pose/pose_frame.dart';
import 'package:flutter/widgets.dart';

/// In-memory [PoseCamera] for tests: frames are pushed with [emit].
class FakePoseCamera implements PoseCamera {
  final StreamController<PoseFrame> _frames =
      StreamController<PoseFrame>.broadcast(sync: true);

  bool isRunning = false;
  int startCount = 0;
  int stopCount = 0;

  /// Returned by [captureCurrentJpeg].
  Uint8List? jpeg;

  @override
  Stream<PoseFrame> get frames => _frames.stream;

  @override
  Future<void> start() async {
    isRunning = true;
    startCount++;
  }

  @override
  Future<void> stop() async {
    isRunning = false;
    stopCount++;
  }

  /// Delivers [frame] to listeners, as the real camera does after detection.
  void emit(PoseFrame frame) => _frames.add(frame);

  @override
  Future<Uint8List?> captureCurrentJpeg() async => jpeg;

  @override
  Widget buildPreview() => const SizedBox.expand();
}
