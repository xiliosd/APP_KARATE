import 'dart:convert';

import 'package:app_karate/domain/program/element.dart';
import 'package:app_karate/domain/program/localized_text.dart';
import 'package:app_karate/domain/program/program.dart';
import 'package:app_karate/domain/program/program_validator.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _programAsset = 'assets/programs/liga-bogota.json';

const _examCount = 10;

/// Languages every text of the program must exist in.
const _languages = ['es', 'en'];

/// What each exam asks for, per the League guide: kata ids (in order), kumite
/// ids and number of kihon lines.
const _expectedExams =
    <String, ({List<String> kata, List<String> kumite, int kihon})>{
      'examen-01': (
        kata: ['taikyoku-shodan', 'taikyoku-nidan', 'taikyoku-sandan'],
        kumite: [],
        kihon: 5,
      ),
      'examen-02': (
        kata: [
          'taikyoku-shodan',
          'taikyoku-nidan',
          'taikyoku-sandan',
          'heian-shodan',
        ],
        kumite: ['gohon-kumite'],
        kihon: 7,
      ),
      'examen-03': (
        kata: ['heian-shodan', 'heian-nidan'],
        kumite: ['gohon-kumite'],
        kihon: 8,
      ),
      'examen-04': (
        kata: ['heian-nidan', 'heian-sandan'],
        kumite: ['gohon-kumite', 'sanbon-kumite'],
        kihon: 8,
      ),
      'examen-05': (
        kata: ['heian-sandan', 'heian-yondan'],
        kumite: ['sanbon-kumite', 'kihon-ippon-kumite'],
        kihon: 8,
      ),
      'examen-06': (
        kata: ['heian-yondan', 'heian-godan'],
        kumite: ['kihon-ippon-kumite'],
        kihon: 9,
      ),
      'examen-07': (
        kata: ['heian-godan', 'tekki-shodan'],
        kumite: ['kihon-ippon-kumite'],
        kihon: 12,
      ),
      'examen-08': (
        kata: _seniorKata,
        kumite: ['kihon-ippon-kumite'],
        kihon: 12,
      ),
      'examen-09': (
        kata: _seniorKata,
        kumite: ['kihon-ippon-kumite'],
        kihon: 12,
      ),
      'examen-10': (
        kata: _seniorKata,
        kumite: ['jiyu-ippon-kumite'],
        kihon: 15,
      ),
    };

const _seniorKata = [
  'bassai-dai',
  'jion',
  'empi',
  'kanku-dai',
  'jutte',
  'hangetsu',
  'gankaku',
];

/// Dachi assigned without a source that names the kata using it.
const _assumedDachi = [
  'musubi-dachi',
  'hachiji-dachi',
  'heisoku-dachi',
  'fudo-dachi',
  'neko-ashi-dachi',
  'sanchin-dachi',
];

String _examId(int number) => 'examen-${number.toString().padLeft(2, '0')}';

void _expectBothLanguages(LocalizedText? text, String where) {
  expect(text, isNotNull, reason: where);
  for (final language in _languages) {
    expect(text!.hasText(language), isTrue, reason: '$where [$language]');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Program program;

  setUpAll(() async {
    final json = jsonDecode(
      await rootBundle.loadString(_programAsset),
    ) as Map<String, dynamic>;
    program = Program.fromJson(json);
  });

  Grade exam(int number) =>
      program.grades.firstWhere((grade) => grade.id == _examId(number));

  Iterable<Requirement> requirementsOfKind(Grade grade, ElementKind kind) {
    return grade.requirements.where(
      (requirement) => program.catalog[requirement.elementId]!.kind == kind,
    );
  }

  Set<String> gradesRequiring(String elementId) {
    return {
      for (final grade in program.grades)
        if (grade.requirements.any(
          (requirement) => requirement.elementId == elementId,
        ))
          grade.id,
    };
  }

  test('liga program validates', () {
    expect(validateProgram(program), isEmpty);
  });

  test('has ten exams ordered without gaps', () {
    expect(program.grades.map((grade) => grade.id), [
      for (var number = 1; number <= _examCount; number++) _examId(number),
    ]);
    expect(program.grades.map((grade) => grade.order), [
      for (var number = 1; number <= _examCount; number++) number,
    ]);
    for (final grade in program.grades) {
      expect(grade.beltColor, matches(RegExp(r'^#[0-9A-Fa-f]{6}$')));
      expect(grade.requirements, isNotEmpty, reason: grade.id);
    }
  });

  test('first exam requires taikyoku kata and five kihon lines', () {
    final first = exam(1);
    final katas = requirementsOfKind(first, ElementKind.kata);
    expect(katas.map((item) => item.elementId), [
      'taikyoku-shodan',
      'taikyoku-nidan',
      'taikyoku-sandan',
    ]);
    expect(requirementsOfKind(first, ElementKind.kihon), hasLength(5));
    expect(requirementsOfKind(first, ElementKind.kumite), isEmpty);
  });

  test('exam 10 is first dan with bunkai note', () {
    final last = exam(_examCount);
    expect(last.beltColor.toUpperCase(), '#000000');
    expect(last.name.values['es'], contains('1.er dan'));
    final katas = requirementsOfKind(last, ElementKind.kata).toList();
    expect(katas, isNotEmpty);
    for (final kata in katas) {
      expect(kata.note!.values['es'], contains('bunkai'));
      expect(kata.note!.values['en'], contains('bunkai'));
    }
  });

  test('zenkutsu and kiba belong to exam 01 and kokutsu to exam 02', () {
    expect(gradesRequiring('zenkutsu-dachi'), {_examId(1)});
    expect(gradesRequiring('kiba-dachi'), {_examId(1)});
    expect(gradesRequiring('kokutsu-dachi'), {_examId(2)});
  });

  test('every evaluable dachi belongs to some grade', () {
    final evaluable = program.catalog.values.where(
      (element) =>
          element.kind == ElementKind.dachi &&
          element.evaluation == EvaluationMode.criteria,
    );
    expect(evaluable, hasLength(9));
    for (final dachi in evaluable) {
      expect(gradesRequiring(dachi.id), isNotEmpty, reason: dachi.id);
      final grade = program.grades.firstWhere(
        (grade) => gradesRequiring(dachi.id).contains(grade.id),
      );
      final requirement = grade.requirements.firstWhere(
        (item) => item.elementId == dachi.id,
      );
      expect(requirement.note, isNotNull, reason: '${dachi.id} states why');
    }
  });

  test('each exam asks for the kata, kumite and kihon lines of the guide', () {
    expect(_expectedExams.keys, program.grades.map((grade) => grade.id));
    for (final entry in _expectedExams.entries) {
      final grade = program.grades.firstWhere((item) => item.id == entry.key);
      List<String> idsOfKind(ElementKind kind) => [
        for (final item in requirementsOfKind(grade, kind)) item.elementId,
      ];
      expect(idsOfKind(ElementKind.kata), entry.value.kata, reason: entry.key);
      expect(
        idsOfKind(ElementKind.kumite),
        entry.value.kumite,
        reason: entry.key,
      );
      expect(
        idsOfKind(ElementKind.kihon),
        hasLength(entry.value.kihon),
        reason: entry.key,
      );
    }
  });

  test('assumed dachi assignments say they must be validated', () {
    for (final id in _assumedDachi) {
      final grade = program.grades.firstWhere(
        (item) => gradesRequiring(id).contains(item.id),
      );
      final note = grade.requirements
          .firstWhere((item) => item.elementId == id)
          .note!;
      expect(note.values['es'], contains('validar'), reason: id);
      expect(note.values['en'], contains('validated'), reason: id);
    }
  });

  test('every non-dachi element is study only', () {
    final others = program.catalog.values.where(
      (element) => element.kind != ElementKind.dachi,
    );
    expect(others, isNotEmpty);
    for (final element in others) {
      expect(element.evaluation, EvaluationMode.none, reason: element.id);
      expect(element.criteria, isEmpty, reason: element.id);
    }
    final kinds = others.map((element) => element.kind).toSet();
    expect(
      kinds,
      containsAll(
        ElementKind.values.where((kind) => kind != ElementKind.dachi),
      ),
    );
  });

  test('every kihon line names its techniques and is used by one exam', () {
    final lines = program.catalog.values.where(
      (element) => element.kind == ElementKind.kihon,
    );
    expect(lines, isNotEmpty);
    for (final line in lines) {
      expect(line.id, matches(RegExp(r'^kihon-examen-\d\d-\d+$')));
      expect(line.components, isNotEmpty, reason: line.id);
      expect(gradesRequiring(line.id), hasLength(1), reason: line.id);
      final examNumber = line.id.split('-')[2];
      expect(gradesRequiring(line.id), {'examen-$examNumber'});
    }
  });

  test('program texts exist in es and en for every element', () {
    _expectBothLanguages(program.name, 'program.name');
    for (final grade in program.grades) {
      _expectBothLanguages(grade.name, '${grade.id}.name');
      for (final requirement in grade.requirements) {
        final note = requirement.note;
        if (note != null) {
          _expectBothLanguages(note, '${grade.id}.${requirement.elementId}');
        }
      }
    }
    for (final element in program.catalog.values) {
      _expectBothLanguages(element.name, '${element.id}.name');
      _expectBothLanguages(element.description, '${element.id}.description');
      for (final (index, text) in element.notChecked.indexed) {
        _expectBothLanguages(text, '${element.id}.notChecked[$index]');
      }
    }
  });

  test('the guide is cited by organization only', () {
    final sources = program.sources.join(' ');
    expect(sources, contains('Liga Distrital de Karate Do de Bogotá'));
    expect(sources, contains('Guía de exámenes para cambio de grado'));
  });
}
