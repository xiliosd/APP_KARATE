import 'dart:convert';
import 'dart:io';

import 'package:app_karate/domain/program/program.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/recording_check.dart';

const _recordingsPath = 'test/fixtures/recordings';
const _programPath = 'assets/programs/liga-bogota.json';

/// Calibration recordings made with the phone (see the folder's README):
/// a correct one must pass, a labelled error must be caught first.
void main() {
  final files = recordingFiles(Directory(_recordingsPath));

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
    test('recording ${file.uri.pathSegments.last} is judged as labelled', () {
      expectRecordingJudgedAsLabelled(file, program);
    });
  }
}
