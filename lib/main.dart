import 'dart:io';

import 'package:app_karate/app.dart';
import 'package:app_karate/data/pose/ml_kit_pose_camera.dart';
import 'package:app_karate/data/program/program_repository.dart';
import 'package:app_karate/data/progress/progress_repository.dart';
import 'package:app_karate/data/recording/recording_repository.dart';
import 'package:app_karate/data/settings/settings_repository.dart';
import 'package:app_karate/data/voice/voice_service.dart';
import 'package:app_karate/dependencies_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final privateDirectory = await getApplicationDocumentsDirectory();
  final dependencies = AppDependencies(
    createPoseCamera: MlKitPoseCamera.new,
    recordings: RecordingRepository(await _recordingsDirectory()),
    programRepository: AssetProgramRepository(rootBundle),
    progressRepository: await SqfliteProgressRepository.open(
      databaseFactory: databaseFactory,
      path: p.join(await getDatabasesPath(), 'progress.db'),
      photosDirectory: Directory(p.join(privateDirectory.path, 'photos')),
    ),
    settingsRepository: SharedPreferencesSettingsRepository(
      await SharedPreferences.getInstance(),
    ),
    voiceService: FlutterTtsVoiceService(),
  );
  runApp(
    DependenciesScope(dependencies: dependencies, child: const KarateApp()),
  );
}

/// External app storage, so recordings can be copied with `adb pull`
/// without root; falls back to internal storage if it is unavailable.
Future<Directory> _recordingsDirectory() async {
  final base =
      await getExternalStorageDirectory() ??
      await getApplicationDocumentsDirectory();
  return Directory('${base.path}${Platform.pathSeparator}recordings');
}
