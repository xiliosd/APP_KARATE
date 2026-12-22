import 'package:app_karate/app.dart';
import 'package:app_karate/data/settings/app_settings.dart';
import 'package:app_karate/dependencies_scope.dart';
import 'package:app_karate/domain/evaluation/strictness.dart';
import 'package:app_karate/presentation/screens/recording_screen.dart';
import 'package:app_karate/presentation/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/screen_harness.dart';

void main() {
  testWidgets('changing language to English updates app texts', (tester) async {
    final harness = ScreenHarness(
      settings: const AppSettings(languageCode: 'es'),
    );
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      DependenciesScope(
        dependencies: harness.dependencies,
        child: const KarateApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsWidgets);
    expect(find.text('Language'), findsOneWidget);
    expect(harness.settingsRepository.settings.languageCode, 'en');
  });

  testWidgets('strictness options flexible normal strict', (tester) async {
    final harness = ScreenHarness();
    await harness.pump(tester, const SettingsScreen());

    expect(find.text('Flexible'), findsOneWidget);
    expect(find.text('Normal'), findsOneWidget);
    expect(find.text('Estricta'), findsOneWidget);

    await tester.tap(find.text('Estricta'));
    await tester.pumpAndSettle();
    expect(harness.settingsRepository.settings.strictness, Strictness.strict);

    await tester.tap(find.text('Flexible'));
    await tester.pumpAndSettle();
    expect(harness.settingsRepository.settings.strictness, Strictness.flexible);
  });

  testWidgets('hold seconds slider 2 to 10', (tester) async {
    final harness = ScreenHarness(settings: const AppSettings(holdSeconds: 5));
    await harness.pump(tester, const SettingsScreen());

    final slider = tester.widget<Slider>(find.byType(Slider));
    expect(slider.min, 2);
    expect(slider.max, 10);
    expect(slider.divisions, 8);
    expect(slider.value, 5);
    expect(find.text('Segundos de sostén: 5'), findsOneWidget);

    await tester.drag(find.byType(Slider), const Offset(2000, 0));
    await tester.pumpAndSettle();
    expect(harness.settingsRepository.settings.holdSeconds, 10);
    expect(find.text('Segundos de sostén: 10'), findsOneWidget);
  });

  testWidgets('voice switch is saved', (tester) async {
    final harness = ScreenHarness();
    await harness.pump(tester, const SettingsScreen());

    await tester.tap(find.widgetWithText(SwitchListTile, 'Voz'));
    await tester.pumpAndSettle();

    expect(harness.settingsRepository.settings.voiceEnabled, isFalse);
    expect(harness.settingsRepository.settings.soundsEnabled, isTrue);
  });

  testWidgets('sounds switch is on by default and saved', (tester) async {
    final harness = ScreenHarness();
    await harness.pump(tester, const SettingsScreen());
    final soundsTile = find.widgetWithText(SwitchListTile, 'Sonidos (gong)');

    await tester.ensureVisible(soundsTile);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(soundsTile).value, isTrue);
    expect(
      find.text(
        'Gong al terminar el sostén y, sin voz, golpes de madera '
        '(hyoshigi) en la cuenta',
      ),
      findsOneWidget,
    );
    await tester.tap(soundsTile);
    await tester.pumpAndSettle();

    expect(harness.settingsRepository.settings.soundsEnabled, isFalse);
    expect(harness.settingsRepository.settings.voiceEnabled, isTrue);
  });

  testWidgets('sounds switch reads in English', (tester) async {
    final harness = ScreenHarness();
    await harness.pump(tester, const SettingsScreen(), locale: 'en');

    expect(find.text('Sounds (gong)'), findsOneWidget);
  });

  testWidgets('language follows the phone again when chosen', (tester) async {
    final harness = ScreenHarness(
      settings: const AppSettings(languageCode: 'en'),
    );
    await harness.pump(tester, const SettingsScreen(), locale: 'en');

    await tester.tap(find.text('Phone language'));
    await tester.pumpAndSettle();

    expect(harness.settingsRepository.settings.languageCode, isNull);
  });

  testWidgets('recording mode entry present', (tester) async {
    final harness = ScreenHarness();
    await harness.pump(tester, const SettingsScreen());
    await tester.scrollUntilVisible(find.text('Modo grabación'), 200);
    await tester.pumpAndSettle();

    expect(find.text('Modo grabación'), findsOneWidget);
    await tester.tap(find.text('Modo grabación'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(RecordingScreen), findsOneWidget);
  });

  testWidgets('meets accessibility guidelines', (tester) async {
    final harness = ScreenHarness();
    await harness.pump(tester, const SettingsScreen());
    await expectAccessible(tester);
  });
}
