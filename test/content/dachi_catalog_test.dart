import 'dart:convert';
import 'dart:math' as math;

import 'package:app_karate/domain/evaluation/body_geometry.dart';
import 'package:app_karate/domain/evaluation/evaluation_result.dart';
import 'package:app_karate/domain/evaluation/posture_evaluator.dart';
import 'package:app_karate/domain/evaluation/strictness.dart';
import 'package:app_karate/domain/pose/pose_frame.dart';
import 'package:app_karate/domain/program/body_point.dart';
import 'package:app_karate/domain/program/element.dart';
import 'package:app_karate/domain/program/localized_text.dart';
import 'package:app_karate/domain/program/program.dart';
import 'package:app_karate/domain/program/program_validator.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/synthetic_pose.dart';

const _programAsset = 'assets/programs/liga-bogota.json';

const _frameIntervalMs = 33;

/// 30 frames at 33 ms leave 14 after the evaluator's 500 ms settle period.
const _frameCount = 30;

/// Share of a criterion's tolerance that the other inputs of a correct pose
/// may drift while a criterion is checked for false corrections.
const _driftShare = 0.8;

/// Drift, in degrees, of an input no criterion checks (neko's front knee).
const _uncheckedDrift = 10.0;

/// Who holds the stance: proportions, facing and leading leg.
class _Body {
  const _Body({
    this.scale = 1.0,
    this.legs = 1.0,
    this.facing = Facing.right,
    this.frontLeg = BodySide.left,
  });

  final double scale;
  final double legs;
  final Facing facing;
  final BodySide frontLeg;

  @override
  String toString() =>
      'scale $scale legs $legs ${facing.name} front ${frontLeg.name}';
}

/// Short and tall bodies, short and long legs, toward either side with
/// either leg ahead (Review Focus 1 and 3).
final _bodies = [
  for (final scale in [0.7, 1.3])
    for (final legs in [0.85, 1.15])
      for (final facing in Facing.values)
        for (final frontLeg in [BodySide.left, BodySide.right])
          _Body(scale: scale, legs: legs, facing: facing, frontLeg: frontLeg),
];

/// One builder input of a stance. [criterionId] names the catalog criterion
/// that checks it; [criterionPerInput] converts the input unit into the
/// criterion's unit (e.g. shoulder widths into torso lengths). Inputs no
/// criterion checks drift by [_uncheckedDrift].
class _Input {
  const _Input(
    this.value, {
    this.criterionId,
    this.criterionPerInput = 1,
    this.max = 180,
  });

  final double value;
  final String? criterionId;
  final double criterionPerInput;
  final double max;
}

typedef _StanceBuilder = PoseFrame Function(
  List<double> inputs,
  _Body body,
  int timestampMs,
);

/// Side stance from [frontKnee, backKnee, length in shoulder widths, trunk].
PoseFrame _buildSide(List<double> inputs, _Body body, int timestampMs) {
  return buildSideStance(
    frontKneeAngle: inputs[0],
    backKneeAngle: inputs[1],
    stanceLengthInShoulderWidths: inputs[2],
    trunkTiltDegrees: inputs[3],
    bodyScale: body.scale,
    legToTorsoRatio: body.legs,
    facing: body.facing,
    frontLeg: body.frontLeg,
    timestampMs: timestampMs,
  );
}

/// Front stance from [feet width in shoulder widths, knees, trunk]. The
/// practitioner always faces the camera: [Facing.left] in the builder is a
/// back to the camera, which the app does not support.
PoseFrame _buildFront(List<double> inputs, _Body body, int timestampMs) {
  return buildFrontStance(
    feetWidthInShoulderWidths: inputs[0],
    kneeAngle: inputs[1],
    trunkTiltDegrees: inputs[2],
    bodyScale: body.scale,
    legToTorsoRatio: body.legs,
    timestampMs: timestampMs,
  );
}

List<_Input> _side({
  required _Input frontKnee,
  required _Input backKnee,
  required double length,
}) {
  return [
    frontKnee,
    backKnee,
    _Input(
      length,
      criterionId: 'length',
      criterionPerInput: shoulderWidthPerTorso,
    ),
    const _Input(0, criterionId: 'trunk', max: 90),
  ];
}

List<_Input> _front({required double width, required _Input knees}) {
  return [
    _Input(width, criterionId: 'feet-width'),
    knees,
    const _Input(0, criterionId: 'trunk', max: 90),
  ];
}

/// The correct pose of an evaluable dachi (plus other correct variants the
/// sources allow) and one typical error with the correction it must produce
/// first.
class _DachiCase {
  const _DachiCase({
    required this.id,
    required this.build,
    required this.inputs,
    this.otherCorrect = const [],
    required this.errorInputs,
    required this.errorDescription,
    required this.expectedCriterion,
    required this.expectedDeviation,
  });

  final String id;
  final _StanceBuilder build;
  final List<_Input> inputs;
  final List<List<double>> otherCorrect;
  final List<double> errorInputs;
  final String errorDescription;
  final String expectedCriterion;
  final Deviation expectedDeviation;

  List<double> get correct => [for (final input in inputs) input.value];
}

final _cases = [
  _DachiCase(
    id: 'zenkutsu-dachi',
    build: _buildSide,
    inputs: _side(
      frontKnee: const _Input(95, criterionId: 'front-knee'),
      backKnee: const _Input(175, criterionId: 'back-knee'),
      length: 2.0,
    ),
    errorInputs: [95, 140, 2.0, 0],
    errorDescription: 'back knee bent to 140°',
    expectedCriterion: 'back-knee',
    expectedDeviation: Deviation.low,
  ),
  _DachiCase(
    id: 'kiba-dachi',
    build: _buildFront,
    inputs: _front(
      width: 2.0,
      knees: const _Input(130, criterionId: 'knee-bend'),
    ),
    errorInputs: [2.0, 165, 0],
    errorDescription: 'knees almost straight (165°)',
    expectedCriterion: 'knee-bend',
    expectedDeviation: Deviation.high,
  ),
  _DachiCase(
    id: 'kokutsu-dachi',
    build: _buildSide,
    inputs: _side(
      frontKnee: const _Input(155, criterionId: 'front-knee'),
      backKnee: const _Input(110, criterionId: 'back-knee'),
      length: 1.8,
    ),
    errorInputs: [155, 140, 1.8, 0],
    errorDescription: 'back knee barely bent (140°)',
    expectedCriterion: 'back-knee',
    expectedDeviation: Deviation.high,
  ),
  _DachiCase(
    id: 'fudo-dachi',
    build: _buildSide,
    inputs: _side(
      frontKnee: const _Input(115, criterionId: 'front-knee'),
      backKnee: const _Input(120, criterionId: 'back-knee'),
      length: 1.9,
    ),
    errorInputs: [115, 175, 1.9, 0],
    errorDescription: 'back leg straight as in zenkutsu',
    expectedCriterion: 'back-knee',
    expectedDeviation: Deviation.high,
  ),
  _DachiCase(
    id: 'neko-ashi-dachi',
    build: _buildSide,
    inputs: _side(
      // The front knee is not checked (its heel is raised in a real neko).
      frontKnee: const _Input(120),
      backKnee: const _Input(105, criterionId: 'back-knee'),
      length: 0.8,
    ),
    errorInputs: [120, 140, 0.8, 0],
    errorDescription: 'back knee barely bent (140°)',
    expectedCriterion: 'back-knee',
    expectedDeviation: Deviation.high,
  ),
  _DachiCase(
    id: 'sanchin-dachi',
    build: _buildFront,
    inputs: _front(
      width: 0.825,
      knees: const _Input(160, criterionId: 'knee-bend'),
    ),
    // Hip width (sources) and shoulder width (brief) are both correct.
    otherCorrect: [
      [0.65, 160, 0],
      [1.0, 160, 0],
    ],
    errorInputs: [0.825, 180, 0],
    errorDescription: 'knees locked straight',
    expectedCriterion: 'knee-bend',
    expectedDeviation: Deviation.high,
  ),
  _DachiCase(
    id: 'hachiji-dachi',
    build: _buildFront,
    inputs: _front(
      width: 0.825,
      knees: const _Input(180, criterionId: 'straight-knees', max: 180),
    ),
    otherCorrect: [
      [0.65, 180, 0],
      [1.0, 180, 0],
    ],
    errorInputs: [0.825, 150, 0],
    errorDescription: 'knees bent (150°)',
    expectedCriterion: 'straight-knees',
    expectedDeviation: Deviation.low,
  ),
  _DachiCase(
    id: 'heisoku-dachi',
    build: _buildFront,
    inputs: _front(
      width: 0.25,
      knees: const _Input(180, criterionId: 'straight-knees', max: 180),
    ),
    errorInputs: [1.0, 180, 0],
    errorDescription: 'feet a shoulder width apart',
    expectedCriterion: 'feet-width',
    expectedDeviation: Deviation.high,
  ),
  _DachiCase(
    id: 'musubi-dachi',
    build: _buildFront,
    inputs: _front(
      width: 0.25,
      knees: const _Input(180, criterionId: 'straight-knees', max: 180),
    ),
    errorInputs: [1.0, 180, 0],
    errorDescription: 'heels a shoulder width apart',
    expectedCriterion: 'feet-width',
    expectedDeviation: Deviation.high,
  ),
];

List<PoseFrame> _frames(
  _StanceBuilder build,
  List<double> inputs, [
  _Body body = const _Body(),
]) {
  return [
    for (var index = 0; index < _frameCount; index++)
      build(inputs, body, index * _frameIntervalMs),
  ];
}

Evaluated _evaluate(
  List<PoseFrame> frames,
  KarateElement element, [
  Strictness strictness = Strictness.normal,
]) {
  final result = const PostureEvaluator().evaluate(frames, element, strictness);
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

void _expectCorrect(Evaluated result, String why) {
  final reason = '$why: ${_describe(result)}';
  expect(result.score, greaterThanOrEqualTo(90), reason: reason);
  expect(
    result.results.map((item) => item.deviation),
    everyElement(Deviation.none),
    reason: reason,
  );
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

/// Correct poses with one input moved by [_driftShare] of the tolerance of
/// the criterion that checks it, up and down.
List<(String, List<double>)> _driftedPoses(
  _DachiCase dachi,
  KarateElement element,
) {
  final poses = <(String, List<double>)>[];
  for (final (index, input) in dachi.inputs.indexed) {
    final criterionId = input.criterionId;
    final drift = criterionId == null
        ? _uncheckedDrift
        : _driftShare *
              element.criteria
                  .firstWhere((criterion) => criterion.id == criterionId)
                  .tolerance /
              input.criterionPerInput;
    for (final sign in [-1, 1]) {
      final inputs = [...dachi.correct];
      inputs[index] = math.min(input.max, input.value + sign * drift);
      poses.add(('input $index = ${inputs[index]}', inputs));
    }
  }
  return poses;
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
    expect(program.grades, isNotEmpty);
  });

  test('catalog has every dachi with its evaluation mode', () {
    final evaluable = [for (final item in _cases) item.id];
    // The catalog also holds the study-only kata, kihon, techniques and kumite
    // of the exams; the dachi among them are the nine evaluable ones plus kosa.
    final dachiIds = program.catalog.values
        .where((element) => element.kind == ElementKind.dachi)
        .map((element) => element.id);
    expect(dachiIds, unorderedEquals([...evaluable, 'kosa-dachi']));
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

  test('kosa-dachi is study only', () {
    final kosa = program.catalog['kosa-dachi']!;
    expect(kosa.kind, ElementKind.dachi);
    expect(kosa.evaluation, EvaluationMode.none);
    expect(kosa.criteria, isEmpty);
    final result = const PostureEvaluator().evaluate(
      _frames(_buildFront, [0.25, 150, 0]),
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
        final result = _evaluate(_frames(dachi.build, dachi.correct), element);
        _expectCorrect(result, 'reference pose');
      });

      test('correct pose passes for short and tall bodies', () {
        // Every correct pose, every body and every strictness: proportions
        // alone must never turn into a correction.
        final element = program.catalog[dachi.id]!;
        for (final inputs in [dachi.correct, ...dachi.otherCorrect]) {
          for (final body in _bodies) {
            final frames = _frames(dachi.build, inputs, body);
            _expectInImage(frames.first, '$inputs $body');
            for (final strictness in Strictness.values) {
              _expectCorrect(
                _evaluate(frames, element, strictness),
                '$inputs $body ${strictness.name}',
              );
            }
          }
        }
      });

      test('correct pose with drifted inputs passes for every body', () {
        // A pose still within every tolerance must not trip another,
        // proportion-dependent criterion.
        final element = program.catalog[dachi.id]!;
        for (final (drift, inputs) in _driftedPoses(dachi, element)) {
          for (final body in _bodies) {
            _expectCorrect(
              _evaluate(_frames(dachi.build, inputs, body), element),
              '$drift $body',
            );
          }
        }
      });

      test('${dachi.errorDescription} reports ${dachi.expectedCriterion} '
          'first', () {
        final element = program.catalog[dachi.id]!;
        final result = _evaluate(
          _frames(dachi.build, dachi.errorInputs),
          element,
        );
        final first = result.results.first;
        final reason = _describe(result);
        expect(first.criterion.id, dachi.expectedCriterion, reason: reason);
        expect(first.deviation, dachi.expectedDeviation, reason: reason);
        expect(result.score, lessThan(90), reason: reason);
      });
    });
  }
}
