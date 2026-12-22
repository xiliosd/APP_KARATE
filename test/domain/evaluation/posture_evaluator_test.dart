import 'package:app_karate/domain/evaluation/body_geometry.dart';
import 'package:app_karate/domain/evaluation/evaluation_result.dart';
import 'package:app_karate/domain/evaluation/posture_evaluator.dart';
import 'package:app_karate/domain/evaluation/strictness.dart';
import 'package:app_karate/domain/pose/landmark_type.dart';
import 'package:app_karate/domain/pose/pose_frame.dart';
import 'package:app_karate/domain/program/body_point.dart';
import 'package:app_karate/domain/program/criterion.dart';
import 'package:app_karate/domain/program/element.dart';
import 'package:app_karate/domain/program/localized_text.dart';
import 'package:app_karate/domain/program/metric.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/synthetic_pose.dart';

const _frameIntervalMs = 33;

/// Frames 0..15 (0–495 ms) fall in the settle period, so 30 frames leave 14.
const _frameCount = 30;
const _firstSettledIndex = 16;

const _correctFrontKnee = 90.0;
const _correctBackKnee = 180.0;
const _correctStanceLength = 2.0;

/// Horizontal ankle distance over torso length for the correct stance:
/// 2 shoulder widths × 0.78 torso per shoulder width.
const _correctLengthRatio = 2 * shoulderWidthPerTorso;

const _frontKnee = JointAngleMetric(
  BodyPoint(BodySide.front, BodyJoint.hip),
  BodyPoint(BodySide.front, BodyJoint.knee),
  BodyPoint(BodySide.front, BodyJoint.ankle),
);
const _backKnee = JointAngleMetric(
  BodyPoint(BodySide.back, BodyJoint.hip),
  BodyPoint(BodySide.back, BodyJoint.knee),
  BodyPoint(BodySide.back, BodyJoint.ankle),
);
const _stanceLength = NormalizedOffsetMetric(
  BodyPoint(BodySide.front, BodyJoint.ankle),
  BodyPoint(BodySide.back, BodyJoint.ankle),
  OffsetAxis.horizontal,
  BodyPoint(BodySide.mid, BodyJoint.shoulder),
  BodyPoint(BodySide.mid, BodyJoint.hip),
);
const _eachKnee = JointAngleMetric(
  BodyPoint(BodySide.each, BodyJoint.hip),
  BodyPoint(BodySide.each, BodyJoint.knee),
  BodyPoint(BodySide.each, BodyJoint.ankle),
);

Criterion _criterion(
  String id,
  Metric metric, {
  required double target,
  required double tolerance,
  double weight = 1,
}) {
  return Criterion(
    id: id,
    metric: metric,
    target: target,
    tolerance: tolerance,
    weight: weight,
    label: LocalizedText({'es': id}),
    correctionWhenLow: const LocalizedText({'es': 'más'}),
    correctionWhenHigh: const LocalizedText({'es': 'menos'}),
  );
}

KarateElement _element(
  List<Criterion> criteria, {
  EvaluationMode evaluation = EvaluationMode.criteria,
  CameraView cameraView = CameraView.side,
}) {
  return KarateElement(
    id: 'zenkutsu-dachi',
    kind: ElementKind.dachi,
    japaneseName: 'Zenkutsu-dachi',
    name: const LocalizedText({'es': 'Posición adelantada'}),
    description: const LocalizedText({'es': 'Descripción'}),
    cameraView: cameraView,
    evaluation: evaluation,
    criteria: criteria,
    notChecked: const [
      LocalizedText({'es': 'Pie trasero a 45°'}),
    ],
    components: const [],
    sources: const [],
  );
}

/// Simplified zenkutsu-dachi: front knee, back knee and stance length.
final _zenkutsu = _element([
  _criterion('front-knee', _frontKnee, target: 90, tolerance: 10, weight: 3),
  _criterion('back-knee', _backKnee, target: 175, tolerance: 8, weight: 2),
  _criterion(
    'length',
    _stanceLength,
    target: _correctLengthRatio,
    tolerance: 0.15,
    weight: 2,
  ),
]);

PoseFrame _stance(
  int index, {
  double frontKneeAngle = _correctFrontKnee,
  double backKneeAngle = _correctBackKnee,
  Facing facing = Facing.right,
  BodySide frontLeg = BodySide.left,
  Set<LandmarkType> hidden = const {},
}) {
  return buildSideStance(
    frontKneeAngle: frontKneeAngle,
    backKneeAngle: backKneeAngle,
    stanceLengthInShoulderWidths: _correctStanceLength,
    facing: facing,
    frontLeg: frontLeg,
    timestampMs: index * _frameIntervalMs,
    hidden: hidden,
  );
}

List<PoseFrame> _sequence({
  int count = _frameCount,
  double frontKneeAngle = _correctFrontKnee,
  double backKneeAngle = _correctBackKnee,
  Facing facing = Facing.right,
  BodySide frontLeg = BodySide.left,
}) {
  return [
    for (var index = 0; index < count; index++)
      _stance(
        index,
        frontKneeAngle: frontKneeAngle,
        backKneeAngle: backKneeAngle,
        facing: facing,
        frontLeg: frontLeg,
      ),
  ];
}

const _evaluator = PostureEvaluator();

Evaluated _evaluated(
  List<PoseFrame> frames,
  KarateElement element, {
  Strictness strictness = Strictness.normal,
  int? representativeTimestampMs,
}) {
  final result = _evaluator.evaluate(
    frames,
    element,
    strictness,
    representativeTimestampMs: representativeTimestampMs,
  );
  expect(result, isA<Evaluated>());
  return result as Evaluated;
}

NotEvaluable _notEvaluable(List<PoseFrame> frames, KarateElement element) {
  final result = _evaluator.evaluate(frames, element, Strictness.normal);
  expect(result, isA<NotEvaluable>());
  return result as NotEvaluable;
}

void main() {
  test('correct pose scores 100 with no deviations', () {
    final result = _evaluated(_sequence(), _zenkutsu);

    expect(result.score, 100);
    expect(
      result.results.map((item) => item.deviation),
      everyElement(Deviation.none),
    );
    expect(result.results.map((item) => item.criterion.id), [
      'front-knee',
      'back-knee',
      'length',
    ]);
    expect(result.results[0].measured, closeTo(90, 0.5));
    expect(result.results[2].measured, closeTo(_correctLengthRatio, 0.01));
    expect(result.notChecked, _zenkutsu.notChecked);
  });

  test('bent back knee reports low deviation on back knee criterion first', () {
    final result = _evaluated(_sequence(backKneeAngle: 150), _zenkutsu);

    final first = result.results.first;
    expect(first.criterion.id, 'back-knee');
    expect(first.deviation, Deviation.low);
    expect(first.measured, closeTo(150, 0.5));
    expect(first.score, 0);
    expect(
      result.results.skip(1).map((item) => item.deviation),
      everyElement(Deviation.none),
    );
    expect(result.score, lessThan(100));
  });

  test('straightened front knee reports high deviation', () {
    final result = _evaluated(_sequence(frontKneeAngle: 125), _zenkutsu);

    expect(result.results.first.criterion.id, 'front-knee');
    expect(result.results.first.deviation, Deviation.high);
  });

  test('mirrored pose scores the same as original', () {
    for (final backKneeAngle in [_correctBackKnee, 160.0]) {
      final original = _evaluated(
        _sequence(backKneeAngle: backKneeAngle),
        _zenkutsu,
      );
      final mirrored = _evaluated(
        _sequence(
          backKneeAngle: backKneeAngle,
          facing: Facing.left,
          frontLeg: BodySide.right,
        ),
        _zenkutsu,
      );
      final otherGuard = _evaluated(
        _sequence(backKneeAngle: backKneeAngle, frontLeg: BodySide.right),
        _zenkutsu,
      );

      for (final other in [mirrored, otherGuard]) {
        expect(other.score, original.score);
        for (var index = 0; index < original.results.length; index++) {
          expect(
            other.results[index].criterion.id,
            original.results[index].criterion.id,
          );
          expect(
            other.results[index].measured,
            closeTo(original.results[index].measured, 1e-6),
          );
          expect(
            other.results[index].deviation,
            original.results[index].deviation,
          );
        }
      }
    }
  });

  test(
    'feet missing in most frames yields bodyNotVisible with ankle joints',
    () {
      const ankles = {LandmarkType.leftAnkle, LandmarkType.rightAnkle};
      final frames = [
        for (var index = 0; index < _frameCount; index++)
          _stance(index, hidden: index.isEven ? const {} : ankles),
      ];
      // 14 settled frames: 16..29; odd ones (7) hide the ankles, plus one more.
      frames[16] = _stance(16, hidden: ankles);

      final result = _notEvaluable(frames, _zenkutsu);

      expect(result.reason, NotEvaluableReason.bodyNotVisible);
      expect(result.missingJoints, [BodyJoint.ankle]);
    },
  );

  test('feet removed from detection yields bodyNotVisible with ankles', () {
    final frames = [
      for (final frame in _sequence())
        editFrame(frame, removed: {LandmarkType.leftAnkle}),
    ];

    final result = _notEvaluable(frames, _zenkutsu);

    expect(result.reason, NotEvaluableReason.bodyNotVisible);
    expect(result.missingJoints, [BodyJoint.ankle]);
  });

  test('hidden knee yields bodyNotVisible with only the knee', () {
    final frames = [
      for (var index = 0; index < _frameCount; index++)
        _stance(index, hidden: const {LandmarkType.rightKnee}),
    ];

    final result = _notEvaluable(frames, _zenkutsu);

    expect(result.reason, NotEvaluableReason.bodyNotVisible);
    expect(result.missingJoints, [BodyJoint.knee]);
  });

  test('feet missing in few frames still evaluates', () {
    const ankles = {LandmarkType.leftAnkle, LandmarkType.rightAnkle};
    final frames = [
      for (var index = 0; index < _frameCount; index++)
        _stance(index, hidden: index % 5 == 0 ? ankles : const {}),
    ];

    final result = _evaluated(frames, _zenkutsu);

    expect(result.score, 100);
  });

  test('frontal pose for side element yields wrongView', () {
    final frames = [
      for (var index = 0; index < _frameCount; index++)
        buildFrontStance(
          feetWidthInShoulderWidths: 1,
          kneeAngle: 170,
          timestampMs: index * _frameIntervalMs,
        ),
    ];

    final result = _notEvaluable(frames, _zenkutsu);

    expect(result.reason, NotEvaluableReason.wrongView);
    expect(result.missingJoints, isEmpty);
  });

  test('frames in the wrong view are left out of the measurement', () {
    // Settled frames 16..29: the even ones (7 of 14) are frontal with bent
    // knees; mixed into the median they would push the front knee off.
    final frames = [
      for (var index = 0; index < _frameCount; index++)
        index.isEven
            ? buildFrontStance(
                feetWidthInShoulderWidths: 1,
                kneeAngle: 120,
                timestampMs: index * _frameIntervalMs,
              )
            : _stance(index),
    ];

    final byMedians = _evaluated(frames, _zenkutsu);
    // 528 ms is a frontal frame; the nearest side frame is 561 ms (17).
    final byTime = _evaluated(
      frames,
      _zenkutsu,
      representativeTimestampMs: 16 * _frameIntervalMs,
    );

    expect(byMedians.score, 100);
    expect(
      byMedians.results.map((item) => item.deviation),
      everyElement(Deviation.none),
    );
    expect(byMedians.representativeFrameIndex.isOdd, isTrue);
    expect(byTime.representativeFrameIndex, 17);
  });

  test('fewer than minimumFrames in view yields tooFewFrames', () {
    // 16 + 8 frames leave 8 settled; 4 in view is half (not wrong view) but
    // too few to judge.
    final frames = [
      for (var index = 0; index < _firstSettledIndex + 8; index++)
        index.isEven
            ? buildFrontStance(
                feetWidthInShoulderWidths: 1,
                kneeAngle: 170,
                timestampMs: index * _frameIntervalMs,
              )
            : _stance(index),
    ];

    expect(
      _notEvaluable(frames, _zenkutsu).reason,
      NotEvaluableReason.tooFewFrames,
    );
  });

  test('facing is voted only by frames in the right view', () {
    // 7 frontal frames would vote "right" by default and outnumber the
    // 5 side frames facing left; 2 side frames face right.
    final frames = [
      for (var index = 0; index < _frameCount; index++)
        if (index.isEven)
          buildFrontStance(
            feetWidthInShoulderWidths: 1,
            kneeAngle: 170,
            timestampMs: index * _frameIntervalMs,
          )
        else
          _stance(
            index,
            facing: index == 17 || index == 19 ? Facing.right : Facing.left,
          ),
    ];
    final clean = _evaluated(_sequence(facing: Facing.left), _zenkutsu);

    final result = _evaluated(frames, _zenkutsu);

    expect(result.score, clean.score);
    for (var index = 0; index < clean.results.length; index++) {
      expect(
        result.results[index].measured,
        closeTo(clean.results[index].measured, 1e-6),
      );
    }
  });

  test('frames only during settle period yields tooFewFrames', () {
    expect(
      _notEvaluable(_sequence(count: _firstSettledIndex), _zenkutsu).reason,
      NotEvaluableReason.tooFewFrames,
    );
    expect(
      _notEvaluable(const [], _zenkutsu).reason,
      NotEvaluableReason.tooFewFrames,
    );
    // Four settled frames are still too few; five are enough.
    expect(
      _notEvaluable(_sequence(count: _firstSettledIndex + 4), _zenkutsu).reason,
      NotEvaluableReason.tooFewFrames,
    );
    _evaluated(_sequence(count: _firstSettledIndex + 5), _zenkutsu);
  });

  test('element with evaluation none yields notEvaluableElement', () {
    final element = _element(const [], evaluation: EvaluationMode.none);

    final result = _notEvaluable(_sequence(), element);

    expect(result.reason, NotEvaluableReason.notEvaluableElement);
  });

  test('element with reference evaluation yields notEvaluableElement', () {
    final element = _element(const [], evaluation: EvaluationMode.reference);

    expect(
      _notEvaluable(_sequence(), element).reason,
      NotEvaluableReason.notEvaluableElement,
    );
  });

  test('strict scores lower than flexible for same slightly-off pose', () {
    final frames = _sequence(frontKneeAngle: 104);

    final flexible = _evaluated(
      frames,
      _zenkutsu,
      strictness: Strictness.flexible,
    );
    final normal = _evaluated(frames, _zenkutsu);
    final strict = _evaluated(frames, _zenkutsu, strictness: Strictness.strict);

    expect(flexible.score, 100);
    expect(strict.score, lessThan(normal.score));
    expect(normal.score, lessThan(flexible.score));
  });

  test('single noisy frame does not change result', () {
    // 26 frames leave 10 settled frames at 90°; one more at 120° among them.
    final clean = _sequence(count: 26);
    final noisy = [
      ...clean.sublist(0, 20),
      _stance(20, frontKneeAngle: 120),
      for (var index = 20; index < 26; index++) _stance(index + 1),
    ];

    final cleanResult = _evaluated(clean, _zenkutsu);
    final noisyResult = _evaluated(noisy, _zenkutsu);

    expect(noisyResult.score, cleanResult.score);
    expect(
      noisyResult.results.first.measured,
      closeTo(cleanResult.results.first.measured, 1e-6),
    );
  });

  test('representative frame is nearest to given timestamp', () {
    final result = _evaluated(
      _sequence(),
      _zenkutsu,
      representativeTimestampMs: 700,
    );

    // 693 ms (index 21) is nearer to 700 than 726 ms (index 22).
    expect(result.representativeFrameIndex, 21);
  });

  test('representative frame defaults to the one nearest the medians', () {
    final angles = <double>[86, 87, 88, 89, 91, 92, 90, 93, 94];
    final frames = [
      ..._sequence(count: _firstSettledIndex),
      for (var offset = 0; offset < angles.length; offset++)
        _stance(_firstSettledIndex + offset, frontKneeAngle: angles[offset]),
    ];

    final result = _evaluated(frames, _zenkutsu);

    expect(result.representativeFrameIndex, _firstSettledIndex + 6);
  });

  test('each side metric uses the worse side', () {
    final element = _element([
      _criterion('knees', _eachKnee, target: 90, tolerance: 10),
    ]);

    for (final frontLeg in [BodySide.left, BodySide.right]) {
      final result = _evaluated(_sequence(frontLeg: frontLeg), element);

      // The front knee (90°) is right; the straight back knee is the worse.
      expect(result.results.single.measured, closeTo(180, 0.5));
      expect(result.results.single.deviation, Deviation.high);
      expect(result.score, 0);
    }
  });

  test('each side result records which side failed', () {
    final element = _element([
      _criterion('knees', _eachKnee, target: 90, tolerance: 10),
    ]);

    // The straight back knee fails: it is the left leg, then the right.
    for (final (frontLeg, failing) in [
      (BodySide.right, BodySide.left),
      (BodySide.left, BodySide.right),
    ]) {
      final result = _evaluated(_sequence(frontLeg: frontLeg), element);
      expect(result.results.single.side, failing);
    }
  });

  test('results of non-each criteria have no side', () {
    final result = _evaluated(_sequence(frontKneeAngle: 120), _zenkutsu);

    expect(result.results.map((item) => item.side), everyElement(isNull));
  });

  test('evaluated result keeps the facing it judged with', () {
    expect(_evaluated(_sequence(), _zenkutsu).facing, Facing.right);
    expect(
      _evaluated(_sequence(facing: Facing.left), _zenkutsu).facing,
      Facing.left,
    );
    // A front view always counts as facing right, whatever the nose says.
    final front = _element([
      _criterion('knees', _eachKnee, target: 130, tolerance: 10),
    ], cameraView: CameraView.front);
    final frames = [
      for (var index = 0; index < _frameCount; index++)
        buildFrontStance(
          feetWidthInShoulderWidths: 2,
          kneeAngle: 130,
          facing: Facing.left,
          timestampMs: index * _frameIntervalMs,
        ),
    ];
    expect(_evaluated(frames, front).facing, Facing.right);
  });

  test('score is weighted', () {
    // Back knee at 170.05° against 180 ± 5: d just under 2 × tol, so the
    // score is 0.5 (plus a hair to keep 87.5 off the rounding edge).
    final element = _element([
      _criterion(
        'front-knee',
        _frontKnee,
        target: 90,
        tolerance: 10,
        weight: 3,
      ),
      _criterion('back-knee', _backKnee, target: 180, tolerance: 5, weight: 1),
    ]);

    final result = _evaluated(_sequence(backKneeAngle: 170.05), element);

    expect(result.results.first.criterion.id, 'back-knee');
    expect(result.results.first.score, closeTo(0.5, 0.01));
    expect(result.results.last.score, 1);
    expect(result.score, 88);
  });

  test('failing criteria are ordered by weighted loss', () {
    // Front knee off by a little but weighs 3; back knee off by a lot.
    final result = _evaluated(
      _sequence(frontKneeAngle: 110, backKneeAngle: 150),
      _zenkutsu,
    );

    final ids = result.results.map((item) => item.criterion.id).toList();
    // back knee: 2 × 1.0 = 2.0 loss; front knee: 3 × 0.5 = 1.5 loss.
    expect(ids.take(2), ['back-knee', 'front-knee']);
  });

  test('failing criteria with equal loss keep program order', () {
    final frontFirst = [
      _criterion('front-knee', _frontKnee, target: 90, tolerance: 10),
      _criterion('back-knee', _backKnee, target: 175, tolerance: 8),
    ];
    final frames = _sequence(frontKneeAngle: 125, backKneeAngle: 150);

    for (final criteria in [frontFirst, frontFirst.reversed.toList()]) {
      final result = _evaluated(frames, _element(criteria));

      expect(result.results.map((item) => item.score), [0, 0]);
      expect(
        result.results.map((item) => item.criterion.id),
        criteria.map((criterion) => criterion.id),
      );
    }
  });

  test('front view measures the same whatever facing the nose suggests', () {
    // Facing the camera, the practitioner's left ankle is at image +x, so
    // the ankle offset is +2 shoulder widths. A nose shifted sideways would
    // make detectFacing guess a side; the front view must ignore that guess.
    const feetWidth = NormalizedOffsetMetric(
      BodyPoint(BodySide.left, BodyJoint.ankle),
      BodyPoint(BodySide.right, BodyJoint.ankle),
      OffsetAxis.horizontal,
      BodyPoint(BodySide.left, BodyJoint.shoulder),
      BodyPoint(BodySide.right, BodyJoint.shoulder),
    );
    final element = _element([
      _criterion('width', feetWidth, target: 2, tolerance: 0.2),
    ], cameraView: CameraView.front);
    List<PoseFrame> framesWithNoseShift(double shift) {
      return [
        for (var index = 0; index < _frameCount; index++)
          () {
            final frame = buildFrontStance(
              feetWidthInShoulderWidths: 2,
              kneeAngle: 130,
              timestampMs: index * _frameIntervalMs,
            );
            final nose = frame.landmarks[LandmarkType.nose]!;
            return editFrame(
              frame,
              moved: {LandmarkType.nose: (x: nose.x + shift, y: nose.y)},
            );
          }(),
      ];
    }

    for (final shift in [-0.1, 0.0, 0.1]) {
      final frames = framesWithNoseShift(shift * syntheticImageWidth);
      final result = _evaluated(frames, element);

      expect(result.results.single.measured, closeTo(2, 1e-6));
      expect(result.score, 100);
    }
    final guessedLeft = framesWithNoseShift(-0.1 * syntheticImageWidth);
    expect(detectFacing(guessedLeft.last), Facing.left);
  });

  test('strictness tolerance factors', () {
    expect(Strictness.flexible.toleranceFactor, 1.5);
    expect(Strictness.normal.toleranceFactor, 1.0);
    expect(Strictness.strict.toleranceFactor, 0.7);
  });

  group('unseenJoints', () {
    test('none when every required point is seen', () {
      expect(_evaluator.unseenJoints(_stance(0), _zenkutsu), isEmpty);
    });

    test('front and back points need both ankles', () {
      final element = _element([
        _criterion('front-knee', _frontKnee, target: 90, tolerance: 10),
      ]);
      // The hidden ankle is the back one, yet the front leg cannot be told.
      final frame = _stance(0, hidden: {LandmarkType.rightAnkle});

      expect(_evaluator.unseenJoints(frame, element), {BodyJoint.ankle});
    });

    test('low points of each side are reported', () {
      final element = _element([
        _criterion('knees', _eachKnee, target: 130, tolerance: 10),
      ], cameraView: CameraView.front);
      final frame = buildFrontStance(
        feetWidthInShoulderWidths: 2,
        kneeAngle: 130,
        hidden: {LandmarkType.rightKnee},
      );

      expect(_evaluator.unseenJoints(frame, element), {BodyJoint.knee});
    });

    test('points outside the criteria are not required', () {
      final frame = _stance(0, hidden: {LandmarkType.leftWrist});

      expect(_evaluator.unseenJoints(frame, _zenkutsu), isEmpty);
    });
  });
}
