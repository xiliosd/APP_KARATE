import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/pose/pose_camera.dart';
import '../data/progress/practice_attempt.dart';
import '../data/progress/progress_repository.dart';
import '../data/settings/app_settings.dart';
import '../data/sound/sound_service.dart';
import '../data/voice/voice_service.dart';
import '../domain/evaluation/body_geometry.dart';
import '../domain/evaluation/evaluation_result.dart';
import '../domain/evaluation/posture_evaluator.dart';
import '../domain/pose/pose_frame.dart';
import '../domain/program/element.dart';
import '../l10n/app_localizations.dart';

/// Where a practice session is; see [PracticeSessionController].
enum PracticePhase {
  placement,
  announcing,
  countdown,
  holding,
  evaluating,
  review,
  finished,
}

/// What the session says aloud, in the app's language.
class PracticeVoiceTexts {
  const PracticeVoiceTexts({
    required this.ready,
    required this.hold,
    required this.stop,
    required this.announce,
    required this.count,
    required this.notEvaluable,
  });

  factory PracticeVoiceTexts.fromLocalizations(AppLocalizations strings) {
    return PracticeVoiceTexts(
      ready: strings.practiceVoiceReady,
      hold: strings.practiceVoiceHold,
      stop: strings.practiceVoiceStop,
      announce: strings.practiceVoiceAnnounce,
      count: strings.practiceVoiceCount,
      notEvaluable: strings.practiceVoiceNotEvaluable,
    );
  }

  final String ready;
  final String hold;

  /// "Yame": the dojo's command to stop.
  final String stop;
  final String Function(String japaneseName) announce;
  final String Function(int n) count;

  /// A fixed sentence; the screen shows the reason.
  final String notEvaluable;
}

/// The result of one held repetition, for the review.
class RepetitionOutcome {
  const RepetitionOutcome({
    required this.element,
    required this.result,
    this.frame,
    this.photo,
    this.saved = false,
  });

  final KarateElement element;
  final EvaluationResult result;

  /// The representative frame for an evaluated repetition (the photo's own
  /// frame whenever there is a photo); otherwise the frame seen when the
  /// photo was taken, if any.
  final PoseFrame? frame;

  /// JPEG taken halfway through the hold; it never leaves the phone.
  final Uint8List? photo;

  /// Whether the attempt reached the progress history.
  final bool saved;
}

/// Writes [jpeg] to a temporary file and returns its path; the progress
/// repository then copies it to its own storage. [repetitionNumber] is
/// unique within the session so files do not overwrite each other.
typedef SavePhoto = Future<String> Function(
  Uint8List jpeg,
  int repetitionNumber,
);

/// Runs a hands-free practice session over a queue of stances:
///
/// `placement` (until the body is in frame) → `announcing` → `countdown`
/// (3, 2, 1) → `holding` → `evaluating` → the next element's `announcing`,
/// or `review` when the queue is done → `finished`. [cancel] reaches
/// `finished` from any phase. The camera is off during `review` and comes
/// back, in `placement`, for [repeatCurrent].
///
/// The practitioner stands meters away, so the phone is never touched
/// between elements; the controller chains them by itself.
class PracticeSessionController extends ChangeNotifier {
  PracticeSessionController({
    required this._camera,
    required this._voice,
    required this._sound,
    required this._evaluator,
    required this._progress,
    required this._settings,
    required List<KarateElement> queue,
    required this._texts,
    required this._languageCode,
    this._savePhoto,
    this._discardPhoto,
    this._onHoldEnd,
    DateTime Function()? clock,
  }) : _queue = List.of(queue),
       _clock = clock ?? DateTime.now {
    if (_queue.isEmpty) {
      throw ArgumentError.value(queue, 'queue', 'must not be empty');
    }
    for (final element in _queue) {
      if (element.evaluation != EvaluationMode.criteria ||
          element.cameraView == null ||
          element.criteria.isEmpty) {
        throw ArgumentError.value(
          element.id,
          'queue',
          'only elements evaluated by criteria with a camera view',
        );
      }
    }
  }

  /// Consecutive good frames before starting (about 1.5–3 s with the
  /// accurate pose model, which detects 5–10 frames per second), so a
  /// practitioner walking past the camera does not trigger the session.
  static const int placementFrames = 15;

  static const List<int> countdownNumbers = [3, 2, 1];
  static const Duration countdownStep = Duration(seconds: 1);

  final PoseCamera _camera;
  final VoiceService _voice;
  final SoundService _sound;
  final PostureEvaluator _evaluator;
  final ProgressRepository _progress;
  final AppSettings _settings;
  final List<KarateElement> _queue;
  final PracticeVoiceTexts _texts;
  final String _languageCode;
  final SavePhoto? _savePhoto;

  /// Deletes a temporary file written by [_savePhoto] once the repository
  /// has copied it (or the attempt is not saved), so photos do not pile up.
  final Future<void> Function(String path)? _discardPhoto;
  final DateTime Function() _clock;

  /// Marks the end of the hold without words (vibration); the gong is
  /// played by [_sound].
  final void Function()? _onHoldEnd;

  final List<RepetitionOutcome> _outcomes = [];
  final List<PoseFrame> _holdFrames = [];
  final Set<Timer> _timers = {};
  StreamSubscription<PoseFrame>? _subscription;
  PracticePhase _phase = PracticePhase.placement;
  int _index = 0;
  int _countdownValue = 0;
  int _goodFramesInARow = 0;
  int _repetitionNumber = 0;
  PoseFrame? _lastFrame;
  bool _bodyInFrame = false;
  bool _started = false;
  Object? _failure;

  /// Increased by [cancel]; an async step that sees a different value
  /// belongs to a cancelled session and stops without side effects.
  int _generation = 0;

  PracticePhase get phase => _phase;

  KarateElement get current => _queue[_index];

  int get countdownValue => _countdownValue;

  PoseFrame? get lastFrame => _lastFrame;

  /// Whether the last frame shows [current] from its camera view with every
  /// point its criteria need.
  bool get bodyInFrame => _bodyInFrame;

  List<RepetitionOutcome> get outcomes => List.unmodifiable(_outcomes);

  /// What stopped the session unexpectedly, if anything; the session is
  /// then `finished` with the camera released.
  Object? get failure => _failure;

  bool get _isFinished => _phase == PracticePhase.finished;

  /// Opens the camera and waits in `placement`. If the camera cannot open,
  /// the session finishes and the error is rethrown for the screen to show.
  Future<void> start() async {
    if (_isFinished || _started) {
      throw StateError('Session already started or finished');
    }
    _started = true;
    // Synthesised in the background while the practitioner walks into
    // frame, so the first clap or gong is on time.
    _useSound(_sound.warmUp);
    final generation = _generation;
    try {
      await _camera.start();
    } on Object {
      if (generation == _generation) {
        await cancel();
      }
      rethrow;
    }
    if (generation != _generation) {
      return;
    }
    _subscription = _camera.frames.listen(
      _onFrame,
      // A frame the detector failed on is just a missing frame.
      onError: (Object _) {},
    );
    _setPhase(PracticePhase.placement);
  }

  /// From `review`, runs [element] (by default [current]) once more and
  /// returns to `review`. [element] must be one of the session's elements.
  ///
  /// The practitioner has just touched the phone and must walk back, so the
  /// camera reopens in `placement`: frames of them stepping in are never
  /// judged. Completes once the camera is open (or the session finished
  /// because it could not open, see [failure]); follow [phase] for the
  /// rest. Throws synchronously when called outside `review`.
  Future<void> repeatCurrent({KarateElement? element}) {
    _checkInReview();
    final chosen = element ?? current;
    if (!_queue.contains(chosen)) {
      throw ArgumentError.value(chosen.id, 'element', 'not in this session');
    }
    _queue.add(chosen);
    _index = _queue.length - 1;
    _goodFramesInARow = 0;
    _bodyInFrame = false;
    _lastFrame = null;
    _setPhase(PracticePhase.placement);
    return _reopenCamera(_generation);
  }

  Future<void> _reopenCamera(int generation) async {
    try {
      await _camera.start();
    } on Object catch (error) {
      if (generation == _generation) {
        _failure = error;
        await _finish(stopVoice: true);
      }
    }
  }

  /// From `review`, ends the session and releases the camera. Throws
  /// synchronously when called outside `review`.
  Future<void> next() {
    _checkInReview();
    return _finish();
  }

  /// Ends the session from any phase: stops camera and voice and drops the
  /// repetition in progress: nothing of it is saved unless its save had
  /// already started. Attempts of earlier repetitions stay saved.
  Future<void> cancel() async {
    if (_isFinished) {
      return;
    }
    await _finish(stopVoice: true);
  }

  @override
  void dispose() {
    // Listeners must not hear about the end while they are being removed.
    if (!_isFinished) {
      unawaited(_finish(stopVoice: true, notify: false));
    }
    super.dispose();
  }

  void _checkInReview() {
    if (_phase != PracticePhase.review) {
      throw StateError('Only available in review, not in ${_phase.name}');
    }
  }

  Future<void> _finish({bool stopVoice = false, bool notify = true}) async {
    _generation++;
    for (final timer in _timers) {
      timer.cancel();
    }
    _timers.clear();
    _holdFrames.clear();
    final subscription = _subscription;
    _subscription = null;
    _phase = PracticePhase.finished;
    if (notify) {
      notifyListeners();
    }
    // Not awaited: a broadcast subscription's cancel completes in the root
    // zone, and nothing below depends on it.
    unawaited(subscription?.cancel());
    // Last-resort cleanup: the camera is released whatever the voice does,
    // and no error escapes (callers include dispose and the failure path).
    try {
      if (stopVoice && _settings.voiceEnabled) {
        await _voice.stop();
      }
    } on Object {
      // Silence is not worth keeping the camera on.
    } finally {
      try {
        await _camera.dispose();
      } on Object {
        // Nothing more can be done; the session is already finished.
      }
    }
  }

  void _onFrame(PoseFrame frame) {
    if (_isFinished) {
      return;
    }
    _lastFrame = frame;
    _bodyInFrame =
        detectView(frame) == current.cameraView &&
        _evaluator.unseenJoints(frame, current).isEmpty;
    switch (_phase) {
      case PracticePhase.placement:
        _goodFramesInARow = _bodyInFrame ? _goodFramesInARow + 1 : 0;
        if (_goodFramesInARow >= placementFrames) {
          _goodFramesInARow = 0;
          unawaited(_runRepetitions(_generation, sayReady: true));
        }
      case PracticePhase.holding:
        _holdFrames.add(frame);
      case _:
        break;
    }
    notifyListeners();
  }

  /// Runs the current element and every one after it in the queue. Any
  /// unexpected error ends the session rather than leaving it stuck in a
  /// phase with the camera on.
  Future<void> _runRepetitions(int generation, {required bool sayReady}) async {
    try {
      await _runQueue(generation, sayReady: sayReady);
    } on Object catch (error) {
      if (generation == _generation) {
        _failure = error;
        await _finish(stopVoice: true);
      }
    }
  }

  Future<void> _runQueue(int generation, {required bool sayReady}) async {
    _setPhase(PracticePhase.announcing);
    if (sayReady) {
      await _say(_texts.ready);
    }
    while (generation == _generation) {
      final done = await _runRepetition(generation);
      if (!done) {
        return;
      }
      if (_index == _queue.length - 1) {
        // Nobody performs while reading the summary: the camera is released
        // and [repeatCurrent] opens it again.
        await _stopCameraQuietly();
        if (generation == _generation) {
          _setPhase(PracticePhase.review);
        }
        return;
      }
      final previousView = current.cameraView;
      _index++;
      if (current.cameraView != previousView) {
        // The practitioner must turn to a new view: wait until the camera
        // sees them that way again (still hands-free; placement says ready).
        _goodFramesInARow = 0;
        _bodyInFrame = false;
        _setPhase(PracticePhase.placement);
        return;
      }
      _setPhase(PracticePhase.announcing);
    }
  }

  /// One announce–countdown–hold–evaluate cycle; false if cancelled.
  Future<bool> _runRepetition(int generation) async {
    final element = current;
    await _say(_texts.announce(element.japaneseName));
    if (generation != _generation) {
      return false;
    }
    _setPhase(PracticePhase.countdown);
    for (final number in countdownNumbers) {
      _countdownValue = number;
      notifyListeners();
      // With the voice off, the numbers are not heard: the hyoshigi claps
      // keep the rhythm, as in the dojo. With the voice on they would clash.
      if (!_settings.voiceEnabled) {
        _useSound(_sound.playHyoshigi);
      }
      await Future.wait([_say(_texts.count(number)), _wait(countdownStep)]);
      if (generation != _generation) {
        return false;
      }
    }

    _holdFrames.clear();
    _setPhase(PracticePhase.holding);
    // Not awaited: the hold time starts now, while the word is spoken.
    unawaited(_say(_texts.hold));
    final hold = Duration(seconds: _settings.holdSeconds);
    final halfHold = hold ~/ 2;
    await _wait(halfHold);
    if (generation != _generation) {
      return false;
    }
    final photoFrame = _lastFrame;
    final photoFuture = _capturePhoto();
    await _wait(hold - halfHold);
    if (generation != _generation) {
      return false;
    }
    final frames = List<PoseFrame>.of(_holdFrames);
    _holdFrames.clear();
    _setPhase(PracticePhase.evaluating);
    // Also with the voice off: the practitioner, meters away, must know the
    // hold is over. The gong carries farther than a word or a click.
    _signalHoldEnd();
    _useSound(_sound.playGong);
    await _say(_texts.stop);
    final photo = await photoFuture;
    if (generation != _generation) {
      return false;
    }

    final result = _evaluator.evaluate(
      frames,
      element,
      _settings.strictness,
      representativeTimestampMs: photoFrame?.timestampMs,
    );
    final outcome = switch (result) {
      Evaluated() => await _saveEvaluated(
        generation,
        element,
        result,
        frames[result.representativeFrameIndex],
        // The photo is shown under the judged skeleton: when the engine could
        // not use the photo's own frame (out of view, still settling), the
        // two would show different instants, so only the skeleton is kept.
        identical(frames[result.representativeFrameIndex], photoFrame)
            ? photo
            : null,
      ),
      NotEvaluable() => RepetitionOutcome(
        element: element,
        result: result,
        frame: photoFrame,
        photo: photo,
      ),
    };
    if (outcome == null || generation != _generation) {
      return false;
    }
    _outcomes.add(outcome);
    notifyListeners();
    if (result is NotEvaluable) {
      await _say(_texts.notEvaluable);
    }
    return generation == _generation;
  }

  /// Saves the attempt; null when the session was cancelled meanwhile.
  Future<RepetitionOutcome?> _saveEvaluated(
    int generation,
    KarateElement element,
    Evaluated result,
    PoseFrame frame,
    Uint8List? photo,
  ) async {
    final photoPath = await _storePhoto(photo);
    if (generation != _generation) {
      await _discard(photoPath);
      return null;
    }
    var saved = true;
    try {
      await _progress.saveAttempt(
        PracticeAttempt(
          elementId: element.id,
          performedAt: _clock(),
          score: result.score,
          failedCriterionIds: [
            for (final criterionResult in result.results)
              if (criterionResult.deviation != Deviation.none)
                criterionResult.criterion.id,
          ],
          photoPath: photoPath,
        ),
      );
    } on Object {
      // The practitioner still sees the result; only the history misses it.
      saved = false;
    } finally {
      // The repository keeps its own copy; the temporary file is not needed.
      await _discard(photoPath);
    }
    return RepetitionOutcome(
      element: element,
      result: result,
      frame: frame,
      photo: photo,
      saved: saved,
    );
  }

  Future<String?> _storePhoto(Uint8List? photo) async {
    final savePhoto = _savePhoto;
    if (photo == null || savePhoto == null) {
      return null;
    }
    _repetitionNumber++;
    try {
      return await savePhoto(photo, _repetitionNumber);
    } on Object {
      // The score matters more than the photo.
      return null;
    }
  }

  Future<void> _discard(String? photoPath) async {
    final discardPhoto = _discardPhoto;
    if (photoPath == null || discardPhoto == null) {
      return;
    }
    try {
      await discardPhoto(photoPath);
    } on Object {
      // A leftover temporary file is harmless; the session goes on.
      return;
    }
  }

  Future<void> _stopCameraQuietly() async {
    try {
      await _camera.stop();
    } on Object {
      // The camera is disposed when the session finishes anyway.
    }
  }

  void _signalHoldEnd() {
    try {
      _onHoldEnd?.call();
    } on Object {
      // A missing vibrator or sound must not cost the repetition.
    }
  }

  /// Starts [use] (a play or the warm-up) without waiting for it, only with
  /// sounds on; a missing or failing audio output must not cost the
  /// repetition.
  void _useSound(Future<void> Function() use) {
    if (!_settings.soundsEnabled) {
      return;
    }
    try {
      unawaited(use().catchError((Object _) {}));
    } on Object {
      return;
    }
  }

  Future<Uint8List?> _capturePhoto() async {
    try {
      return await _camera.captureCurrentJpeg();
    } on Object {
      return null;
    }
  }

  Future<void> _say(String text) async {
    if (!_settings.voiceEnabled) {
      return;
    }
    await _voice.speak(text, languageCode: _languageCode);
  }

  /// Completes after [duration]; never completes if the session is
  /// cancelled first, so a cancelled step simply stops.
  Future<void> _wait(Duration duration) {
    final completer = Completer<void>();
    late final Timer timer;
    timer = Timer(duration, () {
      _timers.remove(timer);
      completer.complete();
    });
    _timers.add(timer);
    return completer.future;
  }

  void _setPhase(PracticePhase phase) {
    _phase = phase;
    notifyListeners();
  }
}
