import 'package:flutter/material.dart';

import '../../domain/program/element.dart';
import '../../domain/program/program.dart';
import '../../l10n/app_localizations.dart';
import '../components/belt_swatch.dart';
import '../components/program_loader.dart';
import '../navigation.dart';
import '../settings_scope.dart';
import 'element_detail_screen.dart';

/// Second tab: the grades of the program, in order.
class ProgramScreen extends StatelessWidget {
  const ProgramScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.programTitle)),
      body: SafeArea(
        child: ProgramLoader(
          builder: (context, program) {
            final languageCode = Localizations.localeOf(context).languageCode;
            final grades = [...program.grades]
              ..sort((a, b) => a.order.compareTo(b.order));
            final currentId = SettingsScope.of(context).gradeId;
            return ListView(
              children: [
                for (final grade in grades)
                  ListTile(
                    leading: BeltSwatch(beltColor: grade.beltColor),
                    title: Text(
                      grade.name.resolve(languageCode, program.defaultLanguage),
                    ),
                    subtitle: Text(
                      strings.programElementCount(grade.requirements.length),
                    ),
                    trailing: grade.id == currentId
                        ? Icon(
                            Icons.check_circle,
                            semanticLabel: strings.programCurrentGrade,
                          )
                        : const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (context) =>
                            GradeScreen(program: program, grade: grade),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The requirements of one grade, with a way to practice them all.
class GradeScreen extends StatelessWidget {
  const GradeScreen({super.key, required this.program, required this.grade});

  final Program program;
  final Grade grade;

  static const double _buttonHeight = 56;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final defaultLanguage = program.defaultLanguage;
    final controller = SettingsScope.controllerOf(context);
    final isCurrent = controller.settings.gradeId == grade.id;
    final queue = program.practicableElements(grade);
    return Scaffold(
      appBar: AppBar(
        title: Text(grade.name.resolve(languageCode, defaultLanguage)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (queue.isNotEmpty)
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(48, _buttonHeight),
                      ),
                      onPressed: () => openPractice(
                        context,
                        queue: queue,
                        defaultLanguage: defaultLanguage,
                      ),
                      icon: const Icon(Icons.play_arrow),
                      label: Text(strings.programPracticeGrade),
                    ),
                  const SizedBox(height: 8),
                  if (isCurrent)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const ExcludeSemantics(child: Icon(Icons.check_circle)),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            strings.programCurrentGrade,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                      ],
                    )
                  else
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, _buttonHeight),
                      ),
                      onPressed: () => controller.update(
                        controller.settings.copyWith(gradeId: grade.id),
                      ),
                      child: Text(strings.programChooseGrade),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            for (final requirement in grade.requirements)
              _RequirementTile(
                program: program,
                requirement: requirement,
                languageCode: languageCode,
              ),
          ],
        ),
      ),
    );
  }
}

class _RequirementTile extends StatelessWidget {
  const _RequirementTile({
    required this.program,
    required this.requirement,
    required this.languageCode,
  });

  final Program program;
  final Requirement requirement;
  final String languageCode;

  @override
  Widget build(BuildContext context) {
    final element = program.catalog[requirement.elementId];
    if (element == null) {
      return const SizedBox.shrink();
    }
    final strings = AppLocalizations.of(context);
    final defaultLanguage = program.defaultLanguage;
    final translated = element.name.resolve(languageCode, defaultLanguage);
    final note = requirement.note?.resolve(languageCode, defaultLanguage);
    final subtitle = [
      if (translated != element.japaneseName) translated,
      if (note != null && note.isNotEmpty) note,
    ];
    final studyOnly = element.evaluation != EvaluationMode.criteria;
    // The badge sits in the subtitle: as a trailing widget it would take the
    // whole row at large text sizes.
    return ListTile(
      title: Text(element.japaneseName),
      subtitle: subtitle.isEmpty && !studyOnly
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final line in subtitle) Text(line),
                if (studyOnly) Chip(label: Text(strings.programStudyOnly)),
              ],
            ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => ElementDetailScreen(
            element: element,
            defaultLanguage: defaultLanguage,
          ),
        ),
      ),
    );
  }
}
