import 'dart:ui' as ui;

import 'package:app_karate/domain/pose/landmark_type.dart';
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
    final painter = SkeletonPainter(
      frame,
      highlighted: {LandmarkType.leftKnee},
    );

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
    // The other leg is not touched by a highlighted left knee.
    expect(
      painter.isHighlighted(LandmarkType.rightHip, LandmarkType.rightKnee),
      isFalse,
    );
    expect(
      SkeletonPainter.highlightedBoneWidth,
      greaterThan(SkeletonPainter.boneWidth),
    );
  });

  test('paints without errors and repaints only on change', () {
    final recorder = ui.PictureRecorder();
    final painter = SkeletonPainter(
      frame,
      highlighted: {LandmarkType.leftAnkle},
    );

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
