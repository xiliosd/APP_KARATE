import 'package:flutter/material.dart';

import '../../dependencies_scope.dart';
import '../../domain/program/program.dart';
import '../../l10n/app_localizations.dart';

/// Loads the active program once and builds [builder] with it; shows a
/// short message, never the error (it can carry device paths), if it fails.
class ProgramLoader extends StatefulWidget {
  const ProgramLoader({super.key, required this.builder});

  final Widget Function(BuildContext context, Program program) builder;

  @override
  State<ProgramLoader> createState() => _ProgramLoaderState();
}

class _ProgramLoaderState extends State<ProgramLoader> {
  Future<Program>? _program;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _program ??= DependenciesScope.of(context).programRepository
        .loadActiveProgram();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Program>(
      future: _program,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                AppLocalizations.of(context).programLoadError,
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        final program = snapshot.data;
        if (program == null) {
          return const Center(child: CircularProgressIndicator());
        }
        return widget.builder(context, program);
      },
    );
  }
}
