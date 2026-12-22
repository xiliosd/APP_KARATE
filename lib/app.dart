import 'package:flutter/material.dart';

import 'application/settings_controller.dart';
import 'dependencies_scope.dart';
import 'l10n/app_localizations.dart';
import 'presentation/screens/home_screen.dart';
import 'presentation/screens/program_screen.dart';
import 'presentation/screens/progress_screen.dart';
import 'presentation/screens/settings_screen.dart';
import 'presentation/settings_scope.dart';

/// Raíz de la aplicación: localización (es/en), ajustes y navegación inferior.
///
/// El idioma sale de los ajustes (`languageCode`); sin elegir, del teléfono.
/// Necesita un [DependenciesScope] por encima.
class KarateApp extends StatefulWidget {
  const KarateApp({super.key});

  @override
  State<KarateApp> createState() => _KarateAppState();
}

class _KarateAppState extends State<KarateApp> {
  SettingsController? _settings;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_settings != null) {
      return;
    }
    final controller = SettingsController(
      DependenciesScope.of(context).settingsRepository,
    );
    _settings = controller;
    controller.load();
  }

  @override
  void dispose() {
    _settings?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _settings!;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final languageCode = controller.settings.languageCode;
        return MaterialApp(
          onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
          locale: languageCode == null ? null : Locale(languageCode),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          localeResolutionCallback: _resolveLocale,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.red.shade900),
            useMaterial3: true,
          ),
          // Above the navigator, so pushed screens see the settings too.
          builder: (context, child) =>
              SettingsScope(controller: controller, child: child!),
          home: controller.isLoaded
              ? const _MainNavigation()
              : const SizedBox.shrink(),
        );
      },
    );
  }
}

/// Idioma por defecto de la app cuando el del teléfono no está soportado.
const Locale _defaultLocale = Locale('es');

Locale _resolveLocale(Locale? deviceLocale, Iterable<Locale> supportedLocales) {
  for (final supported in supportedLocales) {
    if (supported.languageCode == deviceLocale?.languageCode) {
      return supported;
    }
  }
  return _defaultLocale;
}

class _MainNavigation extends StatefulWidget {
  const _MainNavigation();

  @override
  State<_MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<_MainNavigation> {
  static const int _programIndex = 1;

  int _selectedIndex = 0;

  static const List<IconData> _icons = [
    Icons.home_outlined,
    Icons.menu_book_outlined,
    Icons.show_chart,
    Icons.settings_outlined,
  ];

  /// Built on demand, so Progress reads fresh results each time it is shown.
  Widget _screen(int index) {
    return switch (index) {
      0 => HomeScreen(
        onChooseGrade: () => setState(() => _selectedIndex = _programIndex),
      ),
      1 => const ProgramScreen(),
      2 => const ProgressScreen(),
      _ => const SettingsScreen(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final labels = [
      strings.navHome,
      strings.navProgram,
      strings.navProgress,
      strings.navSettings,
    ];

    return Scaffold(
      body: _screen(_selectedIndex),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: [
          for (var index = 0; index < labels.length; index++)
            NavigationDestination(
              icon: Icon(_icons[index]),
              label: labels[index],
              tooltip: labels[index],
            ),
        ],
      ),
    );
  }
}
