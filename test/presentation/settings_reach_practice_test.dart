import 'package:app_karate/app.dart';
import 'package:app_karate/dependencies_scope.dart';
import 'package:app_karate/domain/evaluation/evaluation_result.dart';
import 'package:app_karate/domain/evaluation/posture_evaluator.dart';
import 'package:app_karate/domain/evaluation/strictness.dart';
import 'package:app_karate/domain/pose/pose_frame.dart';
import 'package:app_karate/domain/program/element.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_sound_service.dart';
import '../support/screen_harness.dart';
import '../support/synthetic_pose.dart';

class _SpyEvaluator extends PostureEvaluator {
  final List<Strictness> strictnesses = [];

  @override
  EvaluationResult evaluate(
    List<PoseFrame> frames,
    KarateElement element,
    Strictness strictness, {
    int? representativeTimestampMs,
  }) {
    strictnesses.add(strictness);
    return super.evaluate(frames, element, strictness);
  }
}

/// Settings changed on the Settings screen must govern the next practice.
void main() {
  late _SpyEvaluator spy;
  late ScreenHarness harness;
  var elapsedMs = 0;

  /// Sets strictness and hold time through the UI, then opens practice.
  Future<void> setUpAndOpenPractice(
    WidgetTester tester, {
    required double sliderDrag,
    bool turnSoundsOff = false,
  }) async {
    spy = _SpyEvaluator();
    harness = ScreenHarness(evaluator: spy);
    elapsedMs = 0;
    tester.view.physicalSize = const Size(1080, 6000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.localesTestValue = const [Locale('es')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(
      DependenciesScope(
        dependencies: harness.dependencies,
        child: const KarateApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Estricta'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Slider), Offset(sliderDrag, 0));
    await tester.pumpAndSettle();
    if (turnSoundsOff) {
      await tester.tap(find.text('Sonidos (gong)'));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('Programa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10º kyu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Practicar este grado'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  /// Plays [steps] steps of 100 ms with a correct side stance in view.
  Future<void> play(WidgetTester tester, int steps) async {
    for (var i = 0; i < steps; i++) {
      harness.camera.emit(
        buildSideStance(
          frontKneeAngle: 95,
          backKneeAngle: 175,
          stanceLengthInShoulderWidths: 2.0,
          timestampMs: elapsedMs,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      elapsedMs += 100;
    }
  }

  testWidgets('strictness and a 2 s hold from Settings reach the practice', (
    tester,
  ) async {
    await setUpAndOpenPractice(tester, sliderDrag: -2000);
    expect(harness.settingsRepository.settings.holdSeconds, 2);
    expect(harness.settingsRepository.settings.strictness, Strictness.strict);

    // Placement, 3 s countdown and a 2 s hold fit in this time.
    await play(tester, 16 + 60);

    expect(spy.strictnesses, [Strictness.strict]);
  });

  testWidgets('a 10 s hold from Settings is still holding after 7 s', (
    tester,
  ) async {
    await setUpAndOpenPractice(tester, sliderDrag: 2000);
    expect(harness.settingsRepository.settings.holdSeconds, 10);

    await play(tester, 16 + 60);

    expect(spy.strictnesses, isEmpty);
    expect(find.text('Mantén la postura'), findsOneWidget);
  });

  testWidgets('the hold ends with the gong when sounds are on', (tester) async {
    await setUpAndOpenPractice(tester, sliderDrag: -2000);

    await play(tester, 16 + 60);

    expect(spy.strictnesses, hasLength(1));
    expect(harness.sound.played, [FakeSoundService.gong]);
  });

  testWidgets('sounds turned off in Settings silence the gong', (tester) async {
    await setUpAndOpenPractice(tester, sliderDrag: -2000, turnSoundsOff: true);
    expect(harness.settingsRepository.settings.soundsEnabled, isFalse);

    await play(tester, 16 + 60);

    expect(spy.strictnesses, hasLength(1));
    expect(harness.sound.played, isEmpty);
  });
}
