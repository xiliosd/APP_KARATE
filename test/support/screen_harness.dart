import 'dart:io';

import 'package:app_karate/application/settings_controller.dart';
import 'package:app_karate/data/recording/recording_repository.dart';
import 'package:app_karate/data/settings/app_settings.dart';
import 'package:app_karate/dependencies_scope.dart';
import 'package:app_karate/domain/evaluation/posture_evaluator.dart';
import 'package:app_karate/domain/program/program.dart';
import 'package:app_karate/l10n/app_localizations.dart';
import 'package:app_karate/presentation/settings_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_data_services.dart';
import 'fake_pose_camera.dart';
import 'program_fixtures.dart';

/// Fakes behind a screen under test, with the program fixture loaded.
class ScreenHarness {
  ScreenHarness({
    AppSettings settings = const AppSettings(),
    Map<String, dynamic>? programJson,
    PostureEvaluator evaluator = const PostureEvaluator(),
  }) : settingsRepository = FakeSettingsRepository(settings),
       program = Program.fromJson(programJson ?? buildProgramJson()) {
    programRepository = FakeProgramRepository(program);
    dependencies = AppDependencies(
      createPoseCamera: () => camera,
      recordings: RecordingRepository(Directory.systemTemp),
      programRepository: programRepository,
      progressRepository: progress,
      settingsRepository: settingsRepository,
      voiceService: voice,
      soundService: sound,
      evaluator: evaluator,
    );
  }

  final FakeSettingsRepository settingsRepository;
  final Program program;
  late final FakeProgramRepository programRepository;
  final InMemoryProgressRepository progress = InMemoryProgressRepository();
  final FakeVoiceService voice = FakeVoiceService();
  final FakeSoundService sound = FakeSoundService();
  final FakePoseCamera camera = FakePoseCamera();
  late final AppDependencies dependencies;

  /// Shows [screen] inside the app's scopes, like the real navigation does.
  Future<void> pump(
    WidgetTester tester,
    Widget screen, {
    String locale = 'es',
    double textScale = 1,
  }) async {
    final controller = SettingsController(settingsRepository);
    await controller.load();
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      DependenciesScope(
        dependencies: dependencies,
        child: SettingsScope(
          controller: controller,
          child: MaterialApp(
            locale: Locale(locale),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
            home: Scaffold(body: screen),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }
}

/// The three accessibility checks every screen must pass.
Future<void> expectAccessible(WidgetTester tester) async {
  final handle = tester.ensureSemantics();
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  handle.dispose();
}
