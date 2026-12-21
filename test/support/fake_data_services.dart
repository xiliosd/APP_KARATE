import 'package:app_karate/data/program/program_repository.dart';
import 'package:app_karate/data/progress/practice_attempt.dart';
import 'package:app_karate/data/progress/progress_repository.dart';
import 'package:app_karate/data/settings/app_settings.dart';
import 'package:app_karate/data/settings/settings_repository.dart';
import 'package:app_karate/data/voice/voice_service.dart';
import 'package:app_karate/domain/program/program.dart';

class FakeProgramRepository implements ProgramRepository {
  FakeProgramRepository([this.program]);

  Program? program;

  @override
  Future<Program> loadActiveProgram() async => program!;
}

class FakeProgressRepository implements ProgressRepository {
  final List<PracticeAttempt> saved = [];

  @override
  Future<int> saveAttempt(PracticeAttempt attempt) async {
    saved.add(attempt);
    return saved.length;
  }

  @override
  Future<List<PracticeAttempt>> attemptsFor(
    String elementId, {
    int limit = 50,
  }) async {
    return saved
        .where((a) => a.elementId == elementId)
        .toList()
        .reversed
        .take(limit)
        .toList();
  }

  @override
  Future<Map<String, ElementProgress>> summary() async => {};
}

class FakeSettingsRepository implements SettingsRepository {
  FakeSettingsRepository([this.settings = const AppSettings()]);

  AppSettings settings;

  @override
  Future<AppSettings> load() async => settings;

  @override
  Future<void> save(AppSettings settings) async => this.settings = settings;
}

class FakeVoiceService implements VoiceService {
  final List<String> spoken = [];

  @override
  Future<void> speak(String text, {required String languageCode}) async {
    spoken.add(text);
  }

  @override
  Future<void> stop() async {}
}
