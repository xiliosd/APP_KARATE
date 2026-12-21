import 'package:app_karate/domain/program/body_point.dart';
import 'package:app_karate/domain/program/element.dart';
import 'package:app_karate/domain/program/metric.dart';
import 'package:app_karate/domain/program/program.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/program_fixtures.dart';

void main() {
  test('minimal program json parses with expected values', () {
    final program = Program.fromJson(buildProgramJson());

    expect(program.id, 'liga-bogota');
    expect(program.defaultLanguage, 'es');
    expect(program.name.values['en'], 'Program');
    expect(program.sources, ['fuente']);
    expect(program.grades.single.order, 1);
    expect(program.grades.single.beltColor, '#FFFFFF');
    final requirements = program.grades.single.requirements;
    expect(requirements.length, 2);
    expect(requirements[0].note!.values['es'], 'Nota');
    expect(requirements[1].note, isNull);

    final dachi = program.catalog['zenkutsu-dachi']!;
    expect(dachi.kind, ElementKind.dachi);
    expect(dachi.cameraView, CameraView.side);
    expect(dachi.evaluation, EvaluationMode.criteria);
    expect(dachi.notChecked.single.values['es'], 'Peso');
    expect(dachi.sources, ['libro']);
    expect(dachi.criteria.length, 3);

    final angle = dachi.criteria[0].metric as JointAngleMetric;
    expect(angle.vertex.side, BodySide.front);
    expect(angle.vertex.joint, BodyJoint.knee);
    expect(dachi.criteria[0].target, 100.0);
    expect(dachi.criteria[0].tolerance, 10.0);
    expect(dachi.criteria[0].weight, 2.0);
    expect(dachi.criteria[0].correctionWhenHigh.values['es'], 'Menos');

    final tilt = dachi.criteria[1].metric as SegmentTiltMetric;
    expect(tilt.from.side, BodySide.mid);
    expect(tilt.to.joint, BodyJoint.nose);

    final offset = dachi.criteria[2].metric as NormalizedOffsetMetric;
    expect(offset.axis, OffsetAxis.horizontal);
    expect(offset.b.side, BodySide.back);
    expect(offset.referenceTo.joint, BodyJoint.ankle);

    final kata = program.catalog['heian-shodan']!;
    expect(kata.kind, ElementKind.kata);
    expect(kata.evaluation, EvaluationMode.none);
    expect(kata.cameraView, isNull);
    expect(kata.components, ['zenkutsu-dachi']);
    expect(kata.criteria, isEmpty);
  });

  test('metric requiredPoints lists every referenced point', () {
    final program = Program.fromJson(buildProgramJson());
    final metrics = program.catalog['zenkutsu-dachi']!.criteria.map(
      (c) => c.metric,
    );

    expect(metrics.map((m) => m.requiredPoints.length), [3, 2, 4]);
  });

  test(
    'missing criteria target throws ProgramFormatException mentioning path',
    () {
      final json = buildProgramJson();
      final criteria =
          (json['catalog'] as Map)['zenkutsu-dachi']['criteria'] as List;
      (criteria[0] as Map).remove('target');

      expect(
        () => Program.fromJson(json),
        throwsA(
          isA<ProgramFormatException>().having(
            (e) => e.message,
            'message',
            contains('catalog.zenkutsu-dachi.criteria[0].target'),
          ),
        ),
      );
    },
  );

  test('wrong field type throws mentioning path', () {
    final json = buildProgramJson();
    json['version'] = 3;

    expect(
      () => Program.fromJson(json),
      throwsA(
        isA<ProgramFormatException>().having(
          (e) => e.message,
          'message',
          contains('version'),
        ),
      ),
    );
  });

  test('unknown enum value throws mentioning path', () {
    final json = buildProgramJson();
    ((json['catalog'] as Map)['heian-shodan'] as Map)['kind'] = 'dance';

    expect(
      () => Program.fromJson(json),
      throwsA(
        isA<ProgramFormatException>().having(
          (e) => e.message,
          'message',
          contains('catalog.heian-shodan.kind'),
        ),
      ),
    );
  });

  test('unknown metric type throws mentioning path', () {
    final json = buildProgramJson();
    final criteria =
        (json['catalog'] as Map)['zenkutsu-dachi']['criteria'] as List;
    ((criteria[1] as Map)['metric'] as Map)['type'] = 'magic';

    expect(
      () => Program.fromJson(json),
      throwsA(
        isA<ProgramFormatException>().having(
          (e) => e.message,
          'message',
          contains('catalog.zenkutsu-dachi.criteria[1].metric.type'),
        ),
      ),
    );
  });

  test('invalid body point in metric throws mentioning path', () {
    final json = buildProgramJson();
    final criteria =
        (json['catalog'] as Map)['zenkutsu-dachi']['criteria'] as List;
    ((criteria[0] as Map)['metric'] as Map)['vertex'] = 'front.elbowz';

    expect(
      () => Program.fromJson(json),
      throwsA(
        isA<ProgramFormatException>().having(
          (e) => e.message,
          'message',
          contains('catalog.zenkutsu-dachi.criteria[0].metric.vertex'),
        ),
      ),
    );
  });

  test('body point parse accepts side.joint and bare nose', () {
    final knee = BodyPoint.parse('back.knee');
    final nose = BodyPoint.parse('nose');

    expect(knee.side, BodySide.back);
    expect(knee.joint, BodyJoint.knee);
    expect(nose.side, BodySide.mid);
    expect(nose.joint, BodyJoint.nose);
    expect(
      BodyPoint.parse('each.ankle'),
      const BodyPoint(BodySide.each, BodyJoint.ankle),
    );
  });

  test('body point parse rejects unknown joint', () {
    expect(
      () => BodyPoint.parse('front.elbowz'),
      throwsA(isA<ProgramFormatException>()),
    );
  });

  test('body point parse rejects unknown side and bad shape', () {
    expect(
      () => BodyPoint.parse('top.knee'),
      throwsA(isA<ProgramFormatException>()),
    );
    expect(
      () => BodyPoint.parse('knee'),
      throwsA(isA<ProgramFormatException>()),
    );
    expect(
      () => BodyPoint.parse('a.b.c'),
      throwsA(isA<ProgramFormatException>()),
    );
  });
}
