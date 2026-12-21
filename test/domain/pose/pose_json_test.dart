import 'package:app_karate/domain/pose/landmark_type.dart';
import 'package:app_karate/domain/pose/pose_frame.dart';
import 'package:app_karate/domain/pose/pose_sequence.dart';
import 'package:app_karate/domain/program/element.dart';
import 'package:flutter_test/flutter_test.dart';

PoseFrame buildFrame(int timestampMs) {
  return PoseFrame(
    timestampMs: timestampMs,
    imageWidth: 720,
    imageHeight: 1280,
    landmarks: {
      for (final type in LandmarkType.values)
        type: PoseLandmark(
          type: type,
          x: type.index * 1.5,
          y: type.index * 2.5 + 0.25,
          z: -type.index * 0.5,
          likelihood: 0.5 + type.index / 100,
        ),
    },
  );
}

void main() {
  test('landmark type has 33 points in ML Kit order', () {
    expect(LandmarkType.values.length, 33);
    expect(LandmarkType.values.first, LandmarkType.nose);
    expect(LandmarkType.values[11], LandmarkType.leftShoulder);
    expect(LandmarkType.values.last, LandmarkType.rightFootIndex);
  });

  test('frame round-trips through json', () {
    final original = buildFrame(1234);

    final json = original.toJson();
    final restored = PoseFrame.fromJson(json);

    expect(json['t'], 1234);
    expect((json['lm'] as List).length, 33);
    expect(restored.timestampMs, 1234);
    expect(restored.imageWidth, 720);
    expect(restored.imageHeight, 1280);
    expect(restored.landmarks.length, 33);
    for (final type in LandmarkType.values) {
      final expected = original.landmarks[type]!;
      final actual = restored.landmarks[type]!;
      expect(actual.type, type);
      expect(actual.x, expected.x);
      expect(actual.y, expected.y);
      expect(actual.z, expected.z);
      expect(actual.likelihood, expected.likelihood);
    }
  });

  test('frame fromJson rejects a wrong landmark count', () {
    final json = buildFrame(0).toJson();
    (json['lm'] as List).removeLast();

    expect(() => PoseFrame.fromJson(json), throwsFormatException);
  });

  test('frame toJson rejects missing landmarks', () {
    final incomplete = PoseFrame(
      timestampMs: 0,
      imageWidth: 10,
      imageHeight: 10,
      landmarks: const {},
    );

    expect(incomplete.toJson, throwsStateError);
  });

  test('sequence round-trips with label and view', () {
    final recordedAt = DateTime.utc(2026, 12, 21, 10, 30);
    final original = PoseSequence(
      elementId: 'zenkutsu-dachi',
      label: 'good attempt',
      expectedView: CameraView.side,
      recordedAt: recordedAt,
      frames: [buildFrame(0), buildFrame(33)],
    );

    final json = original.toJson();
    final restored = PoseSequence.fromJson(json);

    expect(json['formatVersion'], 1);
    expect(restored.elementId, 'zenkutsu-dachi');
    expect(restored.label, 'good attempt');
    expect(restored.expectedView, CameraView.side);
    expect(restored.recordedAt, recordedAt);
    expect(restored.frames.length, 2);
    expect(restored.frames[1].timestampMs, 33);
  });

  test('sequence round-trips without label', () {
    final original = PoseSequence(
      elementId: 'kiba-dachi',
      expectedView: CameraView.front,
      recordedAt: DateTime.utc(2026, 1, 1),
      frames: const [],
    );

    final restored = PoseSequence.fromJson(original.toJson());

    expect(restored.label, isNull);
    expect(restored.expectedView, CameraView.front);
  });

  test('sequence fromJson rejects an unknown format version', () {
    final json = PoseSequence(
      elementId: 'x',
      expectedView: CameraView.side,
      recordedAt: DateTime.utc(2026, 1, 1),
      frames: const [],
    ).toJson();
    json['formatVersion'] = 2;

    expect(() => PoseSequence.fromJson(json), throwsFormatException);
  });
}
