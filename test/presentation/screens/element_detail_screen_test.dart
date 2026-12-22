import 'package:app_karate/presentation/screens/element_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/screen_harness.dart';

void main() {
  testWidgets('shows description, camera view and not checked list', (
    tester,
  ) async {
    final harness = ScreenHarness();
    final element = harness.program.catalog['zenkutsu-dachi']!;
    await harness.pump(
      tester,
      ElementDetailScreen(element: element, defaultLanguage: 'es'),
    );

    expect(find.text('Zenkutsu-dachi'), findsWidgets);
    expect(find.text('Posición adelantada'), findsOneWidget);
    expect(find.text('Descripción'), findsOneWidget);
    expect(find.textContaining('Lateral'), findsOneWidget);
    expect(find.text('Lo que la cámara no puede comprobar'), findsOneWidget);
    expect(find.text('Peso'), findsOneWidget);
  });

  testWidgets('practice button only for evaluable elements', (tester) async {
    final harness = ScreenHarness();
    final element = harness.program.catalog['zenkutsu-dachi']!;
    await harness.pump(
      tester,
      ElementDetailScreen(element: element, defaultLanguage: 'es'),
    );
    expect(find.widgetWithText(FilledButton, 'Practicar'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Practicar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.text('Ponte de lado a la cámara, cuerpo entero'),
      findsOneWidget,
    );
  });

  testWidgets('study-only element has no practice button', (tester) async {
    final harness = ScreenHarness();
    final element = harness.program.catalog['heian-shodan']!;
    await harness.pump(
      tester,
      ElementDetailScreen(element: element, defaultLanguage: 'es'),
    );

    expect(find.text('Practicar'), findsNothing);
    expect(find.textContaining('solo de estudio'), findsOneWidget);
    expect(find.textContaining('Vista de la cámara'), findsNothing);
  });

  testWidgets('uses the default language when a translation is missing', (
    tester,
  ) async {
    final harness = ScreenHarness();
    final element = harness.program.catalog['zenkutsu-dachi']!;
    await harness.pump(
      tester,
      ElementDetailScreen(element: element, defaultLanguage: 'es'),
      locale: 'en',
    );

    // The fixture's description has no English text.
    expect(find.text('Descripción'), findsOneWidget);
    expect(find.text('Front stance'), findsOneWidget);
  });

  testWidgets('meets accessibility guidelines', (tester) async {
    final harness = ScreenHarness();
    final element = harness.program.catalog['zenkutsu-dachi']!;
    await harness.pump(
      tester,
      ElementDetailScreen(element: element, defaultLanguage: 'es'),
    );
    await expectAccessible(tester);
  });

  testWidgets('study-only detail meets accessibility guidelines', (
    tester,
  ) async {
    final harness = ScreenHarness();
    final element = harness.program.catalog['heian-shodan']!;
    await harness.pump(
      tester,
      ElementDetailScreen(element: element, defaultLanguage: 'es'),
    );
    await expectAccessible(tester);
  });
}
