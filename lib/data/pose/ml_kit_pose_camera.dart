import 'dart:async';
import 'dart:isolate';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

import '../../domain/pose/pose_frame.dart';
import 'camera_frame_utils.dart';
import 'ml_kit_landmark_mapper.dart';
import 'pose_camera.dart';

/// [PoseCamera] backed by the `camera` plugin and ML Kit pose detection.
///
/// Platform glue only: the conversions live in `camera_frame_utils.dart` and
/// `ml_kit_landmark_mapper.dart`, which are unit tested.
class MlKitPoseCamera implements PoseCamera {
  MlKitPoseCamera({this.lensDirection = CameraLensDirection.back});

  final CameraLensDirection lensDirection;

  final StreamController<PoseFrame> _frames =
      StreamController<PoseFrame>.broadcast();
  final Stopwatch _clock = Stopwatch();
  CameraController? _controller;
  PoseDetector? _detector;
  CameraImage? _latestImage;
  int _latestRotation = 0;
  bool _isProcessing = false;

  @override
  Stream<PoseFrame> get frames => _frames.stream;

  /// Start and stop run one after the other, never interleaved: a quick
  /// background/foreground switch must not dispose the camera a newer start
  /// just opened.
  Future<void> _pendingOperation = Future<void>.value();

  @override
  Future<void> start() {
    return _runAfterPending(() async {
      if (_frames.isClosed) {
        throw StateError('MlKitPoseCamera disposed');
      }
      if (_controller != null) {
        return;
      }
      try {
        await _open();
      } on Object {
        await _release();
        rethrow;
      }
    });
  }

  @override
  Future<void> stop() => _runAfterPending(_release);

  @override
  Future<void> dispose() {
    return _runAfterPending(() async {
      await _release();
      if (!_frames.isClosed) {
        await _frames.close();
      }
    });
  }

  Future<void> _runAfterPending(Future<void> Function() operation) {
    final result = _pendingOperation.then((_) => operation());
    _pendingOperation = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<void> _open() async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) {
      throw CameraException('noCamera', 'No camera available');
    }
    final description = cameras.firstWhere(
      (camera) => camera.lensDirection == lensDirection,
      orElse: () => cameras.first,
    );
    final controller = CameraController(
      description,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.nv21,
    );
    _controller = controller;
    _detector = PoseDetector(
      options: PoseDetectorOptions(
        mode: PoseDetectionMode.stream,
        model: PoseDetectionModel.accurate,
      ),
    );
    await controller.initialize();
    _clock
      ..reset()
      ..start();
    await controller.startImageStream(_processImage);
  }

  Future<void> _release() async {
    final controller = _controller;
    final detector = _detector;
    _controller = null;
    _detector = null;
    _latestImage = null;
    _clock.stop();
    if (controller != null) {
      if (controller.value.isStreamingImages) {
        await controller.stopImageStream();
      }
      await controller.dispose();
    }
    await detector?.close();
  }

  @override
  Future<Uint8List?> captureCurrentJpeg() async {
    final image = _latestImage;
    if (image == null) {
      return null;
    }
    final plane = image.planes.first;
    final bytes = Uint8List.fromList(plane.bytes);
    final bytesPerRow = plane.bytesPerRow;
    final width = image.width;
    final height = image.height;
    final rotation = _latestRotation;
    return Isolate.run(
      () => encodeNv21AsJpeg(
        bytes,
        width: width,
        height: height,
        bytesPerRow: bytesPerRow,
        rotationDegrees: rotation,
      ),
    );
  }

  @override
  Widget buildPreview() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return const SizedBox.expand();
    }
    return CameraPreview(controller);
  }

  /// Detection is slower than the camera: one image is processed at a time
  /// and images that arrive meanwhile are dropped, keeping the skeleton live.
  Future<void> _processImage(CameraImage image) async {
    final controller = _controller;
    final detector = _detector;
    if (controller == null || detector == null) {
      return;
    }
    _latestRotation = rotationCompensationDegrees(
      sensorOrientation: controller.description.sensorOrientation,
      deviceOrientationDegrees: _degreesOf(controller.value.deviceOrientation),
      isFrontCamera:
          controller.description.lensDirection == CameraLensDirection.front,
    );
    _latestImage = image;
    if (_isProcessing) {
      return;
    }
    _isProcessing = true;
    try {
      final timestampMs = _clock.elapsedMilliseconds;
      final poses = await detector.processImage(
        InputImage.fromBytes(
          bytes: image.planes.first.bytes,
          metadata: InputImageMetadata(
            size: Size(image.width.toDouble(), image.height.toDouble()),
            rotation: InputImageRotationValue.fromRawValue(_latestRotation)!,
            format: InputImageFormat.nv21,
            bytesPerRow: image.planes.first.bytesPerRow,
          ),
        ),
      );
      if (poses.isNotEmpty && identical(controller, _controller)) {
        final upright = uprightImageSize(
          image.width,
          image.height,
          _latestRotation,
        );
        _frames.add(
          mapMlKitPose(
            poses.first,
            timestampMs: timestampMs,
            imageWidth: upright.width,
            imageHeight: upright.height,
          ),
        );
      }
    } on Object catch (error) {
      // One failed image must not end the stream: the next image is tried
      // as usual and listeners decide what to do with the error event.
      if (!_frames.isClosed) {
        _frames.addError(error);
      }
    } finally {
      _isProcessing = false;
    }
  }
}

int _degreesOf(DeviceOrientation orientation) {
  return switch (orientation) {
    DeviceOrientation.portraitUp => 0,
    DeviceOrientation.landscapeLeft => 90,
    DeviceOrientation.portraitDown => 180,
    DeviceOrientation.landscapeRight => 270,
  };
}
