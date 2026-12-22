import 'package:app_karate/data/progress/practice_attempt.dart';
import 'package:app_karate/data/settings/app_settings.dart';
import 'package:app_karate/presentation/screens/element_detail_screen.dart';
import 'package:app_karate/presentation/screens/home_screen.dart';
import 'package:app_karate/presentation/screens/program_screen.dart';
import 'package:app_karate/presentation/screens/progress_screen.dart';
import 'package:app_karate/presentation/screens/settings_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/screen_harness.dart';

/// The screens must not overflow when the user enlarges the text to 200 %.
void main() {
  const scale = 2.0;

  testWidgets('home does not overflow at text scale 2.0', (tester) async {
    final harness = ScreenHarness(
      settings: const AppSettings(gradeId: '10-kyu'),
    );
    await harness.pump(
      tester,
      HomeScreen(onChooseGrade: () {}),
      textScale: scale,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('home without a grade does not overflow at text scale 2.0', (
    tester,
  ) async {
    final harness = ScreenHarness();
    await harness.pump(
      tester,
      HomeScreen(onChooseGrade: () {}),
      textScale: scale,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('program and grade do not overflow at text scale 2.0', (
    tester,
  ) async {
    final harness = ScreenHarness();
    await harness.pump(tester, const ProgramScreen(), textScale: scale);
    await tester.tap(find.text('10º kyu'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('element detail does not overflow at text scale 2.0', (
    tester,
  ) async {
    final harness = ScreenHarness();
    await harness.pump(
      tester,
      ElementDetailScreen(
        element: harness.program.catalog['zenkutsu-dachi']!,
        defaultLanguage: 'es',
      ),
      textScale: scale,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('progress does not overflow at text scale 2.0', (tester) async {
    final harness = ScreenHarness();
    harness.progress.summaryData = {
      'zenkutsu-dachi': const ElementProgress(
        elementId: 'zenkutsu-dachi',
        attemptCount: 12,
        bestRecentScore: 88,
        trend: 6.4,
        mostFrequentFailedCriterionId: 'knee',
      ),
    };
    await harness.pump(tester, const ProgressScreen(), textScale: scale);
    expect(tester.takeException(), isNull);
  });

  testWidgets('settings do not overflow at text scale 2.0', (tester) async {
    final harness = ScreenHarness();
    await harness.pump(tester, const SettingsScreen(), textScale: scale);
    expect(tester.takeException(), isNull);
  });
}
