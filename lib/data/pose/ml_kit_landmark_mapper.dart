import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart'
    as ml_kit;

import '../../domain/pose/landmark_type.dart';
import '../../domain/pose/pose_frame.dart';

/// Converts an ML Kit [pose] into a [PoseFrame].
///
/// Both enums share ML Kit's order, so types are matched by name. A point
/// ML Kit did not report is kept with likelihood 0, so the frame always has
/// all 33 points and the evaluator treats it as not visible.
PoseFrame mapMlKitPose(
  ml_kit.Pose pose, {
  required int timestampMs,
  required int imageWidth,
  required int imageHeight,
}) {
  final landmarks = <LandmarkType, PoseLandmark>{};
  for (final type in LandmarkType.values) {
    final source =
        pose.landmarks[ml_kit.PoseLandmarkType.values.byName(type.name)];
    landmarks[type] = PoseLandmark(
      type: type,
      x: source?.x ?? 0,
      y: source?.y ?? 0,
      z: source?.z ?? 0,
      likelihood: source?.likelihood ?? 0,
    );
  }
  return PoseFrame(
    timestampMs: timestampMs,
    landmarks: landmarks,
    imageWidth: imageWidth,
    imageHeight: imageHeight,
  );
}
