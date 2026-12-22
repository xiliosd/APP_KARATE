import 'package:flutter/material.dart';

import '../../domain/program/program.dart';
import '../../l10n/app_localizations.dart';
import '../components/belt_swatch.dart';
import '../components/program_loader.dart';
import '../navigation.dart';
import '../settings_scope.dart';

/// First tab: the practitioner's grade and a way into practice.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onChooseGrade});

  /// Called when there is no grade yet and the practitioner wants to pick one.
  final VoidCallback onChooseGrade;

  @override
  Widget build(BuildContext context) {
    // No app bar: the body's heading (name and tagline) is the page title,
    // so the name is not shown twice.
    return Scaffold(
      body: SafeArea(
        child: ProgramLoader(
          builder: (context, program) =>
              _HomeBody(program: program, onChooseGrade: onChooseGrade),
        ),
      ),
    );
  }
}

/// The app's name as the page heading, with its tagline right under it.
class _AppHeading extends StatelessWidget {
  const _AppHeading();

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Its own node: otherwise the tagline would be read as part of
          // the heading.
          Semantics(
            container: true,
            header: true,
            child: Text(strings.appTitle, style: theme.textTheme.headlineLarge),
          ),
          const SizedBox(height: 4),
          Text(
            strings.appTagline,
            style: theme.textTheme.titleMedium?.copyWith(
              fontStyle: FontStyle.italic,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeBody extends StatelessWidget {
  const _HomeBody({required this.program, required this.onChooseGrade});

  final Program program;
  final VoidCallback onChooseGrade;

  static const double _buttonHeight = 56;

  Grade? _currentGrade(String? gradeId) {
    for (final grade in program.grades) {
      if (grade.id == gradeId) {
        return grade;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final grade = _currentGrade(SettingsScope.of(context).gradeId);
    if (grade == null) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const _AppHeading(),
          Semantics(
            header: true,
            child: Text(
              strings.homeNoGradeTitle,
              style: theme.textTheme.headlineSmall,
            ),
          ),
          const SizedBox(height: 8),
          Text(strings.homeNoGradeBody, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 24),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(48, _buttonHeight),
            ),
            onPressed: onChooseGrade,
            child: Text(strings.homeChooseGrade),
          ),
        ],
      );
    }
    final queue = program.practicableElements(grade);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const _AppHeading(),
        Text(strings.homeCurrentGrade, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Row(
          children: [
            BeltSwatch(beltColor: grade.beltColor),
            const SizedBox(width: 12),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  grade.name.resolve(languageCode, program.defaultLanguage),
                  style: theme.textTheme.headlineMedium,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        if (queue.isEmpty)
          Text(strings.homeNothingToPractice, style: theme.textTheme.bodyLarge)
        else
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size(48, _buttonHeight),
            ),
            onPressed: () => openPractice(
              context,
              queue: queue,
              defaultLanguage: program.defaultLanguage,
            ),
            icon: const Icon(Icons.play_arrow),
            label: Text(strings.homePractice),
          ),
      ],
    );
  }
}
