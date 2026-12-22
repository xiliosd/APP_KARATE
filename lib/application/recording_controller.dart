import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../data/pose/pose_camera.dart';
import '../data/recording/recording_repository.dart';
import '../domain/pose/pose_frame.dart';
import '../domain/pose/pose_sequence.dart';
import '../domain/program/element.dart';

/// Records labelled pose sequences from a running [PoseCamera].
///
/// The camera itself is started and stopped by the screen (it also feeds
/// the live preview); this controller only collects frames between
/// [startRecording] and [stopAndSave] or [cancel].
class RecordingController extends ChangeNotifier {
  RecordingController(
    this._camera,
    this._repository, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final PoseCamera _camera;
  final RecordingRepository _repository;
  final DateTime Function() _clock;

  final List<PoseFrame> _frames = [];
  StreamSubscription<PoseFrame>? _subscription;
  String? _elementId;
  String? _label;
  CameraView? _view;
  DateTime? _startedAt;

  bool get isRecording => _subscription != null;

  int get frameCount => _frames.length;

  Future<void> startRecording({
    required String elementId,
    required String label,
    required CameraView view,
  }) async {
    if (isRecording) {
      throw StateError('Already recording');
    }
    _elementId = elementId;
    _label = label;
    _view = view;
    _startedAt = _clock();
    _frames.clear();
    _subscription = _camera.frames.listen(
      _addFrame,
      // A frame the detector failed on is just a missing frame.
      onError: (Object _) {},
    );
    notifyListeners();
  }

  /// Saves what was recorded and returns the written file.
  Future<File> stopAndSave() async {
    if (!isRecording) {
      throw StateError('Not recording');
    }
    final sequence = PoseSequence(
      elementId: _elementId!,
      label: _label,
      expectedView: _view!,
      recordedAt: _startedAt!,
      frames: List.unmodifiable(_frames),
    );
    await _stopListening();
    return _repository.save(sequence);
  }

  /// Stops recording and discards the frames; nothing is written.
  Future<void> cancel() => _stopListening();

  void _addFrame(PoseFrame frame) {
    _frames.add(frame);
    notifyListeners();
  }

  Future<void> _stopListening() async {
    final subscription = _subscription;
    _subscription = null;
    _frames.clear();
    notifyListeners();
    await subscription?.cancel();
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    _subscription = null;
    super.dispose();
  }
}
