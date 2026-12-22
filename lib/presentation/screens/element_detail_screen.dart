import 'package:flutter/material.dart';

import '../../domain/program/element.dart';
import '../../l10n/app_localizations.dart';
import '../navigation.dart';

/// What an element is, how the camera sees it and what it cannot check.
class ElementDetailScreen extends StatelessWidget {
  const ElementDetailScreen({
    super.key,
    required this.element,
    required this.defaultLanguage,
  });

  final KarateElement element;

  /// The program's language, for texts missing in the app's language.
  final String defaultLanguage;

  static const double _buttonHeight = 56;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final translatedName = element.name.resolve(languageCode, defaultLanguage);
    final view = element.cameraView;
    final evaluable = element.evaluation == EvaluationMode.criteria;
    return Scaffold(
      appBar: AppBar(title: Text(element.japaneseName)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            if (translatedName != element.japaneseName) ...[
              Semantics(
                header: true,
                child: Text(
                  translatedName,
                  style: theme.textTheme.headlineSmall,
                ),
              ),
              const SizedBox(height: 12),
            ],
            Text(
              element.description.resolve(languageCode, defaultLanguage),
              style: theme.textTheme.bodyLarge,
            ),
            if (evaluable && view != null) ...[
              const SizedBox(height: 16),
              Text(
                strings.elementCameraView(
                  view == CameraView.side
                      ? strings.cameraViewSide
                      : strings.cameraViewFront,
                ),
                style: theme.textTheme.titleMedium,
              ),
            ],
            if (element.notChecked.isNotEmpty) ...[
              const SizedBox(height: 24),
              Semantics(
                header: true,
                child: Text(
                  strings.resultNotCheckedHeading,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: 8),
              for (final item in element.notChecked)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    item.resolve(languageCode, defaultLanguage),
                    style: theme.textTheme.bodyLarge,
                  ),
                ),
            ],
            const SizedBox(height: 24),
            if (evaluable)
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(48, _buttonHeight),
                ),
                onPressed: () => openPractice(
                  context,
                  queue: [element],
                  defaultLanguage: defaultLanguage,
                ),
                icon: const Icon(Icons.play_arrow),
                label: Text(strings.elementPractice),
              )
            else
              Text(
                strings.elementStudyOnlyNote,
                style: theme.textTheme.bodyLarge,
              ),
          ],
        ),
      ),
    );
  }
}
