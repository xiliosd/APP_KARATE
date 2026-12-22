import 'package:app_karate/app.dart';
import 'package:app_karate/data/settings/app_settings.dart';
import 'package:app_karate/dependencies_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/screen_harness.dart';

Future<ScreenHarness> _pumpApp(
  WidgetTester tester, {
  AppSettings settings = const AppSettings(),
}) async {
  final harness = ScreenHarness(settings: settings);
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    DependenciesScope(
      dependencies: harness.dependencies,
      child: const KarateApp(),
    ),
  );
  await tester.pumpAndSettle();
  return harness;
}

void main() {
  testWidgets('app shows bottom navigation in Spanish', (tester) async {
    await _pumpApp(tester, settings: const AppSettings(languageCode: 'es'));

    expect(find.text('Inicio'), findsWidgets);
    expect(find.text('Programa'), findsOneWidget);
    expect(find.text('Progreso'), findsOneWidget);
    expect(find.text('Ajustes'), findsOneWidget);
  });

  testWidgets('app shows bottom navigation in English', (tester) async {
    await _pumpApp(tester, settings: const AppSettings(languageCode: 'en'));

    expect(find.text('Home'), findsWidgets);
    expect(find.text('Syllabus'), findsOneWidget);
  });

  testWidgets('unsupported device locale falls back to Spanish', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const [Locale('fr')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);

    await _pumpApp(tester);

    expect(find.text('Inicio'), findsWidgets);
    expect(find.text('Home'), findsNothing);
  });

  testWidgets('without a chosen language the phone language is used', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);

    await _pumpApp(tester);

    expect(find.text('Home'), findsWidgets);
  });

  testWidgets('choosing a grade from home leads to the program tab', (
    tester,
  ) async {
    await _pumpApp(tester, settings: const AppSettings(languageCode: 'es'));

    await tester.tap(find.text('Elegir grado'));
    await tester.pumpAndSettle();

    expect(find.text('10º kyu'), findsOneWidget);
  });

  testWidgets('progress tab shows the empty history', (tester) async {
    await _pumpApp(tester, settings: const AppSettings(languageCode: 'es'));

    await tester.tap(find.text('Progreso'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Todavía no has practicado'), findsOneWidget);
  });
}
