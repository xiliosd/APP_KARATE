import 'package:app_karate/data/settings/app_settings.dart';
import 'package:app_karate/presentation/screens/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/program_fixtures.dart';
import '../../support/screen_harness.dart';

void main() {
  testWidgets('shows current grade and practice button', (tester) async {
    final harness = ScreenHarness(
      settings: const AppSettings(gradeId: '10-kyu'),
    );
    await harness.pump(tester, HomeScreen(onChooseGrade: () {}));

    expect(find.text('10º kyu'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Practicar'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Practicar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Zenkutsu-dachi'), findsOneWidget);
    expect(
      find.text('Ponte de lado a la cámara, cuerpo entero'),
      findsOneWidget,
    );
  });

  testWidgets('without a chosen grade it invites to choose one', (
    tester,
  ) async {
    var chosen = 0;
    final harness = ScreenHarness();
    await harness.pump(tester, HomeScreen(onChooseGrade: () => chosen++));

    expect(find.text('Aún no elegiste tu grado'), findsOneWidget);
    expect(find.text('Practicar'), findsNothing);

    await tester.tap(find.text('Elegir grado'));
    expect(chosen, 1);
  });

  testWidgets('a grade with nothing the camera can judge says so', (
    tester,
  ) async {
    final json = buildProgramJson();
    final grade = (json['grades'] as List).first as Map<String, dynamic>;
    grade['requirements'] = [
      {'elementId': 'heian-shodan'},
    ];
    final harness = ScreenHarness(
      settings: const AppSettings(gradeId: '10-kyu'),
      programJson: json,
    );
    await harness.pump(tester, HomeScreen(onChooseGrade: () {}));

    expect(find.textContaining('no tiene elementos'), findsOneWidget);
    expect(find.text('Practicar'), findsNothing);
  });

  testWidgets('shows a message when the program cannot be loaded', (
    tester,
  ) async {
    final harness = ScreenHarness();
    harness.programRepository.program = null;
    await harness.pump(tester, HomeScreen(onChooseGrade: () {}));

    expect(find.text('No se pudo cargar el programa.'), findsOneWidget);
  });

  testWidgets('meets accessibility guidelines', (tester) async {
    final harness = ScreenHarness(
      settings: const AppSettings(gradeId: '10-kyu'),
    );
    await harness.pump(tester, HomeScreen(onChooseGrade: () {}));
    await expectAccessible(tester);
  });

  testWidgets('invitation meets accessibility guidelines', (tester) async {
    final harness = ScreenHarness();
    await harness.pump(tester, HomeScreen(onChooseGrade: () {}));
    await expectAccessible(tester);
  });
}
