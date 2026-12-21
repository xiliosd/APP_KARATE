import 'dart:convert';

import 'package:app_karate/data/program/program_repository.dart';
import 'package:app_karate/domain/program/program.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/program_fixtures.dart';

class _StringBundle extends CachingAssetBundle {
  _StringBundle(this.content);

  final String content;

  @override
  Future<ByteData> load(String key) async {
    final bytes = Uint8List.fromList(utf8.encode(content));
    return ByteData.view(bytes.buffer);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('asset repository loads and validates bundled program', () async {
    final program = await AssetProgramRepository(rootBundle)
        .loadActiveProgram();

    expect(program.id, 'liga-bogota');
    expect(program.grades, isNotEmpty);
  });

  test('invalid program throws with error list', () async {
    final json = buildProgramJson();
    final grades = json['grades'] as List<dynamic>;
    final grade = grades.first as Map<String, dynamic>;
    (grade['requirements'] as List<dynamic>).add({'elementId': 'no-existe'});
    final repository = AssetProgramRepository(_StringBundle(jsonEncode(json)));

    await expectLater(
      repository.loadActiveProgram(),
      throwsA(
        isA<ProgramFormatException>().having(
          (error) => error.errors,
          'errors',
          contains(contains('no-existe')),
        ),
      ),
    );
  });
}
