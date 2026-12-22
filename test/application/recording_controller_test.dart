import 'dart:convert';
import 'dart:io';

import 'package:app_karate/application/recording_controller.dart';
import 'package:app_karate/data/recording/recording_repository.dart';
import 'package:app_karate/domain/pose/pose_frame.dart';
import 'package:app_karate/domain/pose/pose_sequence.dart';
import 'package:app_karate/domain/program/element.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_pose_camera.dart';
import '../support/synthetic_pose.dart';

PoseFrame _frame(int timestampMs) => buildSideStance(
  frontKneeAngle: 120,
  backKneeAngle: 175,
  stanceLengthInShoulderWidths: 2,
  timestampMs: timestampMs,
);

void main() {
  late Directory temporaryDirectory;
  late FakePoseCamera camera;
  late RecordingController controller;

  setUp(() async {
    temporaryDirectory = Directory.systemTemp.createTempSync('recording_ctl_');
    // The screen owns the camera and keeps it running while recording.
    camera = FakePoseCamera();
    await camera.start();
    controller = RecordingController(
      camera,
      RecordingRepository(temporaryDirectory),
      clock: () => DateTime(2026, 12, 21, 10, 0, 0),
    );
  });

  tearDown(() {
    controller.dispose();
    temporaryDirectory.deleteSync(recursive: true);
  });

  test('a failed detection is skipped and the recording goes on', () async {
    await controller.startRecording(
      elementId: 'zenkutsu-dachi',
      label: 'correcta',
      view: CameraView.side,
    );

    camera
      ..emit(_frame(1))
      ..emitError(StateError('detector failed'))
      ..emit(_frame(2));
    await Future<void>.delayed(Duration.zero);

    expect(controller.isRecording, isTrue);
    expect(controller.frameCount, 2);
    final file = await controller.stopAndSave();
    final sequence = PoseSequence.fromJson(
      jsonDecode(file.readAsStringSync()) as Map<String, dynamic>,
    );
    expect(sequence.frames.map((frame) => frame.timestampMs), [1, 2]);
  });

  test('controller collects frames only while recording', () {
    fakeAsync((async) {
      var notifications = 0;
      controller.addListener(() => notifications++);

      camera.emit(_frame(1));
      async.flushMicrotasks();
      expect(controller.isRecording, isFalse);
      expect(controller.frameCount, 0);

      controller.startRecording(
        elementId: 'zenkutsu-dachi',
        label: 'correcta',
        view: CameraView.side,
      );
      async.flushMicrotasks();
      expect(controller.isRecording, isTrue);

      camera.emit(_frame(2));
      camera.emit(_frame(3));
      async.flushMicrotasks();
      expect(controller.frameCount, 2);

      controller.cancel();
      async.flushMicrotasks();
      camera.emit(_frame(4));
      async.flushMicrotasks();
      expect(controller.frameCount, 0);
      expect(notifications, greaterThanOrEqualTo(4));
    });
  });

  test('stopAndSave writes sequence with label', () async {
    await controller.startRecording(
      elementId: 'zenkutsu-dachi',
      label: 'error: rodilla atrás',
      view: CameraView.side,
    );
    camera.emit(_frame(10));
    camera.emit(_frame(20));

    final file = await controller.stopAndSave();

    expect(controller.isRecording, isFalse);
    expect(controller.frameCount, 0);
    final sequence = PoseSequence.fromJson(
      jsonDecode(await file.readAsString()) as Map<String, dynamic>,
    );
    expect(sequence.elementId, 'zenkutsu-dachi');
    expect(sequence.label, 'error: rodilla atrás');
    expect(sequence.expectedView, CameraView.side);
    expect(sequence.recordedAt, DateTime(2026, 12, 21, 10, 0, 0));
    expect(sequence.frames.map((frame) => frame.timestampMs), [10, 20]);
  });

  test('cancel discards frames', () async {
    await controller.startRecording(
      elementId: 'kiba-dachi',
      label: 'correcta',
      view: CameraView.front,
    );
    camera.emit(_frame(1));

    await controller.cancel();

    expect(controller.isRecording, isFalse);
    expect(controller.frameCount, 0);
    expect(temporaryDirectory.listSync(), isEmpty);
    await expectLater(controller.stopAndSave(), throwsStateError);
  });

  test('starting twice is rejected', () async {
    await controller.startRecording(
      elementId: 'kiba-dachi',
      label: 'correcta',
      view: CameraView.front,
    );

    await expectLater(
      controller.startRecording(
        elementId: 'kiba-dachi',
        label: 'correcta',
        view: CameraView.front,
      ),
      throwsStateError,
    );
  });
}
