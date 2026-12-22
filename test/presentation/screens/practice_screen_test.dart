import 'dart:async';
import 'dart:io';

import 'package:app_karate/data/progress/temporary_photo_store.dart';
import 'package:app_karate/data/recording/recording_repository.dart';
import 'package:app_karate/data/settings/app_settings.dart';
import 'package:app_karate/dependencies_scope.dart';
import 'package:app_karate/domain/pose/pose_frame.dart';
import 'package:app_karate/domain/program/element.dart';
import 'package:app_karate/l10n/app_localizations.dart';
import 'package:app_karate/presentation/components/result_card.dart';
import 'package:app_karate/presentation/screens/practice_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_data_services.dart';
import '../../support/fake_pose_camera.dart';
import '../../support/stance_elements.dart';

class _RecordingPhotoStore extends TemporaryPhotoStore {
  final List<String> saved = [];
  final List<String> discarded = [];

  @override
  Future<String> save(Uint8List jpeg, int repetitionNumber) async {
    final path = 'tmp/practice-photo-$repetitionNumber.jpg';
    saved.add(path);
    return path;
  }

  @override
  Future<void> discard(String path) async => discarded.add(path);
}

class _FailingStartCamera extends FakePoseCamera {
  @override
  Future<void> start() async => throw StateError('no permission');
}

void main() {
  late FakePoseCamera camera;
  late FakeVoiceService voice;
  late FakeSoundService sound;
  late InMemoryProgressRepository progress;
  late int elapsedMs;

  setUp(() {
    camera = FakePoseCamera();
    voice = FakeVoiceService();
    sound = FakeSoundService();
    progress = InMemoryProgressRepository();
    elapsedMs = 0;
  });

  /// A tall phone so the lazy review list builds every card.
  void usePhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 9000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  /// Opens [PracticeScreen] over a home page, as the app does.
  Future<void> openPractice(
    WidgetTester tester,
    List<KarateElement> queue, {
    FakePoseCamera? cameraOverride,
    TemporaryPhotoStore? photoStore,
    String locale = 'es',
    bool overGradePage = false,
  }) async {
    usePhoneSize(tester);
    final usedCamera = cameraOverride ?? camera;
    await tester.pumpWidget(
      DependenciesScope(
        dependencies: AppDependencies(
          createPoseCamera: () => usedCamera,
          recordings: RecordingRepository(Directory.systemTemp),
          programRepository: FakeProgramRepository(),
          progressRepository: progress,
          settingsRepository: FakeSettingsRepository(
            const AppSettings(holdSeconds: 2),
          ),
          voiceService: voice,
          soundService: sound,
        ),
        child: MaterialApp(
          locale: Locale(locale),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () {
                    final navigator = Navigator.of(context);
                    if (overGradePage) {
                      // Like the grade page the practice is opened from.
                      unawaited(
                        navigator.push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                const Scaffold(body: Text('grade page')),
                          ),
                        ),
                      );
                    }
                    unawaited(
                      navigator.push(
                        MaterialPageRoute<void>(
                          builder: (_) => PracticeScreen(
                            queue: queue,
                            photoStore: photoStore,
                          ),
                        ),
                      ),
                    );
                  },
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  /// Runs [steps] steps of 100 ms, emitting a frame built by [pose] in each.
  Future<void> play(
    WidgetTester tester,
    int steps,
    PoseFrame Function(int timestampMs) pose,
  ) async {
    for (var i = 0; i < steps; i++) {
      camera.emit(pose(elapsedMs));
      await tester.pump(const Duration(milliseconds: 100));
      elapsedMs += 100;
    }
  }

  Future<void> placeAndHold(
    WidgetTester tester,
    PoseFrame Function(int) pose,
  ) async {
    await play(tester, 16, pose);
    // 3 s of countdown + 2 s of hold + the closing step.
    await play(tester, 60, pose);
  }

  testWidgets('placement shows orientation instruction for side view', (
    tester,
  ) async {
    await openPractice(tester, [zenkutsuElement]);

    expect(
      find.text('Ponte de lado a la cámara, cuerpo entero'),
      findsOneWidget,
    );
    expect(find.textContaining('Todavía no te veo bien'), findsOneWidget);
    expect(camera.isRunning, isTrue);
  });

  testWidgets('placement shows front instruction and confirms body in frame', (
    tester,
  ) async {
    await openPractice(tester, [kibaElement]);
    expect(
      find.text('Ponte de frente a la cámara, cuerpo entero'),
      findsOneWidget,
    );

    camera.emit(frontFrame(0));
    await tester.pump();

    expect(find.text('Te veo: cuerpo entero en cuadro'), findsOneWidget);
  });

  testWidgets('keeps the screen on and releases it when leaving', (
    tester,
  ) async {
    final calls = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('co.appkarate.app_karate/screen'),
      (call) async {
        calls.add(call.arguments);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('co.appkarate.app_karate/screen'),
        null,
      ),
    );

    await openPractice(tester, [zenkutsuElement]);
    expect(calls, [true]);

    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();

    expect(calls, [true, false]);
  });

  testWidgets('review lists one card per outcome', (tester) async {
    await openPractice(tester, [zenkutsuElement, kokutsuElement]);

    await placeAndHold(tester, sideFrame);
    await play(tester, 60, sideFrame);

    expect(find.byType(ResultCard), findsNWidgets(2));
    expect(find.text('Terminar'), findsOneWidget);
    expect(progress.saved, hasLength(2));
  });

  testWidgets('repeat from review adds a card; finish leaves', (tester) async {
    await openPractice(tester, [zenkutsuElement]);
    await placeAndHold(tester, sideFrame);
    expect(find.byType(ResultCard), findsOneWidget);
    expect(camera.isRunning, isFalse);

    await tester.tap(find.text('Repetir'));
    await tester.pump();
    // Back to placement, with the live camera, while the practitioner walks
    // back from the phone.
    expect(
      find.text('Ponte de lado a la cámara, cuerpo entero'),
      findsOneWidget,
    );
    expect(find.byKey(FakePoseCamera.livePreviewKey), findsOneWidget);
    await placeAndHold(tester, sideFrame);
    expect(find.byType(ResultCard), findsNWidgets(2));

    await tester.tap(find.text('Terminar'));
    await tester.pumpAndSettle();

    expect(find.byType(PracticeScreen), findsNothing);
    expect(camera.isRunning, isFalse);
  });

  testWidgets('next element in another view goes back to placement with '
      'its instruction', (tester) async {
    await openPractice(tester, [zenkutsuElement, kibaElement]);

    await placeAndHold(tester, sideFrame);

    expect(
      find.text('Ponte de frente a la cámara, cuerpo entero'),
      findsOneWidget,
    );
  });

  testWidgets('shows the live camera preview once the camera has started', (
    tester,
  ) async {
    await openPractice(tester, [zenkutsuElement]);

    expect(camera.isRunning, isTrue);
    expect(find.byKey(FakePoseCamera.livePreviewKey), findsOneWidget);
  });

  testWidgets('back during practice returns to the page it was opened from', (
    tester,
  ) async {
    await openPractice(tester, [zenkutsuElement], overGradePage: true);
    await play(tester, 20, sideFrame);
    expect(camera.isRunning, isTrue);

    await tester.state<NavigatorState>(find.byType(Navigator)).maybePop();
    await tester.pumpAndSettle();

    expect(find.byType(PracticeScreen), findsNothing);
    expect(find.text('grade page'), findsOneWidget);
    expect(camera.isRunning, isFalse);
  });

  testWidgets('locks portrait while open; gong and vibration end the hold', (
    tester,
  ) async {
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        calls.add(call);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    List<Object?> argumentsOf(String method) => [
      for (final call in calls)
        if (call.method == method) call.arguments,
    ];

    await openPractice(tester, [zenkutsuElement]);
    expect(argumentsOf('SystemChrome.setPreferredOrientations'), [
      ['DeviceOrientation.portraitUp'],
    ]);

    calls.clear();
    // Voice is on in this harness; the signal does not depend on it.
    await play(tester, 16, sideFrame);
    await play(tester, 44, sideFrame);
    expect(argumentsOf('HapticFeedback.vibrate'), isEmpty);
    expect(sound.played, isEmpty);
    await play(tester, 16, sideFrame);
    expect(argumentsOf('HapticFeedback.vibrate'), [
      'HapticFeedbackType.heavyImpact',
    ]);
    // The quiet system click is gone: the gong carries to 2–3 m.
    expect(argumentsOf('SystemSound.play'), isEmpty);
    expect(sound.played, [FakeSoundService.gong]);

    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    expect(argumentsOf('SystemChrome.setPreferredOrientations').last, []);
  });

  testWidgets('back button cancels session', (tester) async {
    await openPractice(tester, [zenkutsuElement]);
    await play(tester, 16, sideFrame);
    await play(tester, 35, sideFrame);
    expect(camera.isRunning, isTrue);

    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();

    expect(camera.isRunning, isFalse);
    expect(progress.saved, isEmpty);
  });

  testWidgets('app paused cancels the session and leaves the screen', (
    tester,
  ) async {
    await openPractice(tester, [zenkutsuElement]);
    await play(tester, 16, sideFrame);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();

    expect(camera.isRunning, isFalse);
    // Frames are off while paused; the screen closes once the app is back.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byType(PracticeScreen), findsNothing);
    expect(progress.saved, isEmpty);
  });

  testWidgets('app paused in review keeps the summary', (tester) async {
    await openPractice(tester, [zenkutsuElement]);
    await placeAndHold(tester, sideFrame);
    expect(find.byType(ResultCard), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(camera.isRunning, isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    // The review never holds the camera; "Repetir" opens it again.
    expect(camera.isRunning, isFalse);
    expect(find.byType(PracticeScreen), findsOneWidget);
    expect(find.byType(ResultCard), findsOneWidget);
    expect(find.text('Terminar'), findsOneWidget);
  });

  testWidgets('inactive alone does not cancel', (tester) async {
    await openPractice(tester, [zenkutsuElement]);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();

    expect(camera.isRunning, isTrue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });

  testWidgets('controller failure shows a generic message and leaves', (
    tester,
  ) async {
    await openPractice(tester, [zenkutsuElement]);
    voice.error = StateError('tts down: secret/path');

    await play(tester, 16, sideFrame);
    await tester.pumpAndSettle();

    expect(
      find.text('La práctica se interrumpió. Inténtalo de nuevo.'),
      findsOneWidget,
    );
    expect(find.textContaining('secret'), findsNothing);
    expect(find.byType(PracticeScreen), findsNothing);
    expect(camera.isRunning, isFalse);
  });

  testWidgets('camera that cannot open shows an error and leaves', (
    tester,
  ) async {
    await openPractice(tester, [
      zenkutsuElement,
    ], cameraOverride: _FailingStartCamera());
    await tester.pumpAndSettle();

    expect(
      find.text('No se pudo abrir la cámara. Revisa el permiso de cámara.'),
      findsOneWidget,
    );
    expect(find.byType(PracticeScreen), findsNothing);
  });

  testWidgets('photo goes to the temporary store and is discarded after', (
    tester,
  ) async {
    final store = _RecordingPhotoStore();
    camera.jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]);

    await openPractice(tester, [zenkutsuElement], photoStore: store);
    await placeAndHold(tester, sideFrame);

    expect(store.saved, ['tmp/practice-photo-1.jpg']);
    expect(store.discarded, ['tmp/practice-photo-1.jpg']);
    expect(progress.saved.single.photoPath, 'tmp/practice-photo-1.jpg');
  });

  testWidgets('no overflow at textScaler 2.0 while counting down', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openPractice(tester, [zenkutsuElement]);
    expect(tester.takeException(), isNull);

    await play(tester, 20, sideFrame);
    expect(tester.takeException(), isNull);
    await play(tester, 30, sideFrame);
    expect(tester.takeException(), isNull);
    await play(tester, 40, sideFrame);
    expect(find.byType(ResultCard), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('countdown number and name are large', (tester) async {
    await openPractice(tester, [zenkutsuElement]);
    await play(tester, 17, sideFrame);

    final name = tester.widget<Text>(find.text('Zenkutsu-dachi').first);
    expect(name.style?.fontSize, greaterThanOrEqualTo(48));
  });
}
