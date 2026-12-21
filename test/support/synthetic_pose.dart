import 'dart:math' as math;

import 'package:app_karate/domain/evaluation/body_geometry.dart';
import 'package:app_karate/domain/pose/landmark_type.dart';
import 'package:app_karate/domain/pose/pose_frame.dart';
import 'package:app_karate/domain/program/body_point.dart';

/// Synthetic poses with coherent anatomy, used by the evaluation tests.
///
/// Every builder works in "body coordinates" (origin on the floor between
/// the feet, y upwards, +x where the practitioner faces) and then converts
/// to image pixels (y downwards), centring the body in a 720x1280 image.
/// For `Facing.left` the pose is mirrored horizontally, so the same stance
/// done toward either side measures the same.

const int syntheticImageWidth = 720;
const int syntheticImageHeight = 1280;

/// Torso length (mid shoulder to mid hip) at bodyScale 1.0, in pixels.
const double syntheticTorsoLength = 200;

/// Proportions relative to the torso length, from adult anthropometry.
const double shoulderWidthPerTorso = 0.78;
const double thighPerTorso = 0.9;
const double shinPerTorso = 0.85;
const double _hipWidthPerShoulderWidth = 0.65;
const double _upperArmPerTorso = 0.6;
const double _forearmPerTorso = 0.55;
const double _neckToNosePerTorso = 0.5;
const double _noseAheadPerTorso = 0.2;

/// In profile both shoulders (and hips) almost overlap; this small spread
/// keeps them distinct while `detectView` still reads `side`.
const double _profileShoulderSpreadPerTorso = 0.1;
const double _profileHipSpreadPerTorso = 0.08;

const double _hiddenLikelihood = 0.1;

/// A stance seen from the side (profile).
///
/// The feet stand on the floor [stanceLengthInShoulderWidths] apart
/// (horizontal ankle distance, measured in frontal shoulder widths). The
/// legs bend to [frontKneeAngle] and [backKneeAngle]; the knee always
/// flexes forward, as a human knee does. With both ankles on the floor and
/// both knee angles fixed, the hip position is fully determined (it is the
/// intersection of two circles), so the hip height is *derived* from the
/// geometry. [hipHeightInLegLengths] is therefore deliberately not accepted:
/// it would over-determine the pose. Read the resulting height from the
/// frame if a test needs it.
///
/// [legToTorsoRatio] scales thigh and shin relative to the torso (long or
/// short legs). [frontLeg] picks which leg leads (`left` or `right`).
/// [hidden] points get likelihood 0.1.
///
/// Throws [ArgumentError] when the requested stance cannot be built (legs
/// too short to reach the requested stance length, or vice versa).
PoseFrame buildSideStance({
  required double frontKneeAngle,
  required double backKneeAngle,
  required double stanceLengthInShoulderWidths,
  double trunkTiltDegrees = 0,
  Facing facing = Facing.right,
  double bodyScale = 1.0,
  double legToTorsoRatio = 1.0,
  BodySide frontLeg = BodySide.left,
  int timestampMs = 0,
  double likelihood = 0.99,
  Set<LandmarkType> hidden = const {},
}) {
  _checkLegSide(frontLeg);
  final torso = syntheticTorsoLength * bodyScale;
  final shoulderWidth = shoulderWidthPerTorso * torso;
  final thigh = thighPerTorso * torso * legToTorsoRatio;
  final shin = shinPerTorso * torso * legToTorsoRatio;
  final stanceLength = stanceLengthInShoulderWidths * shoulderWidth;

  final frontReach = _hipToAnkle(thigh, shin, frontKneeAngle);
  final backReach = _hipToAnkle(thigh, shin, backKneeAngle);
  final frontAnkle = _Vec(stanceLength / 2, 0);
  final backAnkle = _Vec(-stanceLength / 2, 0);
  final points = <LandmarkType, _Vec>{};
  final frontIsLeft = frontLeg == BodySide.left;
  // In profile the hips sit slightly apart, the front one a little ahead.
  final frontHipOffset = _Vec(_profileHipSpreadPerTorso * torso / 2, 0);
  final backHipOffset = frontHipOffset * -1;
  // Solve for the hip centre so each leg, from its own hip, has exactly the
  // reach its knee angle allows.
  final hip = _circleIntersectionAbove(
    frontAnkle - frontHipOffset,
    frontReach,
    backAnkle - backHipOffset,
    backReach,
  );
  final frontHip = hip + frontHipOffset;
  final backHip = hip + backHipOffset;
  // Each leg hangs from its own hip; the ankles stay exactly where asked.
  final frontKnee = _kneeForward(frontHip, frontAnkle, thigh, shin);
  final backKnee = _kneeForward(backHip, backAnkle, thigh, shin);
  _putLeg(points, frontIsLeft, frontHip, frontKnee, frontAnkle, torso);
  _putLeg(points, !frontIsLeft, backHip, backKnee, backAnkle, torso);

  final tilt = trunkTiltDegrees * math.pi / 180;
  final trunkUp = _Vec(math.sin(tilt), math.cos(tilt));
  final midShoulder = hip + trunkUp * torso;
  final shoulderSpread = _profileShoulderSpreadPerTorso * torso / 2;
  final leftShoulder = midShoulder + _Vec(shoulderSpread, 0);
  final rightShoulder = midShoulder - _Vec(shoulderSpread, 0);
  points[LandmarkType.leftShoulder] = leftShoulder;
  points[LandmarkType.rightShoulder] = rightShoulder;
  _putArm(points, true, leftShoulder, trunkUp, _Vec(0.1, 0), torso);
  _putArm(points, false, rightShoulder, trunkUp, _Vec(0.1, 0), torso);
  _putProfileHead(points, midShoulder, trunkUp, torso);

  return _toFrame(
    points,
    facing: facing,
    timestampMs: timestampMs,
    likelihood: likelihood,
    hidden: hidden,
  );
}

/// A stance seen from the front, symmetric: ankles
/// [feetWidthInShoulderWidths] apart, both knees at [kneeAngle] pushed
/// outward (in the image plane), hips derived from that geometry.
/// [trunkTiltDegrees] leans the trunk sideways toward [facing]'s image side;
/// [facing] otherwise just mirrors the pose.
PoseFrame buildFrontStance({
  required double feetWidthInShoulderWidths,
  required double kneeAngle,
  double trunkTiltDegrees = 0,
  Facing facing = Facing.right,
  double bodyScale = 1.0,
  double legToTorsoRatio = 1.0,
  int timestampMs = 0,
  double likelihood = 0.99,
  Set<LandmarkType> hidden = const {},
}) {
  final torso = syntheticTorsoLength * bodyScale;
  final shoulderWidth = shoulderWidthPerTorso * torso;
  final thigh = thighPerTorso * torso * legToTorsoRatio;
  final shin = shinPerTorso * torso * legToTorsoRatio;
  final halfFeet = feetWidthInShoulderWidths * shoulderWidth / 2;
  final halfHips = _hipWidthPerShoulderWidth * shoulderWidth / 2;
  final reach = _hipToAnkle(thigh, shin, kneeAngle);
  final lateral = halfFeet - halfHips;
  if (reach < lateral.abs()) {
    throw ArgumentError(
      'Legs cannot reach feet $feetWidthInShoulderWidths shoulder widths '
      'apart with knees at $kneeAngle°',
    );
  }
  final hipHeight = math.sqrt(reach * reach - lateral * lateral);

  final points = <LandmarkType, _Vec>{};
  // Camera faces the practitioner: their left side appears at image +x.
  for (final isLeft in [true, false]) {
    final side = isLeft ? 1.0 : -1.0;
    final hip = _Vec(side * halfHips, hipHeight);
    final ankle = _Vec(side * halfFeet, 0);
    final knee = _kneeToward(hip, ankle, thigh, shin, _Vec(side, 0));
    points[isLeft ? LandmarkType.leftHip : LandmarkType.rightHip] = hip;
    points[isLeft ? LandmarkType.leftKnee : LandmarkType.rightKnee] = knee;
    points[isLeft ? LandmarkType.leftAnkle : LandmarkType.rightAnkle] = ankle;
    points[isLeft ? LandmarkType.leftHeel : LandmarkType.rightHeel] =
        ankle + _Vec(0, -0.08 * torso);
    points[isLeft ? LandmarkType.leftFootIndex : LandmarkType.rightFootIndex] =
        ankle + _Vec(side * 0.1 * torso, -0.12 * torso);
  }

  final tilt = trunkTiltDegrees * math.pi / 180;
  final trunkUp = _Vec(math.sin(tilt), math.cos(tilt));
  final midHip = _Vec(0, hipHeight);
  final midShoulder = midHip + trunkUp * torso;
  final across = _Vec(trunkUp.y, -trunkUp.x) * (shoulderWidth / 2);
  final leftShoulder = midShoulder + across;
  final rightShoulder = midShoulder - across;
  points[LandmarkType.leftShoulder] = leftShoulder;
  points[LandmarkType.rightShoulder] = rightShoulder;
  _putArm(points, true, leftShoulder, trunkUp, _Vec(0.15, 0), torso);
  _putArm(points, false, rightShoulder, trunkUp, _Vec(-0.15, 0), torso);
  _putFrontHead(points, midShoulder, trunkUp, torso);

  return _toFrame(
    points,
    facing: facing,
    timestampMs: timestampMs,
    likelihood: likelihood,
    hidden: hidden,
  );
}

/// Returns a copy of [frame] without the [removed] points and with the
/// [moved] points at new pixel positions (likelihood kept).
PoseFrame editFrame(
  PoseFrame frame, {
  Set<LandmarkType> removed = const {},
  Map<LandmarkType, ({double x, double y})> moved = const {},
}) {
  final landmarks = <LandmarkType, PoseLandmark>{};
  for (final entry in frame.landmarks.entries) {
    if (removed.contains(entry.key)) {
      continue;
    }
    final position = moved[entry.key];
    landmarks[entry.key] = position == null
        ? entry.value
        : PoseLandmark(
            type: entry.key,
            x: position.x,
            y: position.y,
            z: entry.value.z,
            likelihood: entry.value.likelihood,
          );
  }
  return PoseFrame(
    timestampMs: frame.timestampMs,
    landmarks: landmarks,
    imageWidth: frame.imageWidth,
    imageHeight: frame.imageHeight,
  );
}

void _checkLegSide(BodySide side) {
  if (side != BodySide.left && side != BodySide.right) {
    throw ArgumentError.value(side, 'frontLeg', 'must be left or right');
  }
}

/// Hip-to-ankle distance of a leg whose knee is at [kneeAngle] degrees.
double _hipToAnkle(double thigh, double shin, double kneeAngle) {
  if (kneeAngle <= 0 || kneeAngle > 180) {
    throw ArgumentError.value(kneeAngle, 'kneeAngle', 'must be in (0, 180]');
  }
  final angle = kneeAngle * math.pi / 180;
  return math.sqrt(
    thigh * thigh + shin * shin - 2 * thigh * shin * math.cos(angle),
  );
}

/// The point at [radiusA] from [a] and [radiusB] from [b], above the floor.
_Vec _circleIntersectionAbove(_Vec a, double radiusA, _Vec b, double radiusB) {
  final distance = (b - a).length;
  if (distance > radiusA + radiusB ||
      distance < (radiusA - radiusB).abs() ||
      distance == 0) {
    throw ArgumentError(
      'Legs cannot form this stance: ankles ${distance.toStringAsFixed(1)} px '
      'apart, leg reaches ${radiusA.toStringAsFixed(1)} and '
      '${radiusB.toStringAsFixed(1)} px',
    );
  }
  final along =
      (radiusA * radiusA - radiusB * radiusB + distance * distance) /
      (2 * distance);
  final height = math.sqrt(math.max(0, radiusA * radiusA - along * along));
  final unit = (b - a) * (1 / distance);
  final base = a + unit * along;
  final normal = _Vec(-unit.y, unit.x);
  final first = base + normal * height;
  final second = base - normal * height;
  return first.y >= second.y ? first : second;
}

/// Knee position that bends the leg forward (+x, where the body faces).
_Vec _kneeForward(_Vec hip, _Vec ankle, double thigh, double shin) {
  return _kneeToward(hip, ankle, thigh, shin, const _Vec(1, 0));
}

/// Knee position at [thigh] from [hip] and [shin] from [ankle], on the side
/// of the hip–ankle line given by [preferred].
_Vec _kneeToward(
  _Vec hip,
  _Vec ankle,
  double thigh,
  double shin,
  _Vec preferred,
) {
  final toAnkle = ankle - hip;
  final distance = toAnkle.length;
  final along =
      (thigh * thigh - shin * shin + distance * distance) / (2 * distance);
  final offset = math.sqrt(math.max(0, thigh * thigh - along * along));
  final unit = toAnkle * (1 / distance);
  var normal = _Vec(-unit.y, unit.x);
  if (normal.dot(preferred) < 0) {
    normal = normal * -1;
  }
  return hip + unit * along + normal * offset;
}

void _putLeg(
  Map<LandmarkType, _Vec> points,
  bool isLeft,
  _Vec hip,
  _Vec knee,
  _Vec ankle,
  double torso,
) {
  points[isLeft ? LandmarkType.leftHip : LandmarkType.rightHip] = hip;
  points[isLeft ? LandmarkType.leftKnee : LandmarkType.rightKnee] = knee;
  points[isLeft ? LandmarkType.leftAnkle : LandmarkType.rightAnkle] = ankle;
  // Heel slightly behind and below the ankle; toes ahead on the floor.
  points[isLeft ? LandmarkType.leftHeel : LandmarkType.rightHeel] =
      ankle + _Vec(-0.08 * torso, -0.08 * torso);
  points[isLeft ? LandmarkType.leftFootIndex : LandmarkType.rightFootIndex] =
      ankle + _Vec(0.4 * torso, -0.1 * torso);
}

/// Arm hanging along the trunk, slightly away from it by [lean] (in torso
/// units), with the hand points around the wrist.
void _putArm(
  Map<LandmarkType, _Vec> points,
  bool isLeft,
  _Vec shoulder,
  _Vec trunkUp,
  _Vec lean,
  double torso,
) {
  final down = trunkUp * -1;
  final elbow = shoulder + down * (_upperArmPerTorso * torso) + lean * torso;
  final wrist = elbow + down * (_forearmPerTorso * torso) + lean * torso;
  final hand = down * (0.08 * torso);
  points[isLeft ? LandmarkType.leftElbow : LandmarkType.rightElbow] = elbow;
  points[isLeft ? LandmarkType.leftWrist : LandmarkType.rightWrist] = wrist;
  points[isLeft ? LandmarkType.leftPinky : LandmarkType.rightPinky] =
      wrist + hand + _Vec(-0.02 * torso, 0);
  points[isLeft ? LandmarkType.leftIndex : LandmarkType.rightIndex] =
      wrist + hand + _Vec(0.02 * torso, 0);
  points[isLeft ? LandmarkType.leftThumb : LandmarkType.rightThumb] =
      wrist + hand * 0.6 + _Vec(0.03 * torso, 0);
}

/// Face in profile: nose ahead of the shoulders, ears behind it.
void _putProfileHead(
  Map<LandmarkType, _Vec> points,
  _Vec midShoulder,
  _Vec trunkUp,
  double torso,
) {
  final nose =
      midShoulder +
      trunkUp * (_neckToNosePerTorso * torso) +
      _Vec(_noseAheadPerTorso * torso, 0);
  final unit = torso * 0.03;
  points[LandmarkType.nose] = nose;
  points[LandmarkType.leftEyeInner] = nose + _Vec(-1, 1.5) * unit;
  points[LandmarkType.leftEye] = nose + _Vec(-1.5, 1.6) * unit;
  points[LandmarkType.leftEyeOuter] = nose + _Vec(-2, 1.6) * unit;
  points[LandmarkType.rightEyeInner] = nose + _Vec(-1.2, 1.5) * unit;
  points[LandmarkType.rightEye] = nose + _Vec(-1.7, 1.6) * unit;
  points[LandmarkType.rightEyeOuter] = nose + _Vec(-2.2, 1.6) * unit;
  points[LandmarkType.leftEar] = nose + _Vec(-5, 1) * unit;
  points[LandmarkType.rightEar] = nose + _Vec(-5.3, 1) * unit;
  points[LandmarkType.leftMouth] = nose + _Vec(-0.8, -1.5) * unit;
  points[LandmarkType.rightMouth] = nose + _Vec(-1, -1.5) * unit;
}

/// Face seen from the front: symmetric around the nose.
void _putFrontHead(
  Map<LandmarkType, _Vec> points,
  _Vec midShoulder,
  _Vec trunkUp,
  double torso,
) {
  final nose = midShoulder + trunkUp * (_neckToNosePerTorso * torso);
  final unit = torso * 0.03;
  points[LandmarkType.nose] = nose;
  for (final isLeft in [true, false]) {
    final side = isLeft ? 1.0 : -1.0;
    points[isLeft ? LandmarkType.leftEyeInner : LandmarkType.rightEyeInner] =
        nose + _Vec(side * 0.8, 1.5) * unit;
    points[isLeft ? LandmarkType.leftEye : LandmarkType.rightEye] =
        nose + _Vec(side * 1.5, 1.6) * unit;
    points[isLeft ? LandmarkType.leftEyeOuter : LandmarkType.rightEyeOuter] =
        nose + _Vec(side * 2.2, 1.6) * unit;
    points[isLeft ? LandmarkType.leftEar : LandmarkType.rightEar] =
        nose + _Vec(side * 4, 1) * unit;
    points[isLeft ? LandmarkType.leftMouth : LandmarkType.rightMouth] =
        nose + _Vec(side * 1, -1.5) * unit;
  }
}

/// Converts body coordinates to image pixels, centring the body's bounding
/// box in the image and mirroring it when the practitioner faces left.
PoseFrame _toFrame(
  Map<LandmarkType, _Vec> points, {
  required Facing facing,
  required int timestampMs,
  required double likelihood,
  required Set<LandmarkType> hidden,
}) {
  assert(points.length == LandmarkType.values.length, 'missing points');
  final xs = points.values.map((point) => point.x);
  final ys = points.values.map((point) => point.y);
  final centreX = (xs.reduce(math.min) + xs.reduce(math.max)) / 2;
  final centreY = (ys.reduce(math.min) + ys.reduce(math.max)) / 2;
  final direction = facing == Facing.right ? 1.0 : -1.0;
  return PoseFrame(
    timestampMs: timestampMs,
    imageWidth: syntheticImageWidth,
    imageHeight: syntheticImageHeight,
    landmarks: {
      for (final MapEntry(key: type, value: point) in points.entries)
        type: PoseLandmark(
          type: type,
          x: syntheticImageWidth / 2 + direction * (point.x - centreX),
          y: syntheticImageHeight / 2 - (point.y - centreY),
          z: 0,
          likelihood: hidden.contains(type) ? _hiddenLikelihood : likelihood,
        ),
    },
  );
}

class _Vec {
  const _Vec(this.x, this.y);

  final double x;
  final double y;

  _Vec operator +(_Vec other) => _Vec(x + other.x, y + other.y);
  _Vec operator -(_Vec other) => _Vec(x - other.x, y - other.y);
  _Vec operator *(double factor) => _Vec(x * factor, y * factor);

  double dot(_Vec other) => x * other.x + y * other.y;
  double get length => math.sqrt(x * x + y * y);
}
