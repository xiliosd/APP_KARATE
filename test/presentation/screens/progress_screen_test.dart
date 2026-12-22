import 'package:app_karate/data/progress/practice_attempt.dart';
import 'package:app_karate/presentation/screens/progress_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/screen_harness.dart';

ElementProgress _progress({
  double? trend,
  String? failed,
  int best = 88,
  int attempts = 12,
}) {
  return ElementProgress(
    elementId: 'zenkutsu-dachi',
    attemptCount: attempts,
    bestRecentScore: best,
    trend: trend,
    mostFrequentFailedCriterionId: failed,
  );
}

void main() {
  testWidgets(
    'shows best score, trend arrow with text and recurring error per element',
    (tester) async {
      final harness = ScreenHarness();
      harness.progress.summaryData = {
        'zenkutsu-dachi': _progress(trend: 6.4, failed: 'knee'),
      };
      await harness.pump(tester, const ProgressScreen());

      expect(find.text('Zenkutsu-dachi'), findsOneWidget);
      expect(find.textContaining('88/100'), findsOneWidget);
      expect(find.byIcon(Icons.trending_up), findsOneWidget);
      expect(find.text('Mejorando: +6'), findsOneWidget);
      expect(find.text('Error frecuente: Etiqueta'), findsOneWidget);
    },
  );

  testWidgets('trend down and steady are shown with arrow and text', (
    tester,
  ) async {
    final harness = ScreenHarness();
    harness.progress.summaryData = {'zenkutsu-dachi': _progress(trend: -8)};
    await harness.pump(tester, const ProgressScreen());
    expect(find.byIcon(Icons.trending_down), findsOneWidget);
    expect(find.text('Bajando: -8'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    harness.progress.summaryData = {'zenkutsu-dachi': _progress(trend: 1.2)};
    await harness.pump(tester, const ProgressScreen());
    expect(find.byIcon(Icons.trending_flat), findsOneWidget);
    expect(find.text('Estable'), findsOneWidget);
  });

  testWidgets('without enough attempts there is no trend yet', (tester) async {
    final harness = ScreenHarness();
    harness.progress.summaryData = {'zenkutsu-dachi': _progress()};
    await harness.pump(tester, const ProgressScreen());

    expect(find.textContaining('Sin tendencia'), findsOneWidget);
    expect(find.textContaining('Error frecuente'), findsNothing);
  });

  testWidgets('an unknown criterion id is not shown as raw text', (
    tester,
  ) async {
    final harness = ScreenHarness();
    harness.progress.summaryData = {
      'zenkutsu-dachi': _progress(trend: 0, failed: 'removed-criterion'),
    };
    await harness.pump(tester, const ProgressScreen());

    expect(find.textContaining('removed-criterion'), findsNothing);
  });

  testWidgets('elements no longer in the program are skipped', (tester) async {
    final harness = ScreenHarness();
    harness.progress.summaryData = {
      'gone': const ElementProgress(
        elementId: 'gone',
        attemptCount: 3,
        bestRecentScore: 50,
      ),
    };
    await harness.pump(tester, const ProgressScreen());

    expect(
      find.text(
        'Todavía no has practicado. Tus resultados aparecerán '
        'aquí.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('empty history shows an invitation', (tester) async {
    final harness = ScreenHarness();
    await harness.pump(tester, const ProgressScreen());

    expect(find.textContaining('Todavía no has practicado'), findsOneWidget);
  });

  testWidgets('recurring error label follows the language', (tester) async {
    final harness = ScreenHarness();
    harness.progress.summaryData = {
      'zenkutsu-dachi': _progress(trend: 6.4, failed: 'knee'),
    };
    await harness.pump(tester, const ProgressScreen(), locale: 'en');

    expect(find.text('Recurring error: Label'), findsOneWidget);
    expect(find.text('Improving: +6'), findsOneWidget);
  });

  testWidgets('meets accessibility guidelines', (tester) async {
    final harness = ScreenHarness();
    harness.progress.summaryData = {
      'zenkutsu-dachi': _progress(trend: 6.4, failed: 'knee'),
    };
    await harness.pump(tester, const ProgressScreen());
    await expectAccessible(tester);
  });

  testWidgets('empty state meets accessibility guidelines', (tester) async {
    final harness = ScreenHarness();
    await harness.pump(tester, const ProgressScreen());
    await expectAccessible(tester);
  });
}
