import 'package:app_karate/data/settings/app_settings.dart';
import 'package:app_karate/data/settings/settings_repository.dart';
import 'package:app_karate/domain/evaluation/strictness.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<SharedPreferencesSettingsRepository> createRepository() async {
    return SharedPreferencesSettingsRepository(
      await SharedPreferences.getInstance(),
    );
  }

  test('defaults when empty', () async {
    final settings = await (await createRepository()).load();

    expect(settings.gradeId, isNull);
    expect(settings.holdSeconds, 3);
    expect(settings.voiceEnabled, isTrue);
    expect(settings.soundsEnabled, isTrue);
    expect(settings.languageCode, isNull);
    expect(settings.strictness, Strictness.normal);
  });

  test('round trip', () async {
    final repository = await createRepository();
    const saved = AppSettings(
      gradeId: '9-kyu',
      holdSeconds: 5,
      voiceEnabled: false,
      soundsEnabled: false,
      languageCode: 'en',
      strictness: Strictness.strict,
    );

    await repository.save(saved);
    final loaded = await (await createRepository()).load();

    expect(loaded.gradeId, '9-kyu');
    expect(loaded.holdSeconds, 5);
    expect(loaded.voiceEnabled, isFalse);
    expect(loaded.soundsEnabled, isFalse);
    expect(loaded.languageCode, 'en');
    expect(loaded.strictness, Strictness.strict);
  });

  test('null grade and language are cleared on save', () async {
    final repository = await createRepository();
    await repository.save(const AppSettings(gradeId: 'x', languageCode: 'en'));
    await repository.save(const AppSettings());

    final loaded = await repository.load();
    expect(loaded.gradeId, isNull);
    expect(loaded.languageCode, isNull);
  });

  test('holdSeconds clamped to 2..10', () async {
    final repository = await createRepository();

    await repository.save(const AppSettings(holdSeconds: 1));
    expect((await repository.load()).holdSeconds, 2);
    await repository.save(const AppSettings(holdSeconds: 99));
    expect((await repository.load()).holdSeconds, 10);
    expect(const AppSettings(holdSeconds: 0).holdSeconds, 2);
  });

  test('unknown stored strictness falls back to normal', () async {
    SharedPreferences.setMockInitialValues({'strictness': 'bogus'});

    expect(
      (await (await createRepository()).load()).strictness,
      Strictness.normal,
    );
  });

  test('copyWith can clear nullable fields', () {
    const settings = AppSettings(gradeId: 'a', languageCode: 'es');

    final cleared = settings.copyWith(gradeId: null, languageCode: null);

    expect(cleared.gradeId, isNull);
    expect(cleared.languageCode, isNull);
    expect(settings.copyWith(holdSeconds: 4).gradeId, 'a');
    expect(settings.copyWith(soundsEnabled: false).soundsEnabled, isFalse);
    expect(settings.copyWith(holdSeconds: 4).soundsEnabled, isTrue);
  });
}
