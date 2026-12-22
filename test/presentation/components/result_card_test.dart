import 'dart:typed_data';

import 'package:app_karate/application/practice_session_controller.dart';
import 'package:app_karate/domain/evaluation/evaluation_result.dart';
import 'package:app_karate/domain/evaluation/body_geometry.dart';
import 'package:app_karate/domain/evaluation/posture_evaluator.dart';
import 'package:app_karate/domain/evaluation/strictness.dart';
import 'package:app_karate/domain/pose/landmark_type.dart';
import 'package:app_karate/domain/pose/pose_frame.dart';
import 'package:app_karate/domain/program/body_point.dart';
import 'package:app_karate/domain/program/element.dart';
import 'package:app_karate/domain/program/localized_text.dart';
import 'package:app_karate/l10n/app_localizations.dart';
import 'package:app_karate/presentation/components/result_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/stance_elements.dart';
import '../../support/synthetic_pose.dart';

RepetitionOutcome _evaluatedOutcome({
  Deviation frontDeviation = Deviation.low,
  bool failingFirstInProgram = true,
  Uint8List? photo,
  bool saved = true,
}) {
  final element = zenkutsuElement;
  return RepetitionOutcome(
    element: element,
    result: Evaluated(
      score: 72,
      results: failingFirstInProgram
          ? [
              CriterionResult(
                criterion: element.criteria[0],
                measured: 100,
                score: 0.4,
                deviation: frontDeviation,
              ),
              CriterionResult(
                criterion: element.criteria[1],
                measured: 175,
                score: 1,
                deviation: Deviation.none,
              ),
            ]
          // The engine lists the failing criterion first even when the
          // program lists it second.
          : [
              CriterionResult(
                criterion: element.criteria[1],
                measured: 150,
                score: 0.3,
                deviation: Deviation.high,
              ),
              CriterionResult(
                criterion: element.criteria[0],
                measured: 120,
                score: 1,
                deviation: Deviation.none,
              ),
            ],
      representativeFrameIndex: 0,
      notChecked: const [
        LocalizedText({'es': 'Peso en la pierna delantera'}),
      ],
      facing: Facing.right,
    ),
    frame: sideFrame(0),
    photo: photo,
    saved: saved,
  );
}

Widget _host(Widget child, {String locale = 'es', double textScale = 1}) {
  return MaterialApp(
    locale: Locale(locale),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, app) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: app!,
    ),
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
}

ResultCard _card(RepetitionOutcome outcome, {VoidCallback? onRepeat}) {
  return ResultCard(
    outcome: outcome,
    languageCode: 'es',
    defaultLanguage: 'es',
    onRepeat: onRepeat,
  );
}

Evaluated _failing(
  KarateElement element,
  int index, {
  Facing facing = Facing.right,
}) {
  return Evaluated(
    score: 50,
    results: [
      for (var i = 0; i < element.criteria.length; i++)
        CriterionResult(
          criterion: element.criteria[i],
          measured: 100,
          score: i == index ? 0.3 : 1,
          deviation: i == index ? Deviation.low : Deviation.none,
        ),
    ],
    representativeFrameIndex: 0,
    notChecked: const [],
    facing: facing,
  );
}

void main() {
  for (final facing in Facing.values) {
    test('front knee failure highlights only the leading leg ($facing)', () {
      final frame = buildSideStance(
        frontKneeAngle: 100,
        backKneeAngle: 175,
        stanceLengthInShoulderWidths: 2.5,
        facing: facing,
        frontLeg: BodySide.right,
      );

      final highlighted = highlightedLandmarks(
        _failing(zenkutsuElement, 0, facing: facing),
        frame,
      );

      // The right leg leads; the left (back) leg stays out of the set.
      expect(highlighted, {LandmarkType.rightKnee});
      expect(highlighted, isNot(contains(LandmarkType.leftKnee)));
      expect(highlighted, isNot(contains(LandmarkType.leftAnkle)));
    });
  }

  test('back knee failure highlights only the trailing leg', () {
    final frame = buildSideStance(
      frontKneeAngle: 100,
      backKneeAngle: 175,
      stanceLengthInShoulderWidths: 2.5,
      frontLeg: BodySide.right,
    );

    expect(highlightedLandmarks(_failing(zenkutsuElement, 1), frame), {
      LandmarkType.leftKnee,
    });
  });

  test('one-sided kiba knee failure highlights only that knee', () {
    // Straighten the left knee only: the right one stays at the target.
    PoseFrame withStraightLeftKnee(int timestampMs) {
      final frame = frontFrame(timestampMs);
      final hip = frame.landmarks[LandmarkType.leftHip]!;
      final ankle = frame.landmarks[LandmarkType.leftAnkle]!;
      return editFrame(
        frame,
        moved: {
          LandmarkType.leftKnee: (
            x: (hip.x + ankle.x) / 2,
            y: (hip.y + ankle.y) / 2,
          ),
        },
      );
    }

    final frames = [for (var i = 0; i < 30; i++) withStraightLeftKnee(i * 33)];
    final result = const PostureEvaluator().evaluate(
      frames,
      kibaElement,
      Strictness.normal,
    ) as Evaluated;
    final frame = frames[result.representativeFrameIndex];

    expect(result.results.single.side, BodySide.left);
    expect(highlightedLandmarks(result, frame), {LandmarkType.leftKnee});
  });

  test('highlight uses the facing the engine judged, not the frame', () {
    // The frame alone looks like facing left with the right leg in front;
    // the engine judged it facing right, where the left leg leads.
    final frame = buildSideStance(
      frontKneeAngle: 100,
      backKneeAngle: 175,
      stanceLengthInShoulderWidths: 2.5,
      facing: Facing.left,
      frontLeg: BodySide.right,
    );
    expect(detectFacing(frame), Facing.left);

    expect(highlightedLandmarks(_failing(zenkutsuElement, 0), frame), {
      LandmarkType.leftKnee,
    });
  });

  testWidgets('shows japanese name, score and corrections in order', (
    tester,
  ) async {
    await tester.pumpWidget(_host(_card(_evaluatedOutcome())));

    expect(find.text('Zenkutsu-dachi'), findsOneWidget);
    expect(find.text('72/100'), findsOneWidget);
    final correction = tester.getTopLeft(find.text('Abre la rodilla'));
    final passed = tester.getTopLeft(find.text('Rodilla back-knee'));
    expect(correction.dy, lessThan(passed.dy));
  });

  testWidgets('corrections follow the engine order, not the program order', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(_card(_evaluatedOutcome(failingFirstInProgram: false))),
    );

    final correction = tester.getTopLeft(find.text('Dobla la rodilla'));
    final passed = tester.getTopLeft(find.text('Rodilla front-knee'));
    expect(correction.dy, lessThan(passed.dy));
  });

  testWidgets('high deviation shows the correctionWhenHigh text', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(_card(_evaluatedOutcome(frontDeviation: Deviation.high))),
    );

    expect(find.text('Dobla la rodilla'), findsOneWidget);
    expect(find.text('Abre la rodilla'), findsNothing);
  });

  testWidgets('corrections resolve to the requested language', (tester) async {
    await tester.pumpWidget(
      _host(
        ResultCard(
          outcome: _evaluatedOutcome(),
          languageCode: 'en',
          defaultLanguage: 'es',
        ),
        locale: 'en',
      ),
    );

    expect(find.text('Open the knee'), findsOneWidget);
  });

  testWidgets('passed criteria shown with check', (tester) async {
    await tester.pumpWidget(_host(_card(_evaluatedOutcome())));

    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(find.byIcon(Icons.warning_amber), findsOneWidget);
    expect(find.text('Rodilla back-knee'), findsOneWidget);
  });

  testWidgets('not checked items listed', (tester) async {
    await tester.pumpWidget(_host(_card(_evaluatedOutcome())));

    expect(find.text('Lo que la cámara no puede comprobar'), findsOneWidget);
    expect(find.text('Peso en la pierna delantera'), findsOneWidget);
  });

  testWidgets('not evaluable shows reason text and no score', (tester) async {
    final outcome = RepetitionOutcome(
      element: zenkutsuElement,
      result: const NotEvaluable(
        NotEvaluableReason.bodyNotVisible,
        missingJoints: [BodyJoint.ankle],
      ),
    );
    await tester.pumpWidget(_host(_card(outcome)));

    expect(find.textContaining('No se ven tus pies'), findsOneWidget);
    expect(find.textContaining('/100'), findsNothing);
  });

  testWidgets('body not visible without joints shows generic text', (
    tester,
  ) async {
    final outcome = RepetitionOutcome(
      element: zenkutsuElement,
      result: const NotEvaluable(NotEvaluableReason.bodyNotVisible),
    );
    await tester.pumpWidget(_host(_card(outcome)));

    expect(find.textContaining('No se ve bien tu cuerpo'), findsOneWidget);
  });

  testWidgets('every not evaluable reason has its own text', (tester) async {
    final texts = <String>{};
    for (final reason in [
      NotEvaluableReason.wrongView,
      NotEvaluableReason.tooFewFrames,
      NotEvaluableReason.notEvaluableElement,
    ]) {
      await tester.pumpWidget(
        _host(
          _card(
            RepetitionOutcome(
              element: zenkutsuElement,
              result: NotEvaluable(reason),
            ),
          ),
        ),
      );
      final found = tester
          .widgetList<Text>(find.byType(Text))
          .map((text) => text.data ?? '')
          .where((data) => data.length > 30);
      expect(found, hasLength(1));
      texts.add(found.single);
    }
    expect(texts, hasLength(3));
  });

  testWidgets('photo has semantics label describing score', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(_card(_evaluatedOutcome(photo: Uint8List.fromList([1, 2, 3])))),
    );

    expect(
      find.bySemanticsLabel(
        'Foto de Zenkutsu-dachi con el esqueleto detectado. '
        'Puntuación: 72 de 100',
      ),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('repeat button calls onRepeat', (tester) async {
    var repeated = 0;
    await tester.pumpWidget(
      _host(_card(_evaluatedOutcome(), onRepeat: () => repeated++)),
    );

    await tester.tap(find.text('Repetir'));

    expect(repeated, 1);
  });

  testWidgets('no repeat button without onRepeat', (tester) async {
    await tester.pumpWidget(_host(_card(_evaluatedOutcome())));

    expect(find.text('Repetir'), findsNothing);
  });

  testWidgets('says when the attempt was not saved', (tester) async {
    await tester.pumpWidget(_host(_card(_evaluatedOutcome(saved: false))));

    expect(find.textContaining('no se guardó'), findsOneWidget);
  });

  testWidgets('no overflow at textScaler 2.0', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _host(
        _card(
          _evaluatedOutcome(photo: Uint8List.fromList([1, 2, 3])),
          onRepeat: () {},
        ),
        textScale: 2,
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
