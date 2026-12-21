import 'package:flutter/widgets.dart';

import 'data/pose/pose_camera.dart';
import 'data/recording/recording_repository.dart';

/// Services the screens need; built once in `main` and replaced with fakes
/// in widget tests.
class AppDependencies {
  AppDependencies({required this.createPoseCamera, required this.recordings});

  /// Each screen that shows the camera owns its own instance.
  final PoseCamera Function() createPoseCamera;
  final RecordingRepository recordings;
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
