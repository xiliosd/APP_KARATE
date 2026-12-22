import 'dart:math' as math;

import 'package:app_karate/domain/evaluation/body_geometry.dart';
import 'package:app_karate/domain/pose/landmark_type.dart';
import 'package:app_karate/domain/pose/pose_frame.dart';
import 'package:app_karate/domain/program/body_point.dart';
import 'package:app_karate/domain/program/element.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/synthetic_pose.dart';

PoseFrame zenkutsu({
  Facing facing = Facing.right,
  BodySide frontLeg = BodySide.left,
}) {
  return buildSideStance(
    frontKneeAngle: 100,
    backKneeAngle: 175,
    stanceLengthInShoulderWidths: 2.5,
    facing: facing,
    frontLeg: frontLeg,
  );
}

PoseLandmark landmark(PoseFrame frame, LandmarkType type) =>
    frame.landmarks[type]!;

void main() {
  group('detectFacing', () {
    test('right when nose ahead of shoulders', () {
      expect(detectFacing(zenkutsu()), Facing.right);
    });

    test('left when mirrored', () {
      expect(detectFacing(zenkutsu(facing: Facing.left)), Facing.left);
    });

    test('uses the feet when the nose is level with the shoulders', () {
      for (final facing in Facing.values) {
        final frame = zenkutsu(facing: facing);
        final shoulders = landmark(frame, LandmarkType.leftShoulder);
        final edited = editFrame(
          frame,
          moved: {LandmarkType.nose: (x: shoulders.x, y: shoulders.y - 100)},
        );
        expect(detectFacing(edited), facing);
      }
    });

    test('uses the feet when the nose is missing', () {
      final frame = editFrame(
        zenkutsu(facing: Facing.left),
        removed: {LandmarkType.nose},
      );
      expect(detectFacing(frame), Facing.left);
    });

    test('defaults to right when nothing tells the direction', () {
      final frame = editFrame(
        zenkutsu(facing: Facing.left),
        removed: {
          LandmarkType.nose,
          LandmarkType.leftHeel,
          LandmarkType.rightHeel,
        },
      );
      expect(detectFacing(frame), Facing.right);
    });
  });

  group('detectView', () {
    test('side for profile pose', () {
      expect(detectView(zenkutsu()), CameraView.side);
    });

    test('front for frontal pose', () {
      final frame = buildFrontStance(
        feetWidthInShoulderWidths: 1,
        kneeAngle: 180,
      );
      expect(detectView(frame), CameraView.front);
    });

    test('null for three-quarter pose', () {
      final frame = zenkutsu();
      final left = landmark(frame, LandmarkType.leftShoulder);
      final right = landmark(frame, LandmarkType.rightShoulder);
      final leftHip = landmark(frame, LandmarkType.leftHip);
      final rightHip = landmark(frame, LandmarkType.rightHip);
      final midX = (left.x + right.x) / 2;
      final midY = (left.y + right.y) / 2;
      // Shoulders spread only in x keep the shoulder midpoint, so the torso
      // length is unchanged and r is exactly 0.45.
      final torso = math.sqrt(
        math.pow(midX - (leftHip.x + rightHip.x) / 2, 2) +
            math.pow(midY - (leftHip.y + rightHip.y) / 2, 2),
      );
      final halfSpread = 0.45 * torso / 2;
      final threeQuarter = editFrame(
        frame,
        moved: {
          LandmarkType.leftShoulder: (x: midX + halfSpread, y: left.y),
          LandmarkType.rightShoulder: (x: midX - halfSpread, y: right.y),
        },
      );
      expect(detectView(threeQuarter), isNull);
    });

    test('null when shoulders or hips are missing', () {
      final frame = editFrame(zenkutsu(), removed: {LandmarkType.leftHip});
      expect(detectView(frame), isNull);
    });
  });

  group('resolvePoint', () {
    test('front point is the leading ankle side for both facings', () {
      for (final facing in Facing.values) {
        for (final frontLeg in [BodySide.left, BodySide.right]) {
          final frame = zenkutsu(facing: facing, frontLeg: frontLeg);
          final front = resolvePoint(
            frame,
            const BodyPoint(BodySide.front, BodyJoint.knee),
            facing,
          )!;
          final back = resolvePoint(
            frame,
            const BodyPoint(BodySide.back, BodyJoint.knee),
            facing,
          )!;
          final frontKnee = frontLeg == BodySide.left
              ? LandmarkType.leftKnee
              : LandmarkType.rightKnee;
          final backKnee = frontLeg == BodySide.left
              ? LandmarkType.rightKnee
              : LandmarkType.leftKnee;
          expect(
            front.x,
            landmark(frame, frontKnee).x,
            reason: '$facing $frontLeg',
          );
          expect(
            back.x,
            landmark(frame, backKnee).x,
            reason: '$facing $frontLeg',
          );
        }
      }
    });

    test('mid hip is average of both hips', () {
      final frame = buildSideStance(
        frontKneeAngle: 100,
        backKneeAngle: 175,
        stanceLengthInShoulderWidths: 2.5,
        hidden: {LandmarkType.rightHip},
      );
      final left = landmark(frame, LandmarkType.leftHip);
      final right = landmark(frame, LandmarkType.rightHip);
      final mid = resolvePoint(
        frame,
        const BodyPoint(BodySide.mid, BodyJoint.hip),
        Facing.right,
      )!;
      expect(mid.x, closeTo((left.x + right.x) / 2, 1e-9));
      expect(mid.y, closeTo((left.y + right.y) / 2, 1e-9));
      expect(mid.likelihood, 0.1);
    });

    test('left and right are direct; nose ignores the side', () {
      final frame = zenkutsu();
      final right = resolvePoint(
        frame,
        const BodyPoint(BodySide.right, BodyJoint.footIndex),
        Facing.right,
      )!;
      expect(right.x, landmark(frame, LandmarkType.rightFootIndex).x);
      final nose = resolvePoint(
        frame,
        const BodyPoint(BodySide.mid, BodyJoint.nose),
        Facing.right,
      )!;
      expect(nose.y, landmark(frame, LandmarkType.nose).y);
    });

    test('each uses the given side and needs left or right', () {
      final frame = zenkutsu();
      final point = resolvePoint(
        frame,
        const BodyPoint(BodySide.each, BodyJoint.heel),
        Facing.right,
        eachSide: BodySide.left,
      )!;
      expect(point.x, landmark(frame, LandmarkType.leftHeel).x);
      const each = BodyPoint(BodySide.each, BodyJoint.heel);
      expect(
        () => resolvePoint(frame, each, Facing.right),
        throwsArgumentError,
      );
      expect(
        () => resolvePoint(frame, each, Facing.right, eachSide: BodySide.front),
        throwsArgumentError,
      );
    });

    test('null when the point or an ankle for front/back is missing', () {
      final frame = editFrame(zenkutsu(), removed: {LandmarkType.leftAnkle});
      expect(
        resolvePoint(
          frame,
          const BodyPoint(BodySide.left, BodyJoint.ankle),
          Facing.right,
        ),
        isNull,
      );
      expect(
        resolvePoint(
          frame,
          const BodyPoint(BodySide.front, BodyJoint.knee),
          Facing.right,
        ),
        isNull,
      );
      expect(
        resolvePoint(
          frame,
          const BodyPoint(BodySide.mid, BodyJoint.ankle),
          Facing.right,
        ),
        isNull,
      );
    });
  });

  group('landmarksOf', () {
    for (final facing in Facing.values) {
      test('front knee is only the leading leg when facing $facing', () {
        final frame = zenkutsu(facing: facing);
        final front = landmarksOf(
          frame,
          const BodyPoint(BodySide.front, BodyJoint.knee),
          facing,
        );
        final back = landmarksOf(
          frame,
          const BodyPoint(BodySide.back, BodyJoint.knee),
          facing,
        );

        expect(front, hasLength(1));
        expect(back, hasLength(1));
        expect(front, isNot(back));
        expect(
          frame.landmarks[front.single]!.x * (facing == Facing.right ? 1 : -1),
          greaterThan(
            frame.landmarks[back.single]!.x * (facing == Facing.right ? 1 : -1),
          ),
        );
      });
    }

    test('mid and each give both sides, nose has none', () {
      final frame = zenkutsu();
      expect(
        landmarksOf(
          frame,
          const BodyPoint(BodySide.mid, BodyJoint.hip),
          Facing.right,
        ),
        {LandmarkType.leftHip, LandmarkType.rightHip},
      );
      expect(
        landmarksOf(
          frame,
          const BodyPoint(BodySide.each, BodyJoint.knee),
          Facing.right,
        ),
        {LandmarkType.leftKnee, LandmarkType.rightKnee},
      );
      expect(
        landmarksOf(
          frame,
          const BodyPoint(BodySide.mid, BodyJoint.nose),
          Facing.right,
        ),
        {LandmarkType.nose},
      );
    });
  });

  test('only a front view fixes the facing', () {
    expect(facingFixedByView(CameraView.front), Facing.right);
    expect(facingFixedByView(CameraView.side), isNull);
  });
}
