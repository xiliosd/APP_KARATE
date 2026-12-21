import 'package:app_karate/domain/evaluation/body_geometry.dart';
import 'package:app_karate/domain/evaluation/metric_calculator.dart';
import 'package:app_karate/domain/pose/landmark_type.dart';
import 'package:app_karate/domain/pose/pose_frame.dart';
import 'package:app_karate/domain/program/body_point.dart';
import 'package:app_karate/domain/program/element.dart';
import 'package:app_karate/domain/program/metric.dart';
import 'package:flutter_test/flutter_test.dart';

import 'synthetic_pose.dart';

const kneeOf = {
  BodySide.left: JointAngleMetric(
    BodyPoint(BodySide.left, BodyJoint.hip),
    BodyPoint(BodySide.left, BodyJoint.knee),
    BodyPoint(BodySide.left, BodyJoint.ankle),
  ),
  BodySide.right: JointAngleMetric(
    BodyPoint(BodySide.right, BodyJoint.hip),
    BodyPoint(BodySide.right, BodyJoint.knee),
    BodyPoint(BodySide.right, BodyJoint.ankle),
  ),
};

void expectInFrame(PoseFrame frame) {
  expect(frame.landmarks.length, LandmarkType.values.length);
  for (final landmark in frame.landmarks.values) {
    expect(
      landmark.x,
      inInclusiveRange(0, frame.imageWidth),
      reason: '${landmark.type}',
    );
    expect(
      landmark.y,
      inInclusiveRange(0, frame.imageHeight),
      reason: '${landmark.type}',
    );
  }
}

void main() {
  // Zenkutsu, kokutsu and a narrow stance, with short, normal and long legs.
  const sideStances = [
    (100.0, 175.0, 2.5),
    (165.0, 110.0, 2.0),
    (175.0, 175.0, 0.8),
  ];

  test(
    'side stances are complete, in frame, profile and match the request',
    () {
      for (final (front, back, length) in sideStances) {
        for (final legs in [0.8, 1.0, 1.2]) {
          for (final facing in Facing.values) {
            final frame = buildSideStance(
              frontKneeAngle: front,
              backKneeAngle: back,
              stanceLengthInShoulderWidths: length,
              trunkTiltDegrees: 5,
              legToTorsoRatio: legs,
              facing: facing,
            );
            final reason = '$front/$back/$length legs $legs $facing';
            expectInFrame(frame);
            expect(detectView(frame), CameraView.side, reason: reason);
            expect(detectFacing(frame), facing, reason: reason);
            expect(
              measureMetric(kneeOf[BodySide.left]!, frame, facing),
              closeTo(front, 0.01),
            );
            expect(
              measureMetric(kneeOf[BodySide.right]!, frame, facing),
              closeTo(back, 0.01),
            );
            final ankles = frame.landmarks[LandmarkType.leftAnkle]!.y;
            expect(
              frame.landmarks[LandmarkType.rightAnkle]!.y,
              closeTo(ankles, 1e-9),
            );
          }
        }
      }
    },
  );

  test('front stance is complete, in frame and frontal', () {
    for (final (width, knee) in [(1.0, 180.0), (2.0, 120.0)]) {
      final frame = buildFrontStance(
        feetWidthInShoulderWidths: width,
        kneeAngle: knee,
      );
      expectInFrame(frame);
      expect(detectView(frame), CameraView.front);
      expect(
        measureMetric(kneeOf[BodySide.right]!, frame, Facing.right),
        closeTo(knee, 0.01),
      );
    }
  });

  test('hidden points get low likelihood and the rest keep theirs', () {
    final frame = buildFrontStance(
      feetWidthInShoulderWidths: 1,
      kneeAngle: 180,
      likelihood: 0.9,
      hidden: {LandmarkType.leftAnkle},
      timestampMs: 40,
    );
    expect(frame.landmarks[LandmarkType.leftAnkle]!.likelihood, 0.1);
    expect(frame.landmarks[LandmarkType.rightAnkle]!.likelihood, 0.9);
    expect(frame.timestampMs, 40);
  });

  test('impossible stances throw', () {
    expect(
      () => buildSideStance(
        frontKneeAngle: 90,
        backKneeAngle: 90,
        stanceLengthInShoulderWidths: 6,
      ),
      throwsArgumentError,
    );
    expect(
      () => buildSideStance(
        frontKneeAngle: 180,
        backKneeAngle: 180,
        stanceLengthInShoulderWidths: 1,
        frontLeg: BodySide.mid,
      ),
      throwsArgumentError,
    );
    expect(
      () => buildFrontStance(feetWidthInShoulderWidths: 8, kneeAngle: 90),
      throwsArgumentError,
    );
    expect(
      () => buildFrontStance(feetWidthInShoulderWidths: 1, kneeAngle: 0),
      throwsArgumentError,
    );
  });
}
