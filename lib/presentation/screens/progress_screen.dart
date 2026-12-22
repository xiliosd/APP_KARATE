import 'package:flutter/material.dart';

import '../../data/progress/practice_attempt.dart';
import '../../dependencies_scope.dart';
import '../../domain/program/element.dart';
import '../../l10n/app_localizations.dart';
import '../components/program_loader.dart';

/// Points of difference below which the trend counts as steady.
const double _steadyTrendPoints = 2;

/// Third tab: best score, trend and recurring error per practiced element.
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  Future<Map<String, ElementProgress>>? _summary;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _summary ??= DependenciesScope.of(context).progressRepository.summary();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.progressTitle)),
      body: SafeArea(
        child: ProgramLoader(
          builder: (context, program) => FutureBuilder(
            future: _summary,
            builder: (context, snapshot) {
              final summary = snapshot.data;
              if (summary == null && !snapshot.hasError) {
                return const Center(child: CircularProgressIndicator());
              }
              // Elements removed from the program have nothing to show.
              final entries = [
                for (final element in program.catalog.values)
                  if (summary?[element.id] != null)
                    (element: element, progress: summary![element.id]!),
              ];
              if (entries.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      strings.progressEmpty,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                );
              }
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  for (final entry in entries)
                    _ProgressCard(
                      element: entry.element,
                      progress: entry.progress,
                      defaultLanguage: program.defaultLanguage,
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.element,
    required this.progress,
    required this.defaultLanguage,
  });

  final KarateElement element;
  final ElementProgress progress;
  final String defaultLanguage;

  /// The label of the criterion, or null when the program no longer has it
  /// (a raw id is never shown).
  String? _recurringErrorLabel(String languageCode) {
    final id = progress.mostFrequentFailedCriterionId;
    for (final criterion in element.criteria) {
      if (criterion.id == id) {
        return criterion.label.resolve(languageCode, defaultLanguage);
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final errorLabel = _recurringErrorLabel(languageCode);
    final translated = element.name.resolve(languageCode, defaultLanguage);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                element.japaneseName,
                style: theme.textTheme.titleLarge,
              ),
            ),
            if (translated != element.japaneseName)
              Text(translated, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 8),
            Text(
              strings.progressBest(progress.bestRecentScore),
              style: theme.textTheme.bodyLarge,
            ),
            Text(
              strings.progressAttempts(progress.attemptCount),
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            _TrendRow(trend: progress.trend),
            if (errorLabel != null) ...[
              const SizedBox(height: 4),
              Text(
                strings.progressRecurringError(errorLabel),
                style: theme.textTheme.bodyLarge,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The trend as an arrow and as text, so it never depends on colour or
/// shape alone.
class _TrendRow extends StatelessWidget {
  const _TrendRow({required this.trend});

  final double? trend;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final value = trend;
    final IconData icon;
    final String text;
    if (value == null) {
      icon = Icons.hourglass_empty;
      text = strings.progressTrendUnknown;
    } else if (value >= _steadyTrendPoints) {
      icon = Icons.trending_up;
      text = strings.progressTrendUp(value.round());
    } else if (value <= -_steadyTrendPoints) {
      icon = Icons.trending_down;
      text = strings.progressTrendDown(value.round());
    } else {
      icon = Icons.trending_flat;
      text = strings.progressTrendSteady;
    }
    return Row(
      children: [
        ExcludeSemantics(child: Icon(icon)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
        ),
      ],
    );
  }
}
