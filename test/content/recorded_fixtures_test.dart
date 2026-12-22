import 'dart:convert';
import 'dart:io';

import 'package:app_karate/domain/evaluation/evaluation_result.dart';
import 'package:app_karate/domain/evaluation/posture_evaluator.dart';
import 'package:app_karate/domain/evaluation/strictness.dart';
import 'package:app_karate/domain/pose/pose_sequence.dart';
import 'package:app_karate/domain/program/program.dart';
import 'package:flutter_test/flutter_test.dart';

const _recordingsPath = 'test/fixtures/recordings';
const _programPath = 'assets/programs/liga-bogota.json';
const _correctLabel = 'correcta';
const _errorPrefix = 'error:';

/// Lowest score a correct recording may get.
const _minimumCorrectScore = 80;

/// Calibration recordings made with the phone (see the folder's README):
/// a correct one must pass, a labelled error must be caught first.
void main() {
  final files = Directory(_recordingsPath).existsSync()
      ? (Directory(_recordingsPath)
            .listSync()
            .whereType<File>()
            .where((file) => file.path.endsWith('.json'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path)))
      : <File>[];

  if (files.isEmpty) {
    test(
      'recorded fixtures',
      () {},
      skip:
          'no recordings in $_recordingsPath yet (record them with the '
          'phone; see README.md there)',
    );
    return;
  }

  final program = Program.fromJson(
    jsonDecode(File(_programPath).readAsStringSync()) as Map<String, dynamic>,
  );

  for (final file in files) {
    final name = file.uri.pathSegments.last;
    test('recording $name is judged as labelled', () {
      final sequence = PoseSequence.fromJson(
        jsonDecode(file.readAsStringSync()) as Map<dynamic, dynamic>,
      );
      final element = program.catalog[sequence.elementId];
      expect(element, isNotNull, reason: 'unknown element in $name');

      final result = const PostureEvaluator().evaluate(
        sequence.frames,
        element!,
        Strictness.normal,
      );
      expect(
        result,
        isA<Evaluated>(),
        reason: '$name was not evaluable: $result',
      );
      final evaluated = result as Evaluated;
      final label = (sequence.label ?? '').trim();
      final deviating = [
        for (final item in evaluated.results)
          if (item.deviation != Deviation.none) item.criterion.id,
      ];

      if (label == _correctLabel) {
        expect(
          evaluated.score,
          greaterThanOrEqualTo(_minimumCorrectScore),
          reason: '$name should be correct; deviating: $deviating',
        );
        expect(deviating, isEmpty, reason: '$name should be correct');
      } else if (label.startsWith(_errorPrefix)) {
        final criterionId = label.substring(_errorPrefix.length).trim();
        expect(
          element.criteria.any((criterion) => criterion.id == criterionId),
          isTrue,
          reason: '$name: "$criterionId" is not a criterion of the element',
        );
        expect(
          deviating,
          isNotEmpty,
          reason: '$name should show the error "$criterionId"',
        );
        expect(
          deviating.first,
          criterionId,
          reason: '$name: first deviation should be "$criterionId"',
        );
      } else {
        fail('$name has an unrecognised label: "$label"');
      }
    });
  }
}
