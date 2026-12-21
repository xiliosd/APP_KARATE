import 'dart:convert';

import 'package:app_karate/domain/evaluation/body_geometry.dart';
import 'package:app_karate/domain/evaluation/evaluation_result.dart';
import 'package:app_karate/domain/evaluation/posture_evaluator.dart';
import 'package:app_karate/domain/evaluation/strictness.dart';
import 'package:app_karate/domain/pose/pose_frame.dart';
import 'package:app_karate/domain/program/body_point.dart';
import 'package:app_karate/domain/program/element.dart';
import 'package:app_karate/domain/program/localized_text.dart';
import 'package:app_karate/domain/program/metric.dart';
import 'package:app_karate/domain/program/program.dart';
import 'package:app_karate/domain/program/program_validator.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/synthetic_pose.dart';

const _programAsset = 'assets/programs/liga-bogota.json';

const _frameIntervalMs = 33;

/// 30 frames at 33 ms leave 14 after the evaluator's 500 ms settle period.
const _frameCount = 30;

/// Builds one frame of a stance for a body of the given proportions.
typedef _StanceBuilder = PoseFrame Function({
  required int timestampMs,
  required double bodyScale,
  required double legToTorsoRatio,
  required Facing facing,
  required BodySide frontLeg,
});

/// A stance seen from the side, from its knee angles and length (the values
/// documented as correct in `docs/referencias/criterios-dachi.md`).
_StanceBuilder _side(double frontKnee, double backKnee, double length) {
  return ({
    required timestampMs,
    required bodyScale,
    required legToTorsoRatio,
    required facing,
    required frontLeg,
  }) => buildSideStance(
    frontKneeAngle: frontKnee,
    backKneeAngle: backKnee,
    stanceLengthInShoulderWidths: length,
    bodyScale: bodyScale,
    legToTorsoRatio: legToTorsoRatio,
    facing: facing,
    frontLeg: frontLeg,
    timestampMs: timestampMs,
  );
}

/// A symmetric stance seen from the front. `frontLeg` does not apply, and
/// [Facing.left] would be a view from behind, so it always faces the camera.
_StanceBuilder _front(double feetWidth, double kneeAngle) {
  return ({
    required timestampMs,
    required bodyScale,
    required legToTorsoRatio,
    required facing,
    required frontLeg,
  }) => buildFrontStance(
    feetWidthInShoulderWidths: feetWidth,
    kneeAngle: kneeAngle,
    bodyScale: bodyScale,
    legToTorsoRatio: legToTorsoRatio,
    timestampMs: timestampMs,
  );
}

/// The correct pose of an evaluable dachi and one typical error with the
/// correction it must produce first.
class _DachiCase {
  const _DachiCase({
    required this.id,
    required this.correct,
    required this.error,
    required this.errorDescription,
    required this.expectedCriterion,
    required this.expectedDeviation,
  });

  final String id;
  final _StanceBuilder correct;
  final _StanceBuilder error;
  final String errorDescription;
  final String expectedCriterion;
  final Deviation expectedDeviation;
}

final _cases = [
  _DachiCase(
    id: 'zenkutsu-dachi',
    correct: _side(95, 175, 2.0),
    error: _side(95, 140, 2.0),
    errorDescription: 'back knee bent to 140°',
    expectedCriterion: 'back-knee',
    expectedDeviation: Deviation.low,
  ),
  _DachiCase(
    id: 'kiba-dachi',
    correct: _front(2.0, 130),
    error: _front(2.0, 165),
    errorDescription: 'knees almost straight (165°)',
    expectedCriterion: 'knee-bend',
    expectedDeviation: Deviation.high,
  ),
  _DachiCase(
    id: 'kokutsu-dachi',
    correct: _side(155, 110, 1.8),
    error: _side(155, 140, 1.8),
    errorDescription: 'back knee barely bent (140°)',
    expectedCriterion: 'back-knee',
    expectedDeviation: Deviation.high,
  ),
  _DachiCase(
    id: 'fudo-dachi',
    correct: _side(115, 120, 1.9),
    error: _side(115, 175, 1.9),
    errorDescription: 'back leg straight as in zenkutsu',
    expectedCriterion: 'back-knee',
    expectedDeviation: Deviation.high,
  ),
  _DachiCase(
    id: 'neko-ashi-dachi',
    correct: _side(120, 105, 0.8),
    error: _side(120, 140, 0.8),
    errorDescription: 'back knee barely bent (140°), hips forward',
    expectedCriterion: 'back-knee',
    expectedDeviation: Deviation.high,
  ),
  _DachiCase(
    id: 'sanchin-dachi',
    correct: _front(0.85, 160),
    error: _front(0.85, 180),
    errorDescription: 'knees locked straight',
    expectedCriterion: 'knee-bend',
    expectedDeviation: Deviation.high,
  ),
  _DachiCase(
    id: 'hachiji-dachi',
    correct: _front(0.85, 180),
    error: _front(0.85, 150),
    errorDescription: 'knees bent (150°)',
    expectedCriterion: 'straight-knees',
    expectedDeviation: Deviation.low,
  ),
  _DachiCase(
    id: 'heisoku-dachi',
    correct: _front(0.25, 180),
    error: _front(1.0, 180),
    errorDescription: 'feet a shoulder width apart',
    expectedCriterion: 'feet-width',
    expectedDeviation: Deviation.high,
  ),
  _DachiCase(
    id: 'musubi-dachi',
    correct: _front(0.25, 180),
    error: _front(1.0, 180),
    errorDescription: 'heels a shoulder width apart',
    expectedCriterion: 'feet-width',
    expectedDeviation: Deviation.high,
  ),
];

List<PoseFrame> _frames(
  _StanceBuilder builder, {
  double bodyScale = 1.0,
  double legToTorsoRatio = 1.0,
  Facing facing = Facing.right,
  BodySide frontLeg = BodySide.left,
}) {
  return [
    for (var index = 0; index < _frameCount; index++)
      builder(
        timestampMs: index * _frameIntervalMs,
        bodyScale: bodyScale,
        legToTorsoRatio: legToTorsoRatio,
        facing: facing,
        frontLeg: frontLeg,
      ),
  ];
}

Evaluated _evaluate(List<PoseFrame> frames, KarateElement element) {
  final result = const PostureEvaluator().evaluate(
    frames,
    element,
    Strictness.normal,
  );
  expect(result, isA<Evaluated>(), reason: element.id);
  return result as Evaluated;
}

String _describe(Evaluated result) {
  return result.results
      .map(
        (item) =>
            '${item.criterion.id}=${item.measured.toStringAsFixed(2)} '
            '(${item.deviation.name})',
      )
      .join(', ');
}

void _expectInImage(PoseFrame frame, String reason) {
  for (final landmark in frame.landmarks.values) {
    expect(
      landmark.x,
      inInclusiveRange(0, frame.imageWidth),
      reason: '$reason ${landmark.type}',
    );
    expect(
      landmark.y,
      inInclusiveRange(0, frame.imageHeight),
      reason: '$reason ${landmark.type}',
    );
  }
}

void _expectSpanishAndEnglish(LocalizedText text, String where) {
  for (final language in ['es', 'en']) {
    expect(text.hasText(language), isTrue, reason: '$where [$language]');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Map<String, dynamic> json;
  late Program program;

  setUpAll(() async {
    json = jsonDecode(
      await rootBundle.loadString(_programAsset),
    ) as Map<String, dynamic>;
    program = Program.fromJson(json);
  });

  test('catalog parses and validates with no errors', () {
    expect(validateProgram(program), isEmpty);
    expect(program.id, 'liga-bogota');
    expect(program.defaultLanguage, 'es');
    expect(program.version, '0.1.0');
    expect(program.author, isNotEmpty);
    expect(program.sources, isNotEmpty);
    // Task 7 replaces this placeholder with the real exam grades.
    expect(program.grades.map((grade) => grade.id), ['temporal']);
  });

  test('catalog has every dachi with its evaluation mode', () {
    final evaluable = [for (final item in _cases) item.id];
    expect(program.catalog.keys, unorderedEquals([...evaluable, 'kosa-dachi']));
    for (final id in evaluable) {
      final element = program.catalog[id]!;
      expect(element.kind, ElementKind.dachi, reason: id);
      expect(element.evaluation, EvaluationMode.criteria, reason: id);
      expect(element.sources, isNotEmpty, reason: id);
    }
  });

  test('every text is in spanish and english, names in romaji', () {
    final romaji = RegExp(r'^[A-Za-z][A-Za-z -]*$');
    for (final element in program.catalog.values) {
      final id = element.id;
      expect(element.japaneseName, matches(romaji), reason: id);
      _expectSpanishAndEnglish(element.name, '$id.name');
      _expectSpanishAndEnglish(element.description, '$id.description');
      for (final (index, text) in element.notChecked.indexed) {
        _expectSpanishAndEnglish(text, '$id.notChecked[$index]');
      }
      for (final criterion in element.criteria) {
        final at = '$id.${criterion.id}';
        _expectSpanishAndEnglish(criterion.label, '$at.label');
        _expectSpanishAndEnglish(criterion.correctionWhenLow, '$at.low');
        _expectSpanishAndEnglish(criterion.correctionWhenHigh, '$at.high');
      }
    }
  });

  test('every evaluable dachi lists what is not checked or declares none', () {
    final catalog = json['catalog'] as Map<String, dynamic>;
    for (final entry in catalog.entries) {
      final element = entry.value as Map<String, dynamic>;
      expect(element.containsKey('notChecked'), isTrue, reason: entry.key);
      if (element['evaluation'] == 'criteria') {
        expect(element['notChecked'], isNotEmpty, reason: entry.key);
      }
    }
  });

  test('front-view horizontal offsets only target zero', () {
    // In a front view the facing is a guess (nose centred, feet pointing at
    // the camera), so the sign of a horizontal offset can flip between
    // sessions. Only a symmetric target (zero) is safe from that.
    for (final element in program.catalog.values) {
      if (element.cameraView != CameraView.front) {
        continue;
      }
      for (final criterion in element.criteria) {
        if (criterion.metric case NormalizedOffsetMetric(
          axis: OffsetAxis.horizontal,
        )) {
          expect(criterion.target, 0, reason: '${element.id}.${criterion.id}');
        }
      }
    }
  });

  test('kosa-dachi is study only', () {
    final kosa = program.catalog['kosa-dachi']!;
    expect(kosa.kind, ElementKind.dachi);
    expect(kosa.evaluation, EvaluationMode.none);
    expect(kosa.criteria, isEmpty);
    final result = const PostureEvaluator().evaluate(
      _frames(_front(0.25, 150)),
      kosa,
      Strictness.normal,
    );
    expect(
      (result as NotEvaluable).reason,
      NotEvaluableReason.notEvaluableElement,
    );
  });

  for (final dachi in _cases) {
    group(dachi.id, () {
      test('${dachi.id} correct pose scores at least 90', () {
        final element = program.catalog[dachi.id]!;
        final result = _evaluate(_frames(dachi.correct), element);
        expect(
          result.score,
          greaterThanOrEqualTo(90),
          reason: _describe(result),
        );
        expect(
          result.results.map((item) => item.deviation),
          everyElement(Deviation.none),
          reason: _describe(result),
        );
      });

      test('correct pose passes for short and tall bodies', () {
        final element = program.catalog[dachi.id]!;
        for (final bodyScale in [0.7, 1.3]) {
          for (final legToTorsoRatio in [0.85, 1.15]) {
            for (final facing in Facing.values) {
              for (final frontLeg in [BodySide.left, BodySide.right]) {
                final frames = _frames(
                  dachi.correct,
                  bodyScale: bodyScale,
                  legToTorsoRatio: legToTorsoRatio,
                  facing: facing,
                  frontLeg: frontLeg,
                );
                final body =
                    'scale $bodyScale legs $legToTorsoRatio '
                    '${facing.name} front ${frontLeg.name}';
                _expectInImage(frames.first, body);
                final result = _evaluate(frames, element);
                final reason = '$body: ${_describe(result)}';
                expect(result.score, greaterThanOrEqualTo(90), reason: reason);
                expect(
                  result.results.map((item) => item.deviation),
                  everyElement(Deviation.none),
                  reason: reason,
                );
              }
            }
          }
        }
      });

      test('${dachi.errorDescription} reports ${dachi.expectedCriterion} '
          'first', () {
        final element = program.catalog[dachi.id]!;
        final result = _evaluate(_frames(dachi.error), element);
        final first = result.results.first;
        expect(
          first.criterion.id,
          dachi.expectedCriterion,
          reason: _describe(result),
        );
        expect(
          first.deviation,
          dachi.expectedDeviation,
          reason: _describe(result),
        );
        expect(result.score, lessThan(90), reason: _describe(result));
      });
    });
  }
}
