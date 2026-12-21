import 'package:app_karate/domain/program/program.dart';
import 'package:app_karate/domain/program/program_validator.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/program_fixtures.dart';

Map<String, dynamic> validJson() => buildProgramJson();

Map<String, dynamic> dachiJson(Map<String, dynamic> json) {
  return (json['catalog'] as Map<String, dynamic>)['zenkutsu-dachi']
      as Map<String, dynamic>;
}

List<String> errorsFor(Map<String, dynamic> json) {
  return validateProgram(Program.fromJson(json));
}

void main() {
  test('valid program has no errors', () {
    expect(errorsFor(validJson()), isEmpty);
  });

  test('requirement references unknown element', () {
    final json = validJson();
    final grade = (json['grades'] as List).first as Map<String, dynamic>;
    (grade['requirements'] as List).add({'elementId': 'ghost'});

    final errors = errorsFor(json);

    expect(errors.length, 1);
    expect(errors.single, contains('ghost'));
  });

  test('component references unknown element', () {
    final json = validJson();
    final kata = (json['catalog'] as Map)['heian-shodan'] as Map;
    kata['components'] = ['ghost'];

    final errors = errorsFor(json);

    expect(errors.length, 1);
    expect(errors.single, contains('ghost'));
  });

  test('criteria evaluation without criteria', () {
    final json = validJson();
    dachiJson(json)['criteria'] = [];

    final errors = errorsFor(json);

    expect(errors.length, 1);
    expect(errors.single, contains('zenkutsu-dachi'));
  });

  test('criteria evaluation without cameraView', () {
    final json = validJson();
    dachiJson(json).remove('cameraView');

    final errors = errorsFor(json);

    expect(errors.length, 1);
    expect(errors.single, contains('cameraView'));
  });

  test('front view criterion uses front or back side', () {
    final json = validJson();
    dachiJson(json)['cameraView'] = 'front';

    final errors = errorsFor(json);

    expect(errors, isNotEmpty);
    expect(errors.first, contains('knee'));
    expect(errors.first, contains('front'));
  });

  test('front view criterion with mid and each sides is valid', () {
    final json = validJson();
    final element = dachiJson(json);
    element['cameraView'] = 'front';
    (element['criteria'] as List).removeRange(0, 1);
    final criteria = element['criteria'] as List;
    ((criteria[0] as Map)['metric'] as Map)['to'] = 'each.shoulder';
    criteria.removeLast();

    expect(errorsFor(json), isEmpty);
  });

  test('tolerance not positive', () {
    final json = validJson();
    ((dachiJson(json)['criteria'] as List)[0] as Map)['tolerance'] = 0;

    final errors = errorsFor(json);

    expect(errors.length, 1);
    expect(errors.single, contains('tolerance'));
  });

  test('weight not positive', () {
    final json = validJson();
    ((dachiJson(json)['criteria'] as List)[1] as Map)['weight'] = -1;

    final errors = errorsFor(json);

    expect(errors.length, 1);
    expect(errors.single, contains('weight'));
  });

  test('duplicate grade order', () {
    final json = validJson();
    final grades = json['grades'] as List;
    grades.add({
      'id': '9-kyu',
      'order': 1,
      'name': text('9º kyu'),
      'beltColor': '#FFFF00',
      'requirements': [],
    });

    final errors = errorsFor(json);

    expect(errors.length, 1);
    expect(errors.single, contains('order'));
  });

  test('catalog key must equal element id', () {
    final json = validJson();
    dachiJson(json)['id'] = 'other';

    final errors = errorsFor(json);

    expect(errors.length, 1);
    expect(errors.single, contains('other'));
  });

  test('missing default language text', () {
    final json = validJson();
    dachiJson(json)['description'] = {'en': 'Only English'};
    final criterion = (dachiJson(json)['criteria'] as List)[0] as Map;
    criterion['correctionWhenLow'] = {'en': 'More'};

    final errors = errorsFor(json);

    expect(errors.length, 2);
    expect(errors.any((e) => e.contains('description')), isTrue);
    expect(errors.any((e) => e.contains('correctionWhenLow')), isTrue);
  });

  test('missing default language in every localized field is reported', () {
    final json = validJson();
    json['name'] = {'en': 'x'};
    final grade = (json['grades'] as List).first as Map;
    grade['name'] = {'en': 'x'};
    ((grade['requirements'] as List).first as Map)['note'] = {'en': 'x'};
    final element = dachiJson(json);
    element['name'] = {'en': 'x'};
    element['notChecked'] = [
      {'en': 'x'},
    ];
    final criterion = (element['criteria'] as List)[0] as Map;
    criterion['label'] = {'en': 'x'};
    criterion['correctionWhenHigh'] = {'en': 'x'};

    expect(errorsFor(json).length, 7);
  });
}
