import 'dart:convert';
import 'dart:io';

import 'package:app_karate/domain/pose/pose_sequence.dart';
import 'package:app_karate/domain/program/element.dart';
import 'package:app_karate/domain/program/program.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/recording_check.dart';
import '../support/synthetic_pose.dart';

/// Keeps the populated path of the recorded-fixtures test working while the
/// real folder is still empty.
void main() {
  late Directory directory;
  late Program program;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('recordings-test');
    program = Program.fromJson(
      jsonDecode(File('assets/programs/liga-bogota.json').readAsStringSync())
          as Map<String, dynamic>,
    );
  });

  tearDown(() => directory.deleteSync(recursive: true));

  File write(String name, String label, double backKneeAngle) {
    final sequence = PoseSequence(
      elementId: 'zenkutsu-dachi',
      label: label,
      expectedView: CameraView.side,
      recordedAt: DateTime(2026),
      frames: [
        for (var i = 0; i < 40; i++)
          buildSideStance(
            frontKneeAngle: 95,
            backKneeAngle: backKneeAngle,
            stanceLengthInShoulderWidths: 2.0,
            timestampMs: i * 33,
          ),
      ],
    );
    final file = File('${directory.path}/$name');
    file.parent.createSync(recursive: true);
    return file..writeAsStringSync(jsonEncode(sequence.toJson()));
  }

  test('finds recordings in nested folders (adb pull layout)', () {
    write('a.json', 'correcta', 175);
    write('recordings/b.json', 'correcta', 175);
    write('notes.txt', 'x', 175);

    final names = recordingFiles(directory).map((f) => f.uri.pathSegments.last);

    expect(names, ['a.json', 'b.json']);
    expect(recordingFiles(Directory('${directory.path}/missing')), isEmpty);
  });

  test('a correct recording and a labelled error pass', () {
    expectRecordingJudgedAsLabelled(write('ok.json', 'correcta', 175), program);
    expectRecordingJudgedAsLabelled(
      write('recordings/err.json', 'error: back-knee', 140),
      program,
    );
  });

  test('a mislabelled recording fails', () {
    expect(
      () => expectRecordingJudgedAsLabelled(
        write('bad.json', 'correcta', 140),
        program,
      ),
      throwsA(isA<TestFailure>()),
    );
    expect(
      () => expectRecordingJudgedAsLabelled(
        write('odd.json', 'whatever', 175),
        program,
      ),
      throwsA(isA<TestFailure>()),
    );
  });
}
