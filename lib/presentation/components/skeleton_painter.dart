import 'package:flutter/material.dart';

import '../../domain/pose/landmark_type.dart';
import '../../domain/pose/pose_frame.dart';
import '../../domain/program/body_point.dart';

/// Draws the detected body as bones and points over the camera preview.
///
/// Bones touching a [highlighted] joint are drawn in [errorColor] and
/// thicker, so the error is visible without relying on colour alone.
class SkeletonPainter extends CustomPainter {
  SkeletonPainter(
    this.frame, {
    this.highlighted = const {},
    this.boneColor = Colors.lightGreenAccent,
    this.errorColor = Colors.redAccent,
  });

  final PoseFrame frame;
  final Set<BodyJoint> highlighted;
  final Color boneColor;
  final Color errorColor;

  /// Points below this likelihood are not drawn: ML Kit is guessing.
  static const double minimumLikelihood = 0.5;
  static const double boneWidth = 4;
  static const double highlightedBoneWidth = 10;
  static const double pointRadius = 5;

  static const List<(LandmarkType, LandmarkType)> bones = [
    (LandmarkType.leftShoulder, LandmarkType.rightShoulder),
    (LandmarkType.leftHip, LandmarkType.rightHip),
    (LandmarkType.leftShoulder, LandmarkType.leftHip),
    (LandmarkType.rightShoulder, LandmarkType.rightHip),
    (LandmarkType.leftShoulder, LandmarkType.leftElbow),
    (LandmarkType.leftElbow, LandmarkType.leftWrist),
    (LandmarkType.rightShoulder, LandmarkType.rightElbow),
    (LandmarkType.rightElbow, LandmarkType.rightWrist),
    (LandmarkType.leftHip, LandmarkType.leftKnee),
    (LandmarkType.leftKnee, LandmarkType.leftAnkle),
    (LandmarkType.leftAnkle, LandmarkType.leftHeel),
    (LandmarkType.leftHeel, LandmarkType.leftFootIndex),
    (LandmarkType.leftAnkle, LandmarkType.leftFootIndex),
    (LandmarkType.rightHip, LandmarkType.rightKnee),
    (LandmarkType.rightKnee, LandmarkType.rightAnkle),
    (LandmarkType.rightAnkle, LandmarkType.rightHeel),
    (LandmarkType.rightHeel, LandmarkType.rightFootIndex),
    (LandmarkType.rightAnkle, LandmarkType.rightFootIndex),
  ];

  /// Whether the bone between [a] and [b] touches a highlighted joint.
  bool isHighlighted(LandmarkType a, LandmarkType b) {
    return highlighted.contains(jointOf(a)) || highlighted.contains(jointOf(b));
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (frame.imageWidth <= 0 || frame.imageHeight <= 0) {
      return;
    }
    final scaleX = size.width / frame.imageWidth;
    final scaleY = size.height / frame.imageHeight;
    Offset? positionOf(LandmarkType type) {
      final landmark = frame.landmarks[type];
      if (landmark == null || landmark.likelihood < minimumLikelihood) {
        return null;
      }
      return Offset(landmark.x * scaleX, landmark.y * scaleY);
    }

    for (final (a, b) in bones) {
      final start = positionOf(a);
      final end = positionOf(b);
      if (start == null || end == null) {
        continue;
      }
      final isError = isHighlighted(a, b);
      canvas.drawLine(
        start,
        end,
        Paint()
          ..color = isError ? errorColor : boneColor
          ..strokeWidth = isError ? highlightedBoneWidth : boneWidth
          ..strokeCap = StrokeCap.round,
      );
    }
    for (final type in LandmarkType.values) {
      final position = positionOf(type);
      if (position == null) {
        continue;
      }
      final isError = highlighted.contains(jointOf(type));
      canvas.drawCircle(
        position,
        isError ? pointRadius * 2 : pointRadius,
        Paint()..color = isError ? errorColor : boneColor,
      );
    }
  }

  @override
  bool shouldRepaint(SkeletonPainter oldDelegate) {
    return oldDelegate.frame != frame ||
        oldDelegate.highlighted != highlighted ||
        oldDelegate.boneColor != boneColor ||
        oldDelegate.errorColor != errorColor;
  }
}

/// The program joint a landmark belongs to, or `null` for face and hand
/// points the program does not evaluate.
BodyJoint? jointOf(LandmarkType type) {
  return switch (type) {
    LandmarkType.nose => BodyJoint.nose,
    LandmarkType.leftShoulder ||
    LandmarkType.rightShoulder => BodyJoint.shoulder,
    LandmarkType.leftElbow || LandmarkType.rightElbow => BodyJoint.elbow,
    LandmarkType.leftWrist || LandmarkType.rightWrist => BodyJoint.wrist,
    LandmarkType.leftHip || LandmarkType.rightHip => BodyJoint.hip,
    LandmarkType.leftKnee || LandmarkType.rightKnee => BodyJoint.knee,
    LandmarkType.leftAnkle || LandmarkType.rightAnkle => BodyJoint.ankle,
    LandmarkType.leftHeel || LandmarkType.rightHeel => BodyJoint.heel,
    LandmarkType.leftFootIndex ||
    LandmarkType.rightFootIndex => BodyJoint.footIndex,
    _ => null,
  };
}
