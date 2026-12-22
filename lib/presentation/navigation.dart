import 'package:flutter/material.dart';

import '../domain/program/element.dart';
import 'screens/practice_screen.dart';

/// Opens a practice session over [queue]; [defaultLanguage] is the program's.
Future<void> openPractice(
  BuildContext context, {
  required List<KarateElement> queue,
  required String defaultLanguage,
}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) =>
          PracticeScreen(queue: queue, defaultLanguage: defaultLanguage),
    ),
  );
}
