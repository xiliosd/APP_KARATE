import 'package:app_karate/domain/evaluation/body_geometry.dart';
import 'package:app_karate/domain/evaluation/metric_calculator.dart';
import 'package:app_karate/domain/pose/landmark_type.dart';
import 'package:app_karate/domain/program/body_point.dart';
import 'package:app_karate/domain/program/metric.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/synthetic_pose.dart';

const frontHip = BodyPoint(BodySide.front, BodyJoint.hip);
const frontKnee = BodyPoint(BodySide.front, BodyJoint.knee);
const frontAnkle = BodyPoint(BodySide.front, BodyJoint.ankle);
const backHip = BodyPoint(BodySide.back, BodyJoint.hip);
const backKnee = BodyPoint(BodySide.back, BodyJoint.knee);
const backAnkle = BodyPoint(BodySide.back, BodyJoint.ankle);
const midHip = BodyPoint(BodySide.mid, BodyJoint.hip);
const midShoulder = BodyPoint(BodySide.mid, BodyJoint.shoulder);

const frontKneeAngle = JointAngleMetric(frontHip, frontKnee, frontAnkle);
const backKneeAngle = JointAngleMetric(backHip, backKnee, backAnkle);
const trunkTilt = SegmentTiltMetric(midHip, midShoulder);

void main() {
  group('joint angle', () {
    test('of straight leg is 180', () {
      final frame = buildSideStance(
        frontKneeAngle: 180,
        backKneeAngle: 180,
        stanceLengthInShoulderWidths: 1.5,
      );
      expect(
        measureMetric(frontKneeAngle, frame, Facing.right),
        closeTo(180, 0.5),
      );
      expect(
        measureMetric(backKneeAngle, frame, Facing.right),
        closeTo(180, 0.5),
      );
    });

    test('of right angle knee is 90', () {
      final frame = buildSideStance(
        frontKneeAngle: 90,
        backKneeAngle: 170,
        stanceLengthInShoulderWidths: 2,
      );
      expect(
        measureMetric(frontKneeAngle, frame, Facing.right),
        closeTo(90, 0.5),
      );
      expect(
        measureMetric(backKneeAngle, frame, Facing.right),
        closeTo(170, 0.5),
      );
    });

    test('of a front stance knee matches the request', () {
      final frame = buildFrontStance(
        feetWidthInShoulderWidths: 2,
        kneeAngle: 120,
      );
      const leftKnee = JointAngleMetric(
        BodyPoint(BodySide.left, BodyJoint.hip),
        BodyPoint(BodySide.left, BodyJoint.knee),
        BodyPoint(BodySide.left, BodyJoint.ankle),
      );
      expect(measureMetric(leftKnee, frame, Facing.right), closeTo(120, 0.5));
    });

    test('null when two points coincide', () {
      final frame = buildSideStance(
        frontKneeAngle: 90,
        backKneeAngle: 170,
        stanceLengthInShoulderWidths: 2,
      );
      const degenerate = JointAngleMetric(frontKnee, frontKnee, frontAnkle);
      expect(measureMetric(degenerate, frame, Facing.right), isNull);
    });
  });

  group('segment tilt', () {
    test('positive when leaning toward facing', () {
      final frame = buildSideStance(
        frontKneeAngle: 100,
        backKneeAngle: 175,
        stanceLengthInShoulderWidths: 2.5,
        trunkTiltDegrees: 10,
      );
      expect(measureMetric(trunkTilt, frame, Facing.right), closeTo(10, 0.5));
    });

    test('sign flips when mirrored', () {
      double measureFacing(Facing facing, double tilt) {
        final frame = buildSideStance(
          frontKneeAngle: 100,
          backKneeAngle: 175,
          stanceLengthInShoulderWidths: 2.5,
          trunkTiltDegrees: tilt,
          facing: facing,
        );
        return measureMetric(trunkTilt, frame, facing)!;
      }

      for (final tilt in [-12.0, 15.0]) {
        final original = measureFacing(Facing.right, tilt);
        final mirrored = measureFacing(Facing.left, tilt);
        expect(mirrored, closeTo(original, 1e-9));
        expect(original, closeTo(tilt, 0.5));
      }
    });

    test('measures deviation from vertical for downward segments', () {
      final frame = buildSideStance(
        frontKneeAngle: 180,
        backKneeAngle: 180,
        stanceLengthInShoulderWidths: 1.5,
      );
      // The straight front leg goes forward-down from the hip.
      final tilt = measureMetric(
        const SegmentTiltMetric(frontHip, frontAnkle),
        frame,
        Facing.right,
      )!;
      expect(tilt, greaterThan(0));
      expect(tilt, lessThan(90));
    });

    test('null for a zero-length segment', () {
      final frame = buildFrontStance(
        feetWidthInShoulderWidths: 1,
        kneeAngle: 180,
      );
      expect(
        measureMetric(
          const SegmentTiltMetric(midHip, midHip),
          frame,
          Facing.right,
        ),
        isNull,
      );
    });
  });

  group('normalized offset', () {
    const kneeOverAnkle = NormalizedOffsetMetric(
      frontKnee,
      frontAnkle,
      OffsetAxis.horizontal,
      midHip,
      midShoulder,
    );
    const hipHeight = NormalizedOffsetMetric(
      midHip,
      frontAnkle,
      OffsetAxis.vertical,
      midHip,
      midShoulder,
    );

    test('is scale invariant', () {
      double measureAt(double scale, NormalizedOffsetMetric metric) {
        final frame = buildSideStance(
          frontKneeAngle: 100,
          backKneeAngle: 175,
          stanceLengthInShoulderWidths: 2.5,
          bodyScale: scale,
        );
        return measureMetric(metric, frame, Facing.right)!;
      }

      for (final metric in [kneeOverAnkle, hipHeight]) {
        expect(measureAt(0.5, metric), closeTo(measureAt(2.0, metric), 0.01));
      }
    });

    test('horizontal is positive toward facing for both facings', () {
      for (final facing in Facing.values) {
        final frame = buildSideStance(
          frontKneeAngle: 90,
          backKneeAngle: 175,
          stanceLengthInShoulderWidths: 2.5,
          facing: facing,
        );
        expect(measureMetric(kneeOverAnkle, frame, facing), greaterThan(0));
      }
    });

    test('vertical is positive upwards', () {
      final frame = buildSideStance(
        frontKneeAngle: 100,
        backKneeAngle: 175,
        stanceLengthInShoulderWidths: 2.5,
      );
      expect(measureMetric(hipHeight, frame, Facing.right), greaterThan(0));
    });

    test('stance length matches the request in shoulder widths', () {
      final frame = buildSideStance(
        frontKneeAngle: 100,
        backKneeAngle: 175,
        stanceLengthInShoulderWidths: 2.5,
        legToTorsoRatio: 1.2,
      );
      const stance = NormalizedOffsetMetric(
        frontAnkle,
        backAnkle,
        OffsetAxis.horizontal,
        midHip,
        midShoulder,
      );
      final inTorsos = measureMetric(stance, frame, Facing.right)!;
      expect(inTorsos / shoulderWidthPerTorso, closeTo(2.5, 0.01));
    });

    test('null when the reference distance is zero', () {
      final frame = buildFrontStance(
        feetWidthInShoulderWidths: 1,
        kneeAngle: 180,
      );
      const metric = NormalizedOffsetMetric(
        frontKnee,
        frontAnkle,
        OffsetAxis.vertical,
        midHip,
        midHip,
      );
      expect(measureMetric(metric, frame, Facing.right), isNull);
    });
  });

  group('measure', () {
    test('returns null when a required point is missing', () {
      final frame = editFrame(
        buildSideStance(
          frontKneeAngle: 90,
          backKneeAngle: 170,
          stanceLengthInShoulderWidths: 2,
        ),
        removed: {LandmarkType.leftKnee},
      );
      expect(measureMetric(frontKneeAngle, frame, Facing.right), isNull);
      expect(measureMetric(backKneeAngle, frame, Facing.right), isNotNull);
    });

    test('each-side metrics use the requested side', () {
      final frame = buildSideStance(
        frontKneeAngle: 90,
        backKneeAngle: 170,
        stanceLengthInShoulderWidths: 2,
      );
      const eachKnee = JointAngleMetric(
        BodyPoint(BodySide.each, BodyJoint.hip),
        BodyPoint(BodySide.each, BodyJoint.knee),
        BodyPoint(BodySide.each, BodyJoint.ankle),
      );
      // The left leg leads by default.
      final left = measureMetric(
        eachKnee,
        frame,
        Facing.right,
        eachSide: BodySide.left,
      );
      final right = measureMetric(
        eachKnee,
        frame,
        Facing.right,
        eachSide: BodySide.right,
      );
      expect(left, closeTo(90, 0.5));
      expect(right, closeTo(170, 0.5));
    });
  });

  group('usesEachSide', () {
    test('true only when a point uses each', () {
      expect(usesEachSide(frontKneeAngle), isFalse);
      expect(
        usesEachSide(
          const SegmentTiltMetric(
            midHip,
            BodyPoint(BodySide.each, BodyJoint.knee),
          ),
        ),
        isTrue,
      );
    });
  });
}
