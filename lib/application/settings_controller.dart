import 'package:flutter/foundation.dart';

import '../data/settings/app_settings.dart';
import '../data/settings/settings_repository.dart';

/// Holds the app settings for the whole UI and persists every change, so a
/// change (the language, for one) shows up everywhere at once.
class SettingsController extends ChangeNotifier {
  SettingsController(this._repository);

  final SettingsRepository _repository;

  AppSettings _settings = const AppSettings();
  bool _loaded = false;

  AppSettings get settings => _settings;

  /// False until the stored settings are read.
  bool get isLoaded => _loaded;

  Future<void> load() async {
    try {
      _settings = await _repository.load();
    } on Object {
      // Unreadable preferences: start with the defaults instead of not
      // starting at all. Nothing is logged: the error may carry paths.
      _settings = const AppSettings();
    }
    _loaded = true;
    notifyListeners();
  }

  /// Shows the new settings right away and then stores them.
  Future<void> update(AppSettings settings) async {
    _settings = settings;
    notifyListeners();
    await _repository.save(settings);
  }
}
