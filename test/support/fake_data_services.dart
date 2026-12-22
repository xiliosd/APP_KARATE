import 'package:app_karate/data/program/program_repository.dart';
import 'package:app_karate/data/settings/app_settings.dart';
import 'package:app_karate/data/settings/settings_repository.dart';
import 'package:app_karate/domain/program/program.dart';

export 'fake_sound_service.dart';
export 'fake_voice_service.dart';
export 'in_memory_progress_repository.dart';

class FakeProgramRepository implements ProgramRepository {
  FakeProgramRepository([this.program]);

  Program? program;

  @override
  Future<Program> loadActiveProgram() async => program!;
}

class FakeSettingsRepository implements SettingsRepository {
  FakeSettingsRepository([this.settings = const AppSettings()]);

  AppSettings settings;

  @override
  Future<AppSettings> load() async => settings;

  @override
  Future<void> save(AppSettings settings) async => this.settings = settings;
}
