import 'package:app_karate/data/settings/app_settings.dart';
import 'package:app_karate/presentation/screens/program_screen.dart';
import 'package:app_karate/presentation/screens/practice_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/program_fixtures.dart';
import '../../support/screen_harness.dart';

void main() {
  testWidgets('lists grades in order', (tester) async {
    final json = buildProgramJson();
    final grades = json['grades'] as List;
    // Declared after the 10th kyu but numbered before it.
    grades.add({
      'id': '11-kyu',
      'order': 0,
      'name': {'es': '11º kyu'},
      'beltColor': '#FFFFFF',
      'requirements': [
        {'elementId': 'heian-shodan'},
      ],
    });
    final harness = ScreenHarness(programJson: json);
    await harness.pump(tester, const ProgramScreen());

    final first = tester.getTopLeft(find.text('11º kyu')).dy;
    final second = tester.getTopLeft(find.text('10º kyu')).dy;
    expect(first, lessThan(second));
  });

  testWidgets('grade shows requirements with study-only badge for '
      'non-evaluable', (tester) async {
    final harness = ScreenHarness();
    await harness.pump(tester, const ProgramScreen());
    await tester.tap(find.text('10º kyu'));
    await tester.pumpAndSettle();

    expect(find.text('Zenkutsu-dachi'), findsOneWidget);
    expect(find.text('Heian Shodan'), findsOneWidget);
    expect(find.text('Nota'), findsOneWidget);
    // Only the kata is study-only.
    expect(find.text('Solo estudio'), findsOneWidget);
  });

  testWidgets('practice grade starts practice with its evaluable dachi', (
    tester,
  ) async {
    final harness = ScreenHarness();
    await harness.pump(tester, const ProgramScreen());
    await tester.tap(find.text('10º kyu'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Practicar este grado'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      find.text('Ponte de lado a la cámara, cuerpo entero'),
      findsOneWidget,
    );
    expect(find.text('Heian Shodan'), findsNothing);
  });

  testWidgets('practice receives the program default language', (tester) async {
    final json = buildProgramJson()..['defaultLanguage'] = 'en';
    final harness = ScreenHarness(programJson: json);
    await harness.pump(tester, const ProgramScreen());
    await tester.tap(find.text('10º kyu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Practicar este grado'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      tester
          .widget<PracticeScreen>(find.byType(PracticeScreen))
          .defaultLanguage,
      'en',
    );
  });

  testWidgets('choosing a grade saves it as the current one', (tester) async {
    final harness = ScreenHarness();
    await harness.pump(tester, const ProgramScreen());
    await tester.tap(find.text('10º kyu'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Usar como mi grado'));
    await tester.pumpAndSettle();

    expect(harness.settingsRepository.settings.gradeId, '10-kyu');
    expect(find.text('Usar como mi grado'), findsNothing);
    expect(find.text('Es tu grado actual'), findsOneWidget);
  });

  testWidgets('tapping a requirement opens the element detail', (tester) async {
    final harness = ScreenHarness(
      settings: const AppSettings(gradeId: '10-kyu'),
    );
    await harness.pump(tester, const ProgramScreen());
    await tester.tap(find.text('10º kyu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Heian Shodan'));
    await tester.pumpAndSettle();

    expect(find.text('Kata'), findsWidgets);
  });

  testWidgets('shows a message when the program cannot be loaded', (
    tester,
  ) async {
    final harness = ScreenHarness();
    harness.programRepository.program = null;
    await harness.pump(tester, const ProgramScreen());

    expect(find.text('No se pudo cargar el programa.'), findsOneWidget);
  });

  testWidgets('program list meets accessibility guidelines', (tester) async {
    final harness = ScreenHarness();
    await harness.pump(tester, const ProgramScreen());
    await expectAccessible(tester);
  });

  testWidgets('grade screen meets accessibility guidelines', (tester) async {
    final harness = ScreenHarness();
    await harness.pump(tester, const ProgramScreen());
    await tester.tap(find.text('10º kyu'));
    await tester.pumpAndSettle();
    await expectAccessible(tester);
  });
}
