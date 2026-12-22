import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/evaluation/strictness.dart';
import 'app_settings.dart';

abstract class SettingsRepository {
  Future<AppSettings> load();
  Future<void> save(AppSettings settings);
}

class SharedPreferencesSettingsRepository implements SettingsRepository {
  SharedPreferencesSettingsRepository(this._preferences);

  static const String _gradeKey = 'gradeId';
  static const String _holdKey = 'holdSeconds';
  static const String _voiceKey = 'voiceEnabled';
  static const String _soundsKey = 'soundsEnabled';
  static const String _languageKey = 'languageCode';
  static const String _strictnessKey = 'strictness';

  final SharedPreferences _preferences;

  @override
  Future<AppSettings> load() async {
    final strictnessName = _preferences.getString(_strictnessKey);
    return AppSettings(
      gradeId: _preferences.getString(_gradeKey),
      holdSeconds:
          _preferences.getInt(_holdKey) ?? AppSettings.defaultHoldSeconds,
      voiceEnabled: _preferences.getBool(_voiceKey) ?? true,
      soundsEnabled: _preferences.getBool(_soundsKey) ?? true,
      languageCode: _preferences.getString(_languageKey),
      strictness: Strictness.values.firstWhere(
        (value) => value.name == strictnessName,
        orElse: () => Strictness.normal,
      ),
    );
  }

  @override
  Future<void> save(AppSettings settings) async {
    await _setOrRemove(_gradeKey, settings.gradeId);
    await _setOrRemove(_languageKey, settings.languageCode);
    await _preferences.setInt(_holdKey, settings.holdSeconds);
    await _preferences.setBool(_voiceKey, settings.voiceEnabled);
    await _preferences.setBool(_soundsKey, settings.soundsEnabled);
    await _preferences.setString(_strictnessKey, settings.strictness.name);
  }

  Future<void> _setOrRemove(String key, String? value) async {
    if (value == null) {
      await _preferences.remove(key);
    } else {
      await _preferences.setString(key, value);
    }
  }
}
