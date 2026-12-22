import 'dart:convert';
import 'dart:io';

import 'package:app_karate/domain/evaluation/evaluation_result.dart';
import 'package:app_karate/domain/evaluation/posture_evaluator.dart';
import 'package:app_karate/domain/evaluation/strictness.dart';
import 'package:app_karate/domain/pose/pose_sequence.dart';
import 'package:app_karate/domain/program/program.dart';
import 'package:flutter_test/flutter_test.dart';

const correctLabel = 'correcta';
const errorPrefix = 'error:';

/// Lowest score a correct recording may get.
const minimumCorrectScore = 80;

/// Every `.json` under [directory], however deep: `adb pull` into an existing
/// folder nests the files in a `recordings/` subfolder.
List<File> recordingFiles(Directory directory) {
  if (!directory.existsSync()) {
    return [];
  }
  return directory
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.json'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
}

/// Asserts that the recording in [file] is judged as its label says: a
/// correct one passes, a labelled error is caught first.
void expectRecordingJudgedAsLabelled(File file, Program program) {
  final name = file.uri.pathSegments.last;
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
  expect(result, isA<Evaluated>(), reason: '$name was not evaluable: $result');
  final evaluated = result as Evaluated;
  final label = (sequence.label ?? '').trim();
  final deviating = [
    for (final item in evaluated.results)
      if (item.deviation != Deviation.none) item.criterion.id,
  ];

  if (label == correctLabel) {
    expect(
      evaluated.score,
      greaterThanOrEqualTo(minimumCorrectScore),
      reason: '$name should be correct; deviating: $deviating',
    );
    expect(deviating, isEmpty, reason: '$name should be correct');
  } else if (label.startsWith(errorPrefix)) {
    final criterionId = label.substring(errorPrefix.length).trim();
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
}
