import 'dart:io';

import 'package:app_karate/app.dart';
import 'package:app_karate/data/pose/ml_kit_pose_camera.dart';
import 'package:app_karate/data/recording/recording_repository.dart';
import 'package:app_karate/dependencies_scope.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final dependencies = AppDependencies(
    createPoseCamera: MlKitPoseCamera.new,
    recordings: RecordingRepository(await _recordingsDirectory()),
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
