import 'package:app_karate/domain/program/program.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/program_fixtures.dart';

void main() {
  test('practicable elements are the evaluable requirements in order', () {
    final json = buildProgramJson();
    final grade = (json['grades'] as List).first as Map<String, dynamic>;
    grade['requirements'] = [
      {'elementId': 'heian-shodan'},
      {'elementId': 'zenkutsu-dachi'},
      {'elementId': 'missing-element'},
    ];
    final program = Program.fromJson(json);

    final queue = program.practicableElements(program.grades.first);

    expect(queue.map((element) => element.id), ['zenkutsu-dachi']);
  });
}
