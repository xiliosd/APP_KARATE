import 'dart:math' as math;

import '../pose/landmark_type.dart';
import '../pose/pose_frame.dart';
import '../program/body_point.dart';
import '../program/element.dart';

/// Where the practitioner faces in the image.
enum Facing { left, right }

/// Below this fraction of the image width the nose is too close to the
/// shoulders to tell the direction (e.g. small or frontal bodies).
const double _noseOffsetMinimumFraction = 0.05;

/// Shoulder spread over torso length: below it the camera sees a profile,
/// above [_frontViewMinimumRatio] a frontal body; in between, a
/// three-quarter view that neither kind of criterion can trust.
const double _sideViewMaximumRatio = 0.35;
const double _frontViewMinimumRatio = 0.6;

const double _epsilon = 1e-6;

/// A body point resolved to image pixels (y grows downwards).
class ResolvedPoint {
  const ResolvedPoint(this.x, this.y, this.likelihood);

  final double x;
  final double y;
  final double likelihood;
}

/// Facing from the nose ahead of the shoulders; when that is too small or
/// missing, from the toes ahead of the heels. Defaults to [Facing.right]
/// when nothing tells the direction.
Facing detectFacing(PoseFrame frame) {
  final nose = frame.landmarks[LandmarkType.nose];
  final shoulders = _midpoint(
    frame,
    LandmarkType.leftShoulder,
    LandmarkType.rightShoulder,
  );
  if (nose != null && shoulders != null) {
    final difference = nose.x - shoulders.x;
    if (difference.abs() >= _noseOffsetMinimumFraction * frame.imageWidth) {
      return difference > 0 ? Facing.right : Facing.left;
    }
  }
  final toes = _midpoint(
    frame,
    LandmarkType.leftFootIndex,
    LandmarkType.rightFootIndex,
  );
  final heels = _midpoint(frame, LandmarkType.leftHeel, LandmarkType.rightHeel);
  if (toes != null && heels != null && toes.x < heels.x) {
    return Facing.left;
  }
  return Facing.right;
}

/// The facing a camera view imposes, or null when it must be detected.
///
/// In a front view the nose sits between the shoulders and the toes point
/// at the camera, so detecting would be a coin toss that flips the sign of
/// every horizontal measure. The practitioner faces the camera there (their
/// left at image +x), which [Facing.right] describes; a back to the camera
/// is not supported. The one place this rule lives.
Facing? facingFixedByView(CameraView? view) {
  return view == CameraView.front ? Facing.right : null;
}

/// The camera view from the shoulder spread relative to the torso length;
/// null for a three-quarter view or when shoulders or hips are missing.
CameraView? detectView(PoseFrame frame) {
  final left = frame.landmarks[LandmarkType.leftShoulder];
  final right = frame.landmarks[LandmarkType.rightShoulder];
  final shoulders = _midpoint(
    frame,
    LandmarkType.leftShoulder,
    LandmarkType.rightShoulder,
  );
  final hips = _midpoint(frame, LandmarkType.leftHip, LandmarkType.rightHip);
  if (left == null || right == null || shoulders == null || hips == null) {
    return null;
  }
  final torso = distanceBetween(shoulders, hips);
  if (torso < _epsilon) {
    return null;
  }
  final ratio = (left.x - right.x).abs() / torso;
  if (ratio < _sideViewMaximumRatio) {
    return CameraView.side;
  }
  if (ratio > _frontViewMinimumRatio) {
    return CameraView.front;
  }
  return null;
}

/// Resolves [point] in [frame]; null when a landmark it needs is missing.
///
/// `front` is the side whose ankle is further toward [facing] (`back` the
/// other; on a tie the left leg counts as front). `mid` averages both sides
/// with the lower likelihood. `each` needs [eachSide] `left` or `right`,
/// otherwise throws [ArgumentError]. The nose has no side.
ResolvedPoint? resolvePoint(
  PoseFrame frame,
  BodyPoint point,
  Facing facing, {
  BodySide? eachSide,
}) {
  if (point.joint == BodyJoint.nose) {
    return _resolved(frame.landmarks[LandmarkType.nose]);
  }
  final side = _sideOf(frame, point, facing, eachSide);
  if (side == null) {
    return null;
  }
  if (side == BodySide.mid) {
    final left = frame.landmarks[_landmarkOf(point.joint, isLeft: true)];
    final right = frame.landmarks[_landmarkOf(point.joint, isLeft: false)];
    if (left == null || right == null) {
      return null;
    }
    return ResolvedPoint(
      (left.x + right.x) / 2,
      (left.y + right.y) / 2,
      math.min(left.likelihood, right.likelihood),
    );
  }
  final isLeft = side == BodySide.left;
  return _resolved(frame.landmarks[_landmarkOf(point.joint, isLeft: isLeft)]);
}

/// The landmarks [resolvePoint] reads for [point] in [frame], by the same
/// side rules; empty when the leading side cannot be told. For drawing the
/// body parts a criterion blames. `mid` gives both sides, and so does `each`
/// without [eachSide], since the result does not say which side failed.
Set<LandmarkType> landmarksOf(
  PoseFrame frame,
  BodyPoint point,
  Facing facing, {
  BodySide? eachSide,
}) {
  if (point.joint == BodyJoint.nose) {
    return {LandmarkType.nose};
  }
  final BodySide? side;
  if (point.side == BodySide.each && eachSide == null) {
    side = BodySide.mid;
  } else {
    side = _sideOf(frame, point, facing, eachSide);
  }
  return switch (side) {
    null => const {},
    BodySide.mid => {
      _landmarkOf(point.joint, isLeft: true),
      _landmarkOf(point.joint, isLeft: false),
    },
    _ => {_landmarkOf(point.joint, isLeft: side == BodySide.left)},
  };
}

BodySide? _sideOf(
  PoseFrame frame,
  BodyPoint point,
  Facing facing,
  BodySide? eachSide,
) {
  return switch (point.side) {
    BodySide.each => _checkEachSide(eachSide),
    BodySide.front => _leadingSide(frame, facing),
    BodySide.back => _opposite(_leadingSide(frame, facing)),
    _ => point.side,
  };
}

double distanceBetween(ResolvedPoint a, ResolvedPoint b) {
  final dx = a.x - b.x;
  final dy = a.y - b.y;
  return math.sqrt(dx * dx + dy * dy);
}

BodySide _checkEachSide(BodySide? eachSide) {
  if (eachSide != BodySide.left && eachSide != BodySide.right) {
    throw ArgumentError.value(
      eachSide,
      'eachSide',
      'an `each` point needs left or right',
    );
  }
  return eachSide!;
}

BodySide? _leadingSide(PoseFrame frame, Facing facing) {
  final left = frame.landmarks[LandmarkType.leftAnkle];
  final right = frame.landmarks[LandmarkType.rightAnkle];
  if (left == null || right == null) {
    return null;
  }
  final direction = facing == Facing.right ? 1 : -1;
  return (right.x - left.x) * direction > 0 ? BodySide.right : BodySide.left;
}

BodySide? _opposite(BodySide? side) {
  return switch (side) {
    BodySide.left => BodySide.right,
    BodySide.right => BodySide.left,
    _ => null,
  };
}

ResolvedPoint? _resolved(PoseLandmark? landmark) {
  if (landmark == null) {
    return null;
  }
  return ResolvedPoint(landmark.x, landmark.y, landmark.likelihood);
}

ResolvedPoint? _midpoint(PoseFrame frame, LandmarkType a, LandmarkType b) {
  final first = frame.landmarks[a];
  final second = frame.landmarks[b];
  if (first == null || second == null) {
    return null;
  }
  return ResolvedPoint(
    (first.x + second.x) / 2,
    (first.y + second.y) / 2,
    math.min(first.likelihood, second.likelihood),
  );
}

LandmarkType _landmarkOf(BodyJoint joint, {required bool isLeft}) {
  return switch (joint) {
    BodyJoint.nose => LandmarkType.nose,
    BodyJoint.shoulder =>
      isLeft ? LandmarkType.leftShoulder : LandmarkType.rightShoulder,
    BodyJoint.elbow =>
      isLeft ? LandmarkType.leftElbow : LandmarkType.rightElbow,
    BodyJoint.wrist =>
      isLeft ? LandmarkType.leftWrist : LandmarkType.rightWrist,
    BodyJoint.hip => isLeft ? LandmarkType.leftHip : LandmarkType.rightHip,
    BodyJoint.knee => isLeft ? LandmarkType.leftKnee : LandmarkType.rightKnee,
    BodyJoint.ankle =>
      isLeft ? LandmarkType.leftAnkle : LandmarkType.rightAnkle,
    BodyJoint.heel => isLeft ? LandmarkType.leftHeel : LandmarkType.rightHeel,
    BodyJoint.footIndex =>
      isLeft ? LandmarkType.leftFootIndex : LandmarkType.rightFootIndex,
  };
}
