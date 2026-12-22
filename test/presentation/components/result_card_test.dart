import 'dart:typed_data';

import 'package:app_karate/application/practice_session_controller.dart';
import 'package:app_karate/domain/evaluation/evaluation_result.dart';
import 'package:app_karate/domain/program/body_point.dart';
import 'package:app_karate/domain/program/localized_text.dart';
import 'package:app_karate/l10n/app_localizations.dart';
import 'package:app_karate/presentation/components/result_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/stance_elements.dart';

RepetitionOutcome _evaluatedOutcome({
  Deviation frontDeviation = Deviation.low,
  Uint8List? photo,
  bool saved = true,
}) {
  final element = zenkutsuElement;
  return RepetitionOutcome(
    element: element,
    result: Evaluated(
      score: 72,
      results: [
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
      ],
      representativeFrameIndex: 0,
      notChecked: const [
        LocalizedText({'es': 'Peso en la pierna delantera'}),
      ],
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

void main() {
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
