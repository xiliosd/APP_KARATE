import 'dart:ui' as ui;

import 'package:app_karate/domain/pose/landmark_type.dart';
import 'package:app_karate/domain/program/body_point.dart';
import 'package:app_karate/presentation/components/skeleton_painter.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/synthetic_pose.dart';

void main() {
  final frame = buildSideStance(
    frontKneeAngle: 120,
    backKneeAngle: 175,
    stanceLengthInShoulderWidths: 2,
    hidden: {LandmarkType.leftWrist},
  );

  test('bones touching a highlighted joint are marked as errors', () {
    final painter = SkeletonPainter(frame, highlighted: {BodyJoint.knee});

    expect(
      painter.isHighlighted(LandmarkType.leftHip, LandmarkType.leftKnee),
      isTrue,
    );
    expect(
      painter.isHighlighted(LandmarkType.leftKnee, LandmarkType.leftAnkle),
      isTrue,
    );
    expect(
      painter.isHighlighted(LandmarkType.leftShoulder, LandmarkType.leftHip),
      isFalse,
    );
    expect(
      SkeletonPainter.highlightedBoneWidth,
      greaterThan(SkeletonPainter.boneWidth),
    );
  });

  test('jointOf maps body landmarks and ignores face and hands', () {
    expect(jointOf(LandmarkType.rightFootIndex), BodyJoint.footIndex);
    expect(jointOf(LandmarkType.nose), BodyJoint.nose);
    expect(jointOf(LandmarkType.leftEye), isNull);
    expect(jointOf(LandmarkType.rightPinky), isNull);
  });

  test('paints without errors and repaints only on change', () {
    final recorder = ui.PictureRecorder();
    final painter = SkeletonPainter(frame, highlighted: {BodyJoint.ankle});

    painter.paint(ui.Canvas(recorder), const ui.Size(360, 640));
    recorder.endRecording().dispose();

    expect(painter.shouldRepaint(SkeletonPainter(frame)), isTrue);
    expect(
      painter.shouldRepaint(
        SkeletonPainter(frame, highlighted: painter.highlighted),
      ),
      isFalse,
    );
  });
}
