import 'dart:convert';
import 'dart:io';

import 'package:app_karate/data/recording/recording_repository.dart';
import 'package:app_karate/domain/pose/pose_sequence.dart';
import 'package:app_karate/domain/program/element.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/synthetic_pose.dart';

PoseSequence _sequence({String? label = 'error: rodilla adentro'}) {
  final frame = buildFrontStance(feetWidthInShoulderWidths: 2, kneeAngle: 130);
  return PoseSequence(
    elementId: 'kiba-dachi',
    label: label,
    expectedView: CameraView.front,
    recordedAt: DateTime(2026, 12, 21, 9, 5, 7),
    frames: [frame, frame],
  );
}

void main() {
  late Directory temporaryDirectory;
  late RecordingRepository repository;

  setUp(() {
    temporaryDirectory = Directory.systemTemp.createTempSync('recordings_');
    repository = RecordingRepository(
      Directory('${temporaryDirectory.path}/recordings'),
    );
  });

  tearDown(() => temporaryDirectory.deleteSync(recursive: true));

  test('repository saves and lists sequence with file name pattern', () async {
    expect(await repository.list(), isEmpty);

    final file = await repository.save(_sequence());

    expect(
      file.uri.pathSegments.last,
      'kiba-dachi__error-rodilla-adentro__20261221-090507.json',
    );
    final listed = await repository.list();
    expect(listed.map((listedFile) => listedFile.uri.pathSegments.last), [
      file.uri.pathSegments.last,
    ]);
    final decoded = PoseSequence.fromJson(
      jsonDecode(await file.readAsString()) as Map<String, dynamic>,
    );
    expect(decoded.label, 'error: rodilla adentro');
    expect(decoded.frames, hasLength(2));
  });

  test('saved file contains no image data', () async {
    final file = await repository.save(_sequence());

    final json = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    expect(json.keys.toSet(), _sequence().toJson().keys.toSet());
    for (final frame in json['frames'] as List<dynamic>) {
      expect((frame as Map<String, dynamic>).keys.toSet(), {
        't',
        'w',
        'h',
        'lm',
      });
    }
  });

  test('label is made file-safe and duplicates do not overwrite', () async {
    final first = await repository.save(_sequence(label: 'Error: pie ÑANDÚ!'));
    final second = await repository.save(_sequence(label: 'Error: pie ÑANDÚ!'));
    final unlabeled = await repository.save(_sequence(label: null));

    expect(
      first.uri.pathSegments.last,
      'kiba-dachi__error-pie-nandu__20261221-090507.json',
    );
    expect(
      second.uri.pathSegments.last,
      'kiba-dachi__error-pie-nandu__20261221-090507-2.json',
    );
    expect(
      unlabeled.uri.pathSegments.last,
      'kiba-dachi__unlabeled__20261221-090507.json',
    );
    expect(await repository.list(), hasLength(3));
  });
}
