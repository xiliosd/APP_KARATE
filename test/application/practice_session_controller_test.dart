import 'dart:async';
import 'dart:typed_data';

import 'package:app_karate/application/practice_session_controller.dart';
import 'package:app_karate/data/progress/practice_attempt.dart';
import 'package:app_karate/data/settings/app_settings.dart';
import 'package:app_karate/domain/evaluation/evaluation_result.dart';
import 'package:app_karate/domain/evaluation/posture_evaluator.dart';
import 'package:app_karate/domain/evaluation/strictness.dart';
import 'package:app_karate/domain/pose/landmark_type.dart';
import 'package:app_karate/domain/pose/pose_frame.dart';
import 'package:app_karate/domain/program/body_point.dart';
import 'package:app_karate/domain/program/criterion.dart';
import 'package:app_karate/domain/program/element.dart';
import 'package:app_karate/domain/program/localized_text.dart';
import 'package:app_karate/domain/program/metric.dart';
import 'package:app_karate/l10n/app_localizations.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_pose_camera.dart';
import '../support/fake_sound_service.dart';
import '../support/fake_voice_service.dart';
import '../support/in_memory_progress_repository.dart';
import '../support/synthetic_pose.dart';

const _frameStep = Duration(milliseconds: 100);
const _holdSeconds = 2;

final _performedAt = DateTime.utc(2026, 12, 21, 10);
final _jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]);

Criterion _angle(String id, BodySide side, double target) {
  return Criterion(
    id: id,
    metric: JointAngleMetric(
      BodyPoint(side, BodyJoint.hip),
      BodyPoint(side, BodyJoint.knee),
      BodyPoint(side, BodyJoint.ankle),
    ),
    target: target,
    tolerance: 10,
    weight: 1,
    label: const LocalizedText({'es': 'Rodilla'}),
    correctionWhenLow: const LocalizedText({'es': 'Abre'}),
    correctionWhenHigh: const LocalizedText({'es': 'Dobla'}),
  );
}

KarateElement _element(
  String id,
  String japaneseName,
  CameraView? view,
  List<Criterion> criteria, {
  EvaluationMode evaluation = EvaluationMode.criteria,
}) {
  return KarateElement(
    id: id,
    kind: ElementKind.dachi,
    japaneseName: japaneseName,
    name: LocalizedText({'es': japaneseName}),
    description: const LocalizedText({'es': 'Descripción'}),
    cameraView: view,
    evaluation: evaluation,
    criteria: criteria,
    notChecked: const [],
    components: const [],
    sources: const [],
  );
}

final _zenkutsu = _element(
  'zenkutsu-dachi',
  'Zenkutsu-dachi',
  CameraView.side,
  [
    _angle('front-knee', BodySide.front, 120),
    _angle('back-knee', BodySide.back, 175),
  ],
);

/// A second side-view element, to chain without changing view.
final _kokutsu = _element('kokutsu-dachi', 'Kokutsu-dachi', CameraView.side, [
  _angle('front-knee', BodySide.front, 120),
]);

final _kiba = _element('kiba-dachi', 'Kiba-dachi', CameraView.front, [
  _angle('knees', BodySide.each, 130),
]);

PoseFrame _side(int t, {double frontKnee = 120, Set<LandmarkType>? hidden}) {
  return buildSideStance(
    frontKneeAngle: frontKnee,
    backKneeAngle: 175,
    stanceLengthInShoulderWidths: 2,
    timestampMs: t,
    hidden: hidden ?? const {},
  );
}

PoseFrame _front(int t) {
  return buildFrontStance(
    feetWidthInShoulderWidths: 2,
    kneeAngle: 130,
    timestampMs: t,
  );
}

final _texts = PracticeVoiceTexts(
  ready: 'ready',
  hold: 'hold',
  stop: 'Yame',
  announce: (name) => 'announce $name',
  count: (n) => 'count $n',
  notEvaluable: 'not evaluable',
);

/// Drives a controller with fake services under [FakeAsync]; frames carry
/// the fake clock's time.
class _Harness {
  _Harness(
    this.async, {
    List<KarateElement>? queue,
    AppSettings settings = const AppSettings(holdSeconds: _holdSeconds),
    PracticeVoiceTexts? texts,
    InMemoryProgressRepository? progress,
    Duration savePhotoDelay = Duration.zero,
    Object? discardError,
    void Function()? onHoldEnd,
  }) : progress = progress ?? InMemoryProgressRepository() {
    controller = PracticeSessionController(
      camera: camera,
      voice: voice,
      sound: sound,
      evaluator: const PostureEvaluator(),
      progress: this.progress,
      settings: settings,
      queue: queue ?? [_zenkutsu],
      texts: texts ?? _texts,
      languageCode: 'es',
      savePhoto: (jpeg, number) async {
        if (savePhotoDelay > Duration.zero) {
          await Future<void>.delayed(savePhotoDelay);
        }
        savedPhotos.add(jpeg);
        return 'photos/temp-$number.jpg';
      },
      discardPhoto: (path) async {
        discarded.add(path);
        if (discardError != null) {
          throw discardError;
        }
      },
      clock: () => _performedAt,
      onHoldEnd: onHoldEnd,
    )..addListener(_recordPhase);
    camera.jpeg = _jpeg;
  }

  final FakeAsync async;
  final FakePoseCamera camera = FakePoseCamera();
  final FakeVoiceService voice = FakeVoiceService();
  final FakeSoundService sound = FakeSoundService();
  final InMemoryProgressRepository progress;
  final List<Uint8List> savedPhotos = [];
  final List<String> discarded = [];
  final List<PracticePhase> phases = [];
  late final PracticeSessionController controller;

  int get nowMs => async.elapsed.inMilliseconds;

  void _recordPhase() {
    if (phases.isEmpty || phases.last != controller.phase) {
      phases.add(controller.phase);
    }
  }

  void start() {
    controller.start();
    async.flushMicrotasks();
  }

  /// Emits [count] frames built by [pose], one every 100 ms.
  void play(int count, PoseFrame? Function(int t) pose) {
    for (var i = 0; i < count; i++) {
      final frame = pose(nowMs);
      if (frame != null) {
        camera.emit(frame);
      }
      async.elapse(_frameStep);
    }
  }

  /// Gets past placement with 15 good frames of [pose].
  void place([PoseFrame Function(int t) pose = _defaultSide]) {
    for (var i = 0; i < PracticeSessionController.placementFrames; i++) {
      camera.emit(pose(nowMs));
      async.flushMicrotasks();
    }
  }

  /// Runs the countdown, then holds [pose] until the session moves on.
  void countdownAndHold(PoseFrame? Function(int t) pose) {
    async.elapse(const Duration(seconds: 3));
    expect(controller.phase, PracticePhase.holding);
    play(_holdSeconds * 10 + 1, pose);
    async.flushMicrotasks();
  }
}

PoseFrame _defaultSide(int t) => _side(t);

void main() {
  test('waits in placement until body in frame with correct view', () {
    fakeAsync((async) {
      final harness = _Harness(async)..start();
      final controller = harness.controller;
      expect(harness.camera.isRunning, isTrue);
      expect(controller.phase, PracticePhase.placement);

      for (var i = 0; i < 14; i++) {
        harness.camera.emit(_side(i));
      }
      async.flushMicrotasks();
      expect(controller.phase, PracticePhase.placement);
      expect(controller.bodyInFrame, isTrue);

      // A frame with a hidden ankle breaks the run of good frames.
      harness.camera.emit(_side(15, hidden: {LandmarkType.rightAnkle}));
      async.flushMicrotasks();
      expect(controller.bodyInFrame, isFalse);
      expect(controller.lastFrame?.timestampMs, 15);

      for (var i = 0; i < 14; i++) {
        harness.camera.emit(_side(20 + i));
      }
      async.flushMicrotasks();
      expect(controller.phase, PracticePhase.placement);
      expect(harness.voice.spoken, isEmpty);

      harness.camera.emit(_side(40));
      async.flushMicrotasks();
      expect(
        harness.phases,
        containsAllInOrder([PracticePhase.placement, PracticePhase.announcing]),
      );
      expect(harness.voice.spoken.first, 'ready');
      expect(harness.voice.languageCodes.first, 'es');
    });
  });

  test('wrong view keeps placement', () {
    fakeAsync((async) {
      final harness = _Harness(async)..start();

      harness.play(40, _front);

      expect(harness.controller.phase, PracticePhase.placement);
      expect(harness.controller.bodyInFrame, isFalse);
      expect(harness.voice.spoken, isEmpty);
    });
  });

  test(
    'announces element then counts down 3 2 1 and says yame after hold seconds',
    () {
      fakeAsync((async) {
        final harness = _Harness(async)
          ..start()
          ..place();
        final controller = harness.controller;
        final spoken = harness.voice.spoken;

        expect(spoken, ['ready', 'announce Zenkutsu-dachi', 'count 3']);
        expect(controller.phase, PracticePhase.countdown);
        expect(controller.countdownValue, 3);

        async.elapse(const Duration(seconds: 1));
        expect(controller.countdownValue, 2);
        expect(spoken.last, 'count 2');
        async.elapse(const Duration(seconds: 1));
        expect(controller.countdownValue, 1);
        expect(spoken.last, 'count 1');
        async.elapse(const Duration(seconds: 1));
        expect(controller.phase, PracticePhase.holding);
        expect(spoken.last, 'hold');

        harness.play(_holdSeconds * 10 - 1, _defaultSide);
        expect(controller.phase, PracticePhase.holding);
        expect(spoken, isNot(contains('Yame')));

        harness.play(1, _defaultSide);
        async.flushMicrotasks();
        expect(spoken, contains('Yame'));
        expect(
          harness.phases,
          containsAllInOrder([
            PracticePhase.announcing,
            PracticePhase.countdown,
            PracticePhase.holding,
            PracticePhase.evaluating,
            PracticePhase.review,
          ]),
        );
      });
    },
  );

  test('evaluated repetition saves attempt with score and failed criteria', () {
    fakeAsync((async) {
      final harness = _Harness(async)
        ..start()
        ..place()
        ..countdownAndHold((t) => _side(t, frontKnee: 150));

      final saved = harness.progress.saved.single;
      expect(saved.elementId, 'zenkutsu-dachi');
      expect(saved.performedAt, _performedAt);
      expect(saved.score, lessThan(100));
      expect(saved.failedCriterionIds, ['front-knee']);
      expect(saved.photoPath, 'photos/temp-1.jpg');
      expect(harness.savedPhotos.single, _jpeg);

      final outcome = harness.controller.outcomes.single;
      expect(outcome.element, same(_zenkutsu));
      final result = outcome.result as Evaluated;
      expect(result.score, saved.score);
      expect(outcome.photo, _jpeg);
      expect(outcome.frame, isNotNull);
      expect(outcome.saved, isTrue);
      expect(harness.controller.phase, PracticePhase.review);
      expect(harness.voice.spoken, isNot(contains('not evaluable')));
    });
  });

  test('not evaluable repetition saves nothing and says notEvaluable', () {
    fakeAsync((async) {
      final harness = _Harness(async)
        ..start()
        ..place()
        ..countdownAndHold((t) => null);

      expect(harness.progress.saved, isEmpty);
      expect(harness.savedPhotos, isEmpty);
      final outcome = harness.controller.outcomes.single;
      expect(
        (outcome.result as NotEvaluable).reason,
        NotEvaluableReason.tooFewFrames,
      );
      expect(outcome.saved, isFalse);
      expect(harness.voice.spoken.last, 'not evaluable');
      expect(harness.controller.phase, PracticePhase.review);
    });
  });

  test('queue of two runs both then enters review with two outcomes', () {
    fakeAsync((async) {
      final harness = _Harness(async, queue: [_zenkutsu, _kiba])
        ..start()
        ..place()
        ..countdownAndHold(_defaultSide);
      final controller = harness.controller;

      // A new camera view: back to placement until the camera sees the
      // practitioner from the front, still without touching the phone.
      expect(controller.current, same(_kiba));
      expect(controller.phase, PracticePhase.placement);
      expect(controller.bodyInFrame, isFalse);
      expect(harness.voice.spoken, isNot(contains('announce Kiba-dachi')));
      expect(controller.outcomes, hasLength(1));

      harness.place(_front);
      expect(controller.phase, PracticePhase.countdown);
      expect(
        harness.voice.spoken.where((text) => text == 'ready'),
        hasLength(2),
      );
      expect(harness.voice.spoken, contains('announce Kiba-dachi'));
      harness.countdownAndHold(_front);

      expect(controller.phase, PracticePhase.review);
      expect(controller.outcomes.map((outcome) => outcome.element.id), [
        'zenkutsu-dachi',
        'kiba-dachi',
      ]);
      expect(
        controller.outcomes.map((outcome) => outcome.result),
        everyElement(isA<Evaluated>()),
      );
      expect(harness.progress.saved.map((attempt) => attempt.score), [
        100,
        100,
      ]);
      expect(harness.progress.saved.map((attempt) => attempt.photoPath), [
        'photos/temp-1.jpg',
        'photos/temp-2.jpg',
      ]);
    });
  });

  test('review releases the camera and repeat goes back to placement', () {
    fakeAsync((async) {
      final harness = _Harness(async, queue: [_zenkutsu, _kiba])
        ..start()
        ..place()
        ..countdownAndHold(_defaultSide)
        ..place(_front)
        ..countdownAndHold(_front);
      final controller = harness.controller;
      expect(controller.phase, PracticePhase.review);
      // Nobody stands in front of the camera while reading the summary.
      expect(harness.camera.isRunning, isFalse);
      expect(harness.camera.isDisposed, isFalse);

      controller.repeatCurrent(element: _zenkutsu);
      async.flushMicrotasks();
      // The practitioner touched the phone: they must walk back into frame
      // before anything is judged.
      expect(controller.current, same(_zenkutsu));
      expect(controller.phase, PracticePhase.placement);
      expect(controller.bodyInFrame, isFalse);
      expect(harness.camera.isRunning, isTrue);
      expect(harness.camera.startCount, 2);
      expect(harness.voice.spoken.last, isNot('count 3'));

      // Stepping in: frames that are not yet the stance do not start it.
      harness.play(5, _front);
      expect(controller.phase, PracticePhase.placement);
      harness.place();
      expect(controller.phase, PracticePhase.countdown);
      harness.countdownAndHold(_defaultSide);

      expect(controller.phase, PracticePhase.review);
      expect(harness.camera.isRunning, isFalse);
      expect(controller.outcomes.map((outcome) => outcome.element.id), [
        'zenkutsu-dachi',
        'kiba-dachi',
        'zenkutsu-dachi',
      ]);
      expect(harness.progress.saved, hasLength(3));

      // Without an element it repeats the current one.
      controller.repeatCurrent();
      async.flushMicrotasks();
      expect(controller.phase, PracticePhase.placement);
      harness
        ..place()
        ..countdownAndHold(_defaultSide);
      expect(controller.outcomes.last.element, same(_zenkutsu));

      controller.next();
      async.flushMicrotasks();
      expect(controller.phase, PracticePhase.finished);
      expect(harness.camera.isRunning, isFalse);
      expect(harness.camera.isDisposed, isTrue);
    });
  });

  test('repeat that cannot reopen the camera finishes with a failure', () {
    fakeAsync((async) {
      final harness = _Harness(async)
        ..start()
        ..place()
        ..countdownAndHold(_defaultSide);
      harness.camera.startError = StateError('camera busy');

      harness.controller.repeatCurrent();
      async.flushMicrotasks();

      expect(harness.controller.phase, PracticePhase.finished);
      expect(harness.controller.failure, isStateError);
      expect(harness.camera.isDisposed, isTrue);
    });
  });

  test('cancel while the camera reopens for a repeat stays finished', () {
    fakeAsync((async) {
      final harness = _Harness(async)
        ..start()
        ..place()
        ..countdownAndHold(_defaultSide);
      harness.camera.startDelay = const Duration(seconds: 1);

      harness.controller.repeatCurrent();
      harness.controller.cancel();
      async.elapse(const Duration(seconds: 2));

      expect(harness.controller.phase, PracticePhase.finished);
      expect(harness.controller.failure, isNull);
    });
  });

  test('repeatCurrent rejects an element outside the queue', () {
    fakeAsync((async) {
      final harness = _Harness(async)
        ..start()
        ..place()
        ..countdownAndHold(_defaultSide);

      expect(
        () => harness.controller.repeatCurrent(element: _kiba),
        throwsArgumentError,
      );
    });
  });

  test('repeatCurrent and next outside review are rejected', () {
    fakeAsync((async) {
      final harness = _Harness(async)..start();

      expect(harness.controller.repeatCurrent, throwsStateError);
      expect(harness.controller.next, throwsStateError);
    });
  });

  test('cancel during holding stops camera and saves nothing', () {
    fakeAsync((async) {
      final harness = _Harness(async)
        ..start()
        ..place();
      final controller = harness.controller;
      async.elapse(const Duration(seconds: 3));
      harness.play(_holdSeconds * 5, _defaultSide);
      expect(controller.phase, PracticePhase.holding);

      controller.cancel();
      async.flushMicrotasks();

      expect(controller.phase, PracticePhase.finished);
      expect(harness.camera.isRunning, isFalse);
      expect(harness.camera.isDisposed, isTrue);
      expect(harness.voice.stopCount, 1);

      // Late frames and timers change nothing.
      harness.play(50, _defaultSide);
      expect(controller.phase, PracticePhase.finished);
      expect(harness.progress.saved, isEmpty);
      expect(harness.savedPhotos, isEmpty);
      expect(controller.outcomes, isEmpty);
      expect(harness.voice.spoken, isNot(contains('Yame')));
    });
  });

  test('cancel keeps attempts of finished repetitions', () {
    fakeAsync((async) {
      final harness = _Harness(async, queue: [_zenkutsu, _kiba])
        ..start()
        ..place()
        ..countdownAndHold(_defaultSide)
        ..place(_front);
      async.elapse(const Duration(seconds: 3));
      harness.play(5, _front);
      expect(harness.controller.phase, PracticePhase.holding);

      harness.controller.cancel();
      async.flushMicrotasks();
      harness.play(50, _front);

      expect(harness.progress.saved.single.elementId, 'zenkutsu-dachi');
      expect(harness.controller.phase, PracticePhase.finished);
    });
  });

  test('cancel during evaluation saves nothing', () {
    fakeAsync((async) {
      final harness = _Harness(async)
        ..start()
        ..place();
      // The photo is still being encoded when the hold ends.
      harness.camera.captureDelay = const Duration(seconds: 5);
      harness.countdownAndHold(_defaultSide);
      expect(harness.controller.phase, PracticePhase.evaluating);

      harness.controller.cancel();
      async.elapse(const Duration(seconds: 10));

      expect(harness.progress.saved, isEmpty);
      expect(harness.savedPhotos, isEmpty);
      expect(harness.controller.outcomes, isEmpty);
      expect(harness.controller.phase, PracticePhase.finished);
    });
  });

  test('cancel twice and cancel before start are harmless', () {
    fakeAsync((async) {
      final harness = _Harness(async);
      harness.controller.cancel();
      harness.controller.cancel();
      async.flushMicrotasks();

      expect(harness.controller.phase, PracticePhase.finished);
      expect(harness.camera.isDisposed, isTrue);
      expect(harness.voice.stopCount, 1);
    });
  });

  test('voice disabled speaks nothing', () {
    fakeAsync((async) {
      final harness =
          _Harness(
              async,
              queue: [_zenkutsu],
              settings: const AppSettings(
                holdSeconds: _holdSeconds,
                voiceEnabled: false,
              ),
            )
            ..start()
            ..place()
            ..countdownAndHold((t) => null);
      harness.controller.repeatCurrent();
      async.flushMicrotasks();
      harness.controller.cancel();
      async.flushMicrotasks();

      expect(harness.voice.callCount, 0);
      expect(harness.controller.outcomes, hasLength(1));
    });
  });

  test('photo timestamp is used as representative frame', () {
    fakeAsync((async) {
      final harness = _Harness(async)
        ..start()
        ..place();
      int? photoTimestamp;
      harness.camera.onCapture = () {
        photoTimestamp = harness.controller.lastFrame!.timestampMs;
      };
      final holdStart = async.elapsed.inMilliseconds + 3000;

      harness.countdownAndHold(_defaultSide);

      // Identical frames: without the photo time the first settled frame
      // would be chosen.
      expect(harness.camera.captureCount, 1);
      expect(photoTimestamp, greaterThan(holdStart + 800));
      expect(photoTimestamp, lessThanOrEqualTo(holdStart + 1000));
      expect(
        harness.controller.outcomes.single.frame!.timestampMs,
        photoTimestamp,
      );
      expect(harness.controller.outcomes.single.photo, _jpeg);
    });
  });

  test('a photo taken out of view is dropped; the skeleton stays', () {
    fakeAsync((async) {
      final harness = _Harness(async)
        ..start()
        ..place();
      final holdStart = async.elapsed.inMilliseconds + 3000;

      // The last frame before the photo (half of a 2 s hold) is seen from
      // the front: that picture would not match the judged skeleton.
      harness.countdownAndHold(
        (t) => t == holdStart + 900 ? _front(t) : _side(t),
      );

      final outcome = harness.controller.outcomes.single;
      expect(outcome.result, isA<Evaluated>());
      expect(outcome.photo, isNull);
      expect(outcome.frame, isNotNull);
      expect(outcome.frame!.timestampMs, isNot(holdStart + 900));
      expect(harness.savedPhotos, isEmpty);
      expect(harness.progress.saved.single.photoPath, isNull);
    });
  });

  test('end of the hold is signalled even with the voice off', () {
    fakeAsync((async) {
      var signals = 0;
      int? signalPhaseIndex;
      late _Harness harness;
      harness =
          _Harness(
              async,
              settings: const AppSettings(
                holdSeconds: _holdSeconds,
                voiceEnabled: false,
              ),
              onHoldEnd: () {
                signals++;
                signalPhaseIndex = harness.phases.length;
              },
            )
            ..start()
            ..place();
      async.elapse(const Duration(seconds: 3));
      harness.play(_holdSeconds * 10 - 1, _defaultSide);
      expect(signals, 0);

      harness.play(2, _defaultSide);

      expect(signals, 1);
      expect(harness.phases[signalPhaseIndex! - 1], PracticePhase.evaluating);
      expect(harness.voice.callCount, 0);
    });
  });

  group('dojo sounds', () {
    const gong = FakeSoundService.gong;
    const hyoshigi = FakeSoundService.hyoshigi;
    const voiceOff = AppSettings(
      holdSeconds: _holdSeconds,
      voiceEnabled: false,
    );

    test('sounds are warmed up once when the session starts', () {
      fakeAsync((async) {
        final harness = _Harness(async);
        expect(harness.sound.warmUpCount, 0);

        harness
          ..start()
          ..place()
          ..countdownAndHold(_defaultSide);

        expect(harness.sound.warmUpCount, 1);
      });
    });

    test('no warm-up when sounds are disabled', () {
      fakeAsync((async) {
        final harness = _Harness(
          async,
          settings: const AppSettings(
            holdSeconds: _holdSeconds,
            soundsEnabled: false,
          ),
        )..start();

        expect(harness.sound.warmUpCount, 0);
      });
    });

    test('cancel during the hold plays no gong', () {
      fakeAsync((async) {
        final harness = _Harness(async, settings: voiceOff)
          ..start()
          ..place();
        async.elapse(const Duration(seconds: 3));
        expect(harness.controller.phase, PracticePhase.holding);
        harness.play(5, _defaultSide);

        harness.controller.cancel();
        async.elapse(const Duration(seconds: 10));

        expect(harness.sound.played, [hyoshigi, hyoshigi, hyoshigi]);
      });
    });

    test('end of the hold plays the gong with the voice on, no hyoshigi', () {
      fakeAsync((async) {
        final harness = _Harness(async)
          ..start()
          ..place();
        async.elapse(const Duration(seconds: 3));
        harness.play(_holdSeconds * 10 - 1, _defaultSide);
        expect(harness.sound.played, isEmpty);

        harness.play(2, _defaultSide);
        async.flushMicrotasks();

        expect(harness.sound.played, [gong]);
        expect(harness.voice.spoken, contains('count 3'));
      });
    });

    test('voice off: a hyoshigi on each count, then the gong', () {
      fakeAsync((async) {
        var haptics = 0;
        final harness =
            _Harness(async, settings: voiceOff, onHoldEnd: () => haptics++)
              ..start()
              ..place();
        expect(harness.controller.phase, PracticePhase.countdown);
        expect(harness.sound.played, [hyoshigi]);

        async.elapse(PracticeSessionController.countdownStep);
        expect(harness.sound.played, [hyoshigi, hyoshigi]);
        async.elapse(PracticeSessionController.countdownStep);
        expect(harness.sound.played, [hyoshigi, hyoshigi, hyoshigi]);

        async.elapse(PracticeSessionController.countdownStep);
        expect(harness.controller.phase, PracticePhase.holding);
        harness.play(_holdSeconds * 10 + 1, _defaultSide);
        async.flushMicrotasks();

        expect(harness.sound.played, [hyoshigi, hyoshigi, hyoshigi, gong]);
        expect(haptics, 1);
        expect(harness.voice.callCount, 0);
      });
    });

    test('sounds off: neither gong nor hyoshigi, the vibration stays', () {
      fakeAsync((async) {
        var haptics = 0;
        final harness =
            _Harness(
                async,
                settings: voiceOff.copyWith(soundsEnabled: false),
                onHoldEnd: () => haptics++,
              )
              ..start()
              ..place()
              ..countdownAndHold(_defaultSide);

        expect(harness.controller.phase, PracticePhase.review);
        expect(harness.sound.played, isEmpty);
        expect(haptics, 1);
      });
    });

    test('cancel during the countdown plays no further sounds', () {
      fakeAsync((async) {
        final harness = _Harness(async, settings: voiceOff)
          ..start()
          ..place();
        async.elapse(PracticeSessionController.countdownStep);
        expect(harness.sound.played, [hyoshigi, hyoshigi]);

        harness.controller.cancel();
        async.elapse(const Duration(seconds: 10));

        expect(harness.sound.played, [hyoshigi, hyoshigi]);
      });
    });

    for (final synchronous in [false, true]) {
      test('a failing sound does not stop the session '
          '(synchronous: $synchronous)', () {
        fakeAsync((async) {
          final harness = _Harness(async, settings: voiceOff);
          harness.sound
            ..error = StateError('no audio track')
            ..failSynchronously = synchronous;
          harness
            ..start()
            ..place()
            ..countdownAndHold(_defaultSide);

          expect(harness.controller.phase, PracticePhase.review);
          expect(harness.controller.failure, isNull);
          expect(harness.sound.played, [hyoshigi, hyoshigi, hyoshigi, gong]);
        });
      });
    }
  });

  test('a failing end-of-hold signal does not stop the session', () {
    fakeAsync((async) {
      final harness =
          _Harness(async, onHoldEnd: () => throw StateError('no vibrator'))
            ..start()
            ..place()
            ..countdownAndHold(_defaultSide);

      expect(harness.controller.phase, PracticePhase.review);
      expect(harness.controller.failure, isNull);
    });
  });

  test('failed photo capture still saves the attempt without photo', () {
    fakeAsync((async) {
      final harness = _Harness(async)
        ..start()
        ..place();
      harness.camera.captureError = StateError('no image');

      harness.countdownAndHold(_defaultSide);

      expect(harness.progress.saved.single.photoPath, isNull);
      expect(harness.controller.outcomes.single.photo, isNull);
    });
  });

  test('frame errors are ignored and placement continues', () {
    fakeAsync((async) {
      final harness = _Harness(async)..start();

      harness.camera.emitError(StateError('detector failed'));
      harness.place();

      expect(harness.controller.phase, isNot(PracticePhase.placement));
    });
  });

  test('start fails when the camera cannot open', () {
    fakeAsync((async) {
      final harness = _Harness(async);
      harness.camera.dispose();
      async.flushMicrotasks();

      Object? error;
      harness.controller.start().catchError((Object e) => error = e);
      async.flushMicrotasks();

      expect(error, isStateError);
      expect(harness.controller.phase, PracticePhase.finished);
    });
  });

  test('start twice is rejected', () {
    fakeAsync((async) {
      final harness = _Harness(async)..start();

      Object? error;
      harness.controller.start().catchError((Object e) => error = e);
      async.flushMicrotasks();

      expect(error, isStateError);
      expect(harness.camera.startCount, 1);
    });
  });

  test('same camera view chains straight to the next element', () {
    fakeAsync((async) {
      final harness = _Harness(async, queue: [_zenkutsu, _kokutsu])
        ..start()
        ..place()
        ..countdownAndHold(_defaultSide);
      final controller = harness.controller;

      expect(controller.current, same(_kokutsu));
      expect(controller.phase, PracticePhase.countdown);
      expect(
        harness.phases.where((phase) => phase == PracticePhase.placement),
        hasLength(1),
      );
      expect(
        harness.voice.spoken.where((text) => text == 'ready'),
        hasLength(1),
      );
      harness.countdownAndHold(_defaultSide);
      expect(controller.phase, PracticePhase.review);
      expect(controller.outcomes, hasLength(2));
    });
  });

  test('temporary photo is discarded after the attempt is saved', () {
    fakeAsync((async) {
      final harness = _Harness(async)
        ..start()
        ..place()
        ..countdownAndHold(_defaultSide);

      expect(harness.progress.saved.single.photoPath, 'photos/temp-1.jpg');
      expect(harness.discarded, ['photos/temp-1.jpg']);
    });
  });

  test('temporary photo is discarded when the save fails', () {
    fakeAsync((async) {
      final harness = _Harness(async, progress: _FailingProgressRepository())
        ..start()
        ..place()
        ..countdownAndHold(_defaultSide);

      expect(harness.discarded, ['photos/temp-1.jpg']);
      expect(harness.controller.outcomes.single.saved, isFalse);
      expect(harness.controller.phase, PracticePhase.review);
    });
  });

  test('temporary photo is discarded when cancelled before saving', () {
    fakeAsync((async) {
      final harness =
          _Harness(async, savePhotoDelay: const Duration(seconds: 5))
            ..start()
            ..place()
            ..countdownAndHold(_defaultSide);
      expect(harness.controller.phase, PracticePhase.evaluating);

      harness.controller.cancel();
      async.elapse(const Duration(seconds: 10));

      expect(harness.progress.saved, isEmpty);
      expect(harness.discarded, ['photos/temp-1.jpg']);
      expect(harness.controller.outcomes, isEmpty);
    });
  });

  test('cancel during a save already started keeps that attempt', () {
    fakeAsync((async) {
      final progress = _DelayedProgressRepository();
      final harness = _Harness(async, progress: progress)
        ..start()
        ..place()
        ..countdownAndHold(_defaultSide);
      expect(progress.pending, isNotNull);

      harness.controller.cancel();
      async.flushMicrotasks();
      progress.pending!.complete();
      async.elapse(const Duration(seconds: 5));

      // The documented guarantee: only a save that had already begun stays.
      expect(progress.saved, hasLength(1));
      expect(harness.discarded, ['photos/temp-1.jpg']);
      expect(harness.controller.outcomes, isEmpty);
      expect(harness.controller.phase, PracticePhase.finished);
    });
  });

  test('an unexpected error finishes the session and frees the camera', () {
    fakeAsync((async) {
      final failingTexts = PracticeVoiceTexts(
        ready: 'ready',
        hold: 'hold',
        stop: 'Yame',
        announce: (name) => throw StateError('broken text'),
        count: (n) => 'count $n',
        notEvaluable: 'not evaluable',
      );
      final harness = _Harness(async, texts: failingTexts)
        ..start()
        ..place();

      expect(harness.controller.phase, PracticePhase.finished);
      expect(harness.controller.failure, isStateError);
      expect(harness.camera.isDisposed, isTrue);
      expect(harness.voice.stopCount, 1);
    });
  });

  test('dispose releases the camera without notifying listeners', () {
    fakeAsync((async) {
      final harness = _Harness(async)
        ..start()
        ..place();
      var notified = false;
      harness.controller
        ..addListener(() => notified = true)
        ..dispose();
      async.flushMicrotasks();

      expect(notified, isFalse);
      expect(harness.camera.isDisposed, isTrue);
      async.elapse(const Duration(seconds: 10));
      expect(harness.progress.saved, isEmpty);
    });
  });

  test('a failing voice engine still finishes and frees the camera', () {
    fakeAsync((async) {
      final harness = _Harness(async)..start();
      harness.voice.error = StateError('engine gone');

      harness.place();

      expect(harness.controller.phase, PracticePhase.finished);
      expect(harness.controller.failure, isStateError);
      expect(harness.voice.stopCount, 1);
      expect(harness.camera.isRunning, isFalse);
      expect(harness.camera.isDisposed, isTrue);
    });
  });

  test('a camera that fails to dispose does not break cancel or dispose', () {
    fakeAsync((async) {
      final harness = _Harness(async)..start();
      harness.camera.disposeError = StateError('dispose failed');
      harness.voice.error = StateError('engine gone');

      Object? error;
      harness.controller.cancel().catchError((Object e) => error = e);
      async.flushMicrotasks();

      expect(error, isNull);
      expect(harness.controller.phase, PracticePhase.finished);

      final other = _Harness(async)..start();
      other.camera.disposeError = StateError('dispose failed');
      other.controller.dispose();
      async.flushMicrotasks();
    });
  });

  test('a failing discardPhoto does not stop the session', () {
    fakeAsync((async) {
      final harness = _Harness(async, discardError: StateError('busy file'))
        ..start()
        ..place()
        ..countdownAndHold(_defaultSide);

      expect(harness.progress.saved, hasLength(1));
      expect(harness.controller.phase, PracticePhase.review);
      expect(harness.controller.failure, isNull);
    });
  });

  test('queue must hold evaluable elements', () {
    PracticeSessionController build(List<KarateElement> queue) {
      return PracticeSessionController(
        camera: FakePoseCamera(),
        voice: FakeVoiceService(),
        sound: FakeSoundService(),
        evaluator: const PostureEvaluator(),
        progress: InMemoryProgressRepository(),
        settings: const AppSettings(),
        queue: queue,
        texts: _texts,
        languageCode: 'es',
      );
    }

    expect(() => build([]), throwsArgumentError);
    expect(
      () => build([_element('kata', 'Heian', null, const [])]),
      throwsArgumentError,
    );
    expect(
      () => build([
        _element(
          'x',
          'X',
          CameraView.side,
          _zenkutsu.criteria,
          evaluation: EvaluationMode.none,
        ),
      ]),
      throwsArgumentError,
    );
  });

  test('strictness from settings reaches the evaluator', () {
    fakeAsync((async) {
      // 132° is within 10 × 1.5 of the 120° target but not within 10.
      final flexible =
          _Harness(
              async,
              settings: const AppSettings(
                holdSeconds: _holdSeconds,
                strictness: Strictness.flexible,
              ),
            )
            ..start()
            ..place()
            ..countdownAndHold((t) => _side(t, frontKnee: 132));

      expect(flexible.progress.saved.single.score, 100);
    });
  });

  test('voice texts come from the localizations', () {
    final spanish = PracticeVoiceTexts.fromLocalizations(
      lookupAppLocalizations(const Locale('es')),
    );
    final english = PracticeVoiceTexts.fromLocalizations(
      lookupAppLocalizations(const Locale('en')),
    );

    expect(spanish.stop, 'Yame');
    expect(english.stop, 'Yame');
    expect(spanish.announce('Zenkutsu-dachi'), contains('Zenkutsu-dachi'));
    expect(english.count(3), contains('3'));
    for (final texts in [spanish, english]) {
      expect([
        texts.ready,
        texts.hold,
        texts.notEvaluable,
      ], everyElement(isNotEmpty));
    }
    expect(spanish.ready, isNot(english.ready));
  });
}

class _FailingProgressRepository extends InMemoryProgressRepository {
  @override
  Future<int> saveAttempt(PracticeAttempt attempt) async {
    throw StateError('database closed');
  }
}

/// Holds each save until [pending] is completed.
class _DelayedProgressRepository extends InMemoryProgressRepository {
  Completer<void>? pending;

  @override
  Future<int> saveAttempt(PracticeAttempt attempt) async {
    pending = Completer<void>();
    await pending!.future;
    return super.saveAttempt(attempt);
  }
}
