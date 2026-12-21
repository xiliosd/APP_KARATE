import 'package:app_karate/l10n/app_localizations.dart';
import 'package:app_karate/presentation/screens/recording_screen.dart';
import 'package:flutter/material.dart';

/// Raíz de la aplicación: localización (es/en) y navegación inferior.
class KarateApp extends StatelessWidget {
  /// [locale] nulo usa el idioma del teléfono.
  const KarateApp({super.key, this.locale});

  final Locale? locale;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      localeResolutionCallback: _resolveLocale,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.red.shade900),
        useMaterial3: true,
      ),
      home: const _MainNavigation(),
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
  int _selectedIndex = 0;

  static const int _settingsIndex = 3;

  static const List<IconData> _icons = [
    Icons.home_outlined,
    Icons.menu_book_outlined,
    Icons.show_chart,
    Icons.settings_outlined,
  ];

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
      body: _selectedIndex == _settingsIndex
          ? const _SettingsPlaceholder()
          : _PlaceholderScreen(
              icon: _icons[_selectedIndex],
              label: labels[_selectedIndex],
            ),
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

class _PlaceholderScreen extends StatelessWidget {
  const _PlaceholderScreen({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: Center(child: Icon(icon, size: 64, semanticLabel: label)),
    );
  }
}

/// Temporary settings tab with the recording mode entry; the full settings
/// screen arrives with the app settings.
class _SettingsPlaceholder extends StatelessWidget {
  const _SettingsPlaceholder();

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return SafeArea(
      child: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.fiber_manual_record_outlined),
            title: Text(strings.settingsRecordingMode),
            subtitle: Text(strings.settingsRecordingModeHint),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (context) => const RecordingScreen(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
