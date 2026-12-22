import 'package:flutter/material.dart';

import '../../data/settings/app_settings.dart';
import '../../domain/evaluation/strictness.dart';
import '../../l10n/app_localizations.dart';
import '../settings_scope.dart';
import 'recording_screen.dart';

/// Fourth tab: language, strictness, hold time, voice, sounds and recording
/// mode.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  /// Radio value standing for "follow the phone's language".
  static const String _phoneLanguage = 'phone';

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final controller = SettingsScope.controllerOf(context);
    final settings = controller.settings;
    final theme = Theme.of(context);

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Semantics(
        header: true,
        child: Text(text, style: theme.textTheme.titleMedium),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(strings.settingsTitle)),
      body: SafeArea(
        child: ListView(
          children: [
            heading(strings.settingsLanguage),
            RadioGroup<String>(
              groupValue: settings.languageCode ?? _phoneLanguage,
              onChanged: (value) => controller.update(
                settings.copyWith(
                  languageCode: value == _phoneLanguage ? null : value,
                ),
              ),
              child: Column(
                children: [
                  RadioListTile<String>(
                    value: _phoneLanguage,
                    title: Text(strings.settingsLanguagePhone),
                  ),
                  RadioListTile<String>(
                    value: 'es',
                    title: Text(strings.settingsLanguageSpanish),
                  ),
                  RadioListTile<String>(
                    value: 'en',
                    title: Text(strings.settingsLanguageEnglish),
                  ),
                ],
              ),
            ),
            heading(strings.settingsStrictness),
            RadioGroup<Strictness>(
              groupValue: settings.strictness,
              onChanged: (value) =>
                  controller.update(settings.copyWith(strictness: value)),
              child: Column(
                children: [
                  for (final option in Strictness.values)
                    RadioListTile<Strictness>(
                      value: option,
                      title: Text(_strictnessLabel(strings, option)),
                    ),
                ],
              ),
            ),
            heading(strings.settingsHoldSeconds(settings.holdSeconds)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Slider(
                value: settings.holdSeconds.toDouble(),
                min: AppSettings.minHoldSeconds.toDouble(),
                max: AppSettings.maxHoldSeconds.toDouble(),
                divisions:
                    AppSettings.maxHoldSeconds - AppSettings.minHoldSeconds,
                label: '${settings.holdSeconds}',
                semanticFormatterCallback: (value) =>
                    strings.settingsHoldSeconds(value.round()),
                onChanged: (value) => controller.update(
                  settings.copyWith(holdSeconds: value.round()),
                ),
              ),
            ),
            SwitchListTile(
              title: Text(strings.settingsVoice),
              subtitle: Text(strings.settingsVoiceHint),
              value: settings.voiceEnabled,
              onChanged: (value) =>
                  controller.update(settings.copyWith(voiceEnabled: value)),
            ),
            SwitchListTile(
              secondary: const Icon(Icons.notifications_active_outlined),
              title: Text(strings.settingsSounds),
              subtitle: Text(strings.settingsSoundsHint),
              value: settings.soundsEnabled,
              onChanged: (value) =>
                  controller.update(settings.copyWith(soundsEnabled: value)),
            ),
            const Divider(),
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
      ),
    );
  }

  static String _strictnessLabel(AppLocalizations strings, Strictness value) {
    return switch (value) {
      Strictness.flexible => strings.strictnessFlexible,
      Strictness.normal => strings.strictnessNormal,
      Strictness.strict => strings.strictnessStrict,
    };
  }
}
