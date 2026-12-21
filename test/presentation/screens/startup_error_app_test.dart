import 'package:app_karate/presentation/screens/startup_error_app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows generic message in english', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);

    await tester.pumpWidget(const StartupErrorApp());

    expect(find.text('The app could not start'), findsOneWidget);
    expect(find.textContaining('reinstall'), findsOneWidget);
  });

  testWidgets('shows message in spanish and survives text scale 2.0', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const [Locale('es')];
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(const StartupErrorApp());

    expect(find.text('No se pudo iniciar la aplicación'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
