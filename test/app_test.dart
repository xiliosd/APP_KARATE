import 'package:app_karate/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('app shows bottom navigation in Spanish', (tester) async {
    await tester.pumpWidget(const KarateApp(locale: Locale('es')));
    await tester.pumpAndSettle();

    expect(find.text('Inicio'), findsWidgets);
    expect(find.text('Programa'), findsOneWidget);
    expect(find.text('Progreso'), findsOneWidget);
    expect(find.text('Ajustes'), findsOneWidget);
  });

  testWidgets('app shows bottom navigation in English', (tester) async {
    await tester.pumpWidget(const KarateApp(locale: Locale('en')));
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsWidgets);
    expect(find.text('Syllabus'), findsOneWidget);
  });
}
