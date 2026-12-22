import 'dart:async';
import 'dart:io';

import 'package:app_karate/app.dart';
import 'package:app_karate/data/recording/recording_repository.dart';
import 'package:app_karate/dependencies_scope.dart';
import 'package:app_karate/domain/pose/pose_sequence.dart';
import 'package:app_karate/l10n/app_localizations.dart';
import 'package:app_karate/presentation/screens/recording_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_data_services.dart';
import '../../support/fake_pose_camera.dart';
import '../../support/synthetic_pose.dart';

void main() {
  late Directory temporaryDirectory;
  late FakePoseCamera camera;
  late _ObservedRecordingRepository repository;

  setUp(() {
    temporaryDirectory = Directory.systemTemp.createTempSync('rec_screen_');
    camera = FakePoseCamera();
    repository = _ObservedRecordingRepository(temporaryDirectory);
  });

  tearDown(() => temporaryDirectory.deleteSync(recursive: true));

  Widget scoped(Widget child) {
    return DependenciesScope(
      dependencies: AppDependencies(
        createPoseCamera: () => camera,
        recordings: repository,
        programRepository: FakeProgramRepository(),
        progressRepository: InMemoryProgressRepository(),
        settingsRepository: FakeSettingsRepository(),
        voiceService: FakeVoiceService(),
        soundService: FakeSoundService(),
      ),
      child: child,
    );
  }

  /// A portrait phone, as the screen is used in practice.
  void usePhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  Future<void> fillFields(
    WidgetTester tester,
    String element,
    String label,
  ) async {
    await tester.enterText(find.byType(TextField).at(0), element);
    await tester.enterText(find.byType(TextField).at(1), label);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
  }

  Widget recordingApp() {
    return scoped(
      const MaterialApp(
        locale: Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: RecordingScreen(),
      ),
    );
  }

  testWidgets('recording screen shows record button with semantics label', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    usePhoneSize(tester);
    await tester.pumpWidget(recordingApp());
    await tester.pump();

    expect(find.bySemanticsLabel('Grabar'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'Vista previa de la cámara con el esqueleto '
        'detectado',
      ),
      findsOneWidget,
    );
    expect(camera.isRunning, isTrue);
    semantics.dispose();
  });

  testWidgets('recording screen does not overflow with text scale 2.0', (
    tester,
  ) async {
    usePhoneSize(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(recordingApp());
    await tester.pump();
    camera.emit(buildFrontStance(feetWidthInShoulderWidths: 2, kneeAngle: 130));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Grabar'), findsOneWidget);
  });

  testWidgets('record asks for element and label first', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(recordingApp());
    await tester.pump();

    await tester.tap(find.text('Grabar'));
    await tester.pump();

    expect(
      find.text('Escribe el elemento y la etiqueta antes de grabar.'),
      findsOneWidget,
    );
    expect(find.text('Empieza en 5'), findsNothing);
  });

  testWidgets('countdown, record and stop saves the body points', (
    tester,
  ) async {
    usePhoneSize(tester);
    await tester.pumpWidget(recordingApp());
    await tester.pump();
    await fillFields(tester, 'zenkutsu-dachi', 'correcta');
    await tester.ensureVisible(find.text('De frente'));
    await tester.tap(find.text('De frente'));
    await tester.pump();

    await tester.tap(find.text('Grabar'));
    await tester.pump();
    expect(find.text('Empieza en 5'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Empieza en 1'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();

    final frame = buildFrontStance(
      feetWidthInShoulderWidths: 2,
      kneeAngle: 130,
    );
    camera.emit(frame);
    camera.emit(frame);
    await tester.pump();
    expect(find.text('Grabando: 2 cuadros'), findsOneWidget);
    expect(find.byType(CustomPaint), findsWidgets);

    await tester.runAsync(() async {
      await tester.tap(find.text('Detener y guardar'));
      await repository.saved.future.timeout(const Duration(seconds: 10));
      // Let the screen's continuation after the save run.
      await Future<void>.delayed(Duration.zero);
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    final files = await tester.runAsync(repository.list);
    expect(files, hasLength(1));
    expect(
      files!.single.uri.pathSegments.last,
      startsWith('zenkutsu-dachi__correcta__'),
    );
    expect(find.textContaining('Guardado en'), findsOneWidget);
    expect(find.text('Grabar'), findsOneWidget);
  });

  testWidgets('cancel during countdown records nothing', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(recordingApp());
    await tester.pump();
    await fillFields(tester, 'kiba-dachi', 'correcta');
    await tester.tap(find.text('Grabar'));
    await tester.pump(const Duration(seconds: 2));

    await tester.tap(find.text('Cancelar'));
    await tester.pump(const Duration(seconds: 10));

    expect(find.text('Grabar'), findsOneWidget);
    expect(find.textContaining('Grabando'), findsNothing);
  });

  testWidgets('locks portrait while open and restores it on leaving', (
    tester,
  ) async {
    final orientations = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemChrome.setPreferredOrientations') {
          orientations.add(call.arguments);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    usePhoneSize(tester);
    await tester.pumpWidget(recordingApp());
    await tester.pump();
    expect(orientations, [
      ['DeviceOrientation.portraitUp'],
    ]);

    await tester.pumpWidget(scoped(const SizedBox()));

    expect(orientations.last, []);
  });

  testWidgets('leaving the screen stops the camera', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(recordingApp());
    await tester.pump();
    expect(camera.isRunning, isTrue);

    await tester.pumpWidget(scoped(const SizedBox()));

    expect(camera.isRunning, isFalse);
  });

  testWidgets('app in background releases the camera', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(recordingApp());
    await tester.pump();

    void moveTo(AppLifecycleState state) =>
        tester.binding.handleAppLifecycleStateChanged(state);

    moveTo(AppLifecycleState.inactive);
    await tester.pump();
    expect(camera.isRunning, isTrue, reason: 'permission dialogs are inactive');

    moveTo(AppLifecycleState.hidden);
    moveTo(AppLifecycleState.paused);
    await tester.pump();
    expect(camera.isRunning, isFalse);

    moveTo(AppLifecycleState.hidden);
    moveTo(AppLifecycleState.inactive);
    moveTo(AppLifecycleState.resumed);
    await tester.pump();
    expect(camera.isRunning, isTrue);
  });

  testWidgets('going to background discards the recording', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(recordingApp());
    await tester.pump();
    await fillFields(tester, 'kiba-dachi', 'correcta');
    await tester.tap(find.text('Grabar'));
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    camera.emit(buildFrontStance(feetWidthInShoulderWidths: 2, kneeAngle: 130));
    await tester.pump();
    expect(find.text('Grabando: 1 cuadro'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();

    expect(camera.isRunning, isFalse);
    expect(find.textContaining('Grabando'), findsNothing);
    expect(await tester.runAsync(repository.list), isEmpty);
  });

  testWidgets('settings tab opens recording mode', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('es')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    // Tall, so the whole settings list is built.
    tester.view.physicalSize = const Size(1080, 6000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(scoped(const KarateApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Modo grabación'));
    await tester.pumpAndSettle();

    expect(find.byType(RecordingScreen), findsOneWidget);
    expect(camera.isRunning, isTrue);
  });
}

/// Signals when a save has finished, so tests wait on it instead of on time.
class _ObservedRecordingRepository extends RecordingRepository {
  _ObservedRecordingRepository(super.baseDirectory);

  final Completer<File> saved = Completer<File>();

  @override
  Future<File> save(PoseSequence sequence) async {
    final file = await super.save(sequence);
    saved.complete(file);
    return file;
  }
}
