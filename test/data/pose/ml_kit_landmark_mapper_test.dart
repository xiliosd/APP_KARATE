import 'package:app_karate/data/pose/ml_kit_landmark_mapper.dart';
import 'package:app_karate/domain/pose/landmark_type.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart'
    as ml_kit;

ml_kit.PoseLandmark _mlKitLandmark(ml_kit.PoseLandmarkType type) {
  final index = type.index.toDouble();
  return ml_kit.PoseLandmark(
    type: type,
    x: 10 + index,
    y: 20 + index,
    z: -index,
    likelihood: 0.5 + index / 100,
  );
}

void main() {
  test('mapper keeps all 33 landmarks with likelihood', () {
    final pose = ml_kit.Pose(
      landmarks: {
        for (final type in ml_kit.PoseLandmarkType.values)
          type: _mlKitLandmark(type),
      },
    );

    final frame = mapMlKitPose(
      pose,
      timestampMs: 1234,
      imageWidth: 480,
      imageHeight: 640,
    );

    expect(frame.landmarks, hasLength(33));
    expect(frame.timestampMs, 1234);
    expect(frame.imageWidth, 480);
    expect(frame.imageHeight, 640);
    for (final type in LandmarkType.values) {
      final landmark = frame.landmarks[type]!;
      expect(landmark.type, type);
      expect(landmark.x, 10 + type.index);
      expect(landmark.y, 20 + type.index);
      expect(landmark.z, -type.index);
      expect(landmark.likelihood, closeTo(0.5 + type.index / 100, 1e-9));
    }
    expect(
      frame.landmarks[LandmarkType.leftKnee]!.x,
      10 + ml_kit.PoseLandmarkType.leftKnee.index,
    );
  });

  test('mapper fills missing landmarks with zero likelihood', () {
    final pose = ml_kit.Pose(
      landmarks: {
        ml_kit.PoseLandmarkType.nose: _mlKitLandmark(
          ml_kit.PoseLandmarkType.nose,
        ),
      },
    );

    final frame = mapMlKitPose(
      pose,
      timestampMs: 0,
      imageWidth: 10,
      imageHeight: 10,
    );

    expect(frame.landmarks, hasLength(33));
    expect(frame.landmarks[LandmarkType.leftAnkle]!.likelihood, 0);
    expect(frame.landmarks[LandmarkType.nose]!.likelihood, 0.5);
    expect(() => frame.toJson(), returnsNormally);
  });
}
