import 'package:flutter/widgets.dart';

import 'data/pose/pose_camera.dart';
import 'data/program/program_repository.dart';
import 'data/progress/progress_repository.dart';
import 'data/recording/recording_repository.dart';
import 'data/settings/settings_repository.dart';
import 'data/sound/sound_service.dart';
import 'data/voice/voice_service.dart';
import 'domain/evaluation/posture_evaluator.dart';

/// Services the screens need; built once in `main` and replaced with fakes
/// in widget tests.
class AppDependencies {
  AppDependencies({
    required this.createPoseCamera,
    required this.recordings,
    required this.programRepository,
    required this.progressRepository,
    required this.settingsRepository,
    required this.voiceService,
    required this.soundService,
    this.evaluator = const PostureEvaluator(),
  });

  /// Each screen that shows the camera owns its own instance.
  final PoseCamera Function() createPoseCamera;
  final RecordingRepository recordings;
  final ProgramRepository programRepository;
  final ProgressRepository progressRepository;
  final SettingsRepository settingsRepository;
  final VoiceService voiceService;
  final SoundService soundService;
  final PostureEvaluator evaluator;
}

/// Makes [AppDependencies] available to the widget tree.
class DependenciesScope extends InheritedWidget {
  const DependenciesScope({
    super.key,
    required this.dependencies,
    required super.child,
  });

  final AppDependencies dependencies;

  static AppDependencies of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<DependenciesScope>();
    assert(scope != null, 'No DependenciesScope above this context');
    return scope!.dependencies;
  }

  @override
  bool updateShouldNotify(DependenciesScope oldWidget) {
    return dependencies != oldWidget.dependencies;
  }
}
