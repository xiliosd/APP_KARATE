import 'dart:async';

import 'package:flutter/material.dart';

import '../../application/practice_session_controller.dart';
import '../../data/platform/hold_end_signal.dart';
import '../../data/platform/portrait_lock.dart';
import '../../data/platform/screen_awake.dart';
import '../../data/pose/pose_camera.dart';
import '../../data/progress/temporary_photo_store.dart';
import '../../dependencies_scope.dart';
import '../../domain/program/element.dart';
import '../../l10n/app_localizations.dart';
import '../components/result_card.dart';
import '../components/skeleton_painter.dart';

/// A hands-free practice session over [queue]: placement, repetitions and a
/// review with one [ResultCard] per repetition.
///
/// Leaving the screen (back button) or sending the app to the background
/// cancels the session: the camera is released and a repetition in progress
/// is not saved.
class PracticeScreen extends StatefulWidget {
  const PracticeScreen({
    super.key,
    required this.queue,
    this.defaultLanguage = 'es',
    this.photoStore,
  });

  final List<KarateElement> queue;

  /// The program's language, used for texts missing in the app's language.
  final String defaultLanguage;

  /// Where photos are written before the repository copies them; the app's
  /// private cache by default.
  final TemporaryPhotoStore? photoStore;

  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen>
    with WidgetsBindingObserver {
  /// Names and the countdown must be readable from 3 m away.
  static const double _bigNameSize = 48;
  static const double _countdownSize = 120;

  PracticeSessionController? _controller;
  bool _requested = false;
  bool _starting = false;
  bool _leaving = false;

  /// The camera the controller drives. Its preview is asked for on every
  /// build: it only exists once the camera is open (and again after the
  /// review released it), and the native texture is not recreated.
  PoseCamera? _camera;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(ScreenAwake.keepOn(true));
    unawaited(PortraitLock.lock());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_requested) {
      return;
    }
    _requested = true;
    unawaited(_createController());
  }

  Future<void> _createController() async {
    final dependencies = DependenciesScope.of(context);
    final strings = AppLocalizations.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final settings = await dependencies.settingsRepository.load();
    if (!mounted) {
      return;
    }
    final photoStore = widget.photoStore ?? TemporaryPhotoStore();
    final camera = dependencies.createPoseCamera();
    _camera = camera;
    final controller = PracticeSessionController(
      camera: camera,
      voice: dependencies.voiceService,
      sound: dependencies.soundService,
      evaluator: dependencies.evaluator,
      progress: dependencies.progressRepository,
      settings: settings,
      queue: widget.queue,
      texts: PracticeVoiceTexts.fromLocalizations(strings),
      languageCode: languageCode,
      savePhoto: photoStore.save,
      discardPhoto: photoStore.discard,
      onHoldEnd: signalHoldEnd,
    )..addListener(_onControllerChanged);
    setState(() => _controller = controller);
    _starting = true;
    try {
      await controller.start();
    } on Object {
      // The controller has already released the camera.
      _starting = false;
      _leave(message: strings.practiceCameraError);
      return;
    }
    _starting = false;
    if (controller.phase == PracticePhase.finished) {
      _leave();
    }
  }

  void _onControllerChanged() {
    final controller = _controller!;
    if (controller.phase == PracticePhase.finished && !_starting) {
      _leave();
      return;
    }
    if (mounted) {
      setState(() {});
    }
  }

  /// Closes the screen once, with a short message if there is one. When the
  /// route is no longer on top (the back button already popped it), nothing
  /// is popped: that would close the page underneath.
  void _leave({String? message}) {
    if (_leaving || !mounted) {
      return;
    }
    _leaving = true;
    if (ModalRoute.of(context)?.isCurrent == false) {
      return;
    }
    final strings = AppLocalizations.of(context);
    // Never the error itself: it can carry paths from the device.
    final text =
        message ??
        (_controller?.failure != null ? strings.practiceFailureMessage : null);
    if (text != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text)));
    }
    unawaited(Navigator.of(context).maybePop());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // `inactive` alone happens with the permission dialog; only leaving the
    // foreground matters.
    if (state != AppLifecycleState.paused &&
        state != AppLifecycleState.hidden) {
      return;
    }
    final phase = _controller?.phase;
    // The review keeps its summary (its attempts are saved) and has already
    // released the camera; any other phase is a half-made repetition.
    if (phase != PracticePhase.review && phase != PracticePhase.finished) {
      unawaited(_controller?.cancel());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(ScreenAwake.keepOn(false));
    unawaited(PortraitLock.release());
    _controller
      ?..removeListener(_onControllerChanged)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final controller = _controller;
    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        // The route is already gone: the end of the session must not pop
        // again (that would close the page underneath).
        if (didPop) {
          _leaving = true;
        }
        unawaited(controller?.cancel());
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          title: Text(
            controller?.phase == PracticePhase.review
                ? strings.practiceReviewTitle
                : strings.practiceTitle,
          ),
        ),
        body: SafeArea(
          child: controller == null
              ? _buildLoading(strings)
              : switch (controller.phase) {
                  PracticePhase.review => _buildReview(controller, strings),
                  PracticePhase.finished => const SizedBox.shrink(),
                  _ => _buildSession(controller, strings),
                },
        ),
      ),
    );
  }

  Widget _buildLoading(AppLocalizations strings) {
    return Center(
      child: Semantics(
        liveRegion: true,
        label: strings.practiceStarting,
        child: const CircularProgressIndicator(),
      ),
    );
  }

  Widget _buildSession(
    PracticeSessionController controller,
    AppLocalizations strings,
  ) {
    final frame = controller.lastFrame;
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(
          color: Colors.black,
          child: Center(
            child: AspectRatio(
              aspectRatio: frameAspectRatio(frame),
              child: _cameraPreview(strings, controller),
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.6,
            ),
            child: ColoredBox(
              color: const Color(0xCC000000),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: _buildPanel(controller, strings),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _cameraPreview(
    AppLocalizations strings,
    PracticeSessionController controller,
  ) {
    final frame = controller.lastFrame;
    return Stack(
      fit: StackFit.expand,
      children: [
        Semantics(
          image: true,
          label: strings.practicePreviewLabel,
          child: ExcludeSemantics(child: _camera!.buildPreview()),
        ),
        if (frame != null) CustomPaint(painter: SkeletonPainter(frame)),
      ],
    );
  }

  Widget _buildPanel(
    PracticeSessionController controller,
    AppLocalizations strings,
  ) {
    final element = controller.current;
    final theme = Theme.of(context);
    const white = TextStyle(color: Colors.white);
    final nameStyle = theme.textTheme.displayMedium?.copyWith(
      color: Colors.white,
      fontSize: _bigNameSize,
      fontWeight: FontWeight.bold,
    );
    final title = Semantics(
      header: true,
      child: Text(
        element.japaneseName,
        textAlign: TextAlign.center,
        style: nameStyle,
      ),
    );
    switch (controller.phase) {
      case PracticePhase.placement:
        final instruction = element.cameraView == CameraView.front
            ? strings.practicePlacementFront
            : strings.practicePlacementSide;
        final inFrame = controller.bodyInFrame;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            title,
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Text(
                instruction,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      inFrame ? Icons.check_circle : Icons.cancel_outlined,
                      color: inFrame ? Colors.lightGreenAccent : Colors.white,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      inFrame
                          ? strings.practiceBodyInFrame
                          : strings.practiceBodyNotInFrame,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      case PracticePhase.countdown:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            title,
            Semantics(
              liveRegion: true,
              child: Text(
                '${controller.countdownValue}',
                style: theme.textTheme.displayLarge?.copyWith(
                  color: Colors.white,
                  fontSize: _countdownSize,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      case PracticePhase.holding:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            title,
            Semantics(
              liveRegion: true,
              child: Text(
                strings.practicePhaseHolding,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium?.merge(white),
              ),
            ),
          ],
        );
      case PracticePhase.evaluating:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            title,
            Semantics(
              liveRegion: true,
              child: Text(
                strings.practicePhaseEvaluating,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium?.merge(white),
              ),
            ),
          ],
        );
      case PracticePhase.announcing:
      case PracticePhase.review:
      case PracticePhase.finished:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            title,
            Semantics(
              liveRegion: true,
              child: Text(
                strings.practicePhaseAnnouncing,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium?.merge(white),
              ),
            ),
          ],
        );
    }
  }

  Widget _buildReview(
    PracticeSessionController controller,
    AppLocalizations strings,
  ) {
    final languageCode = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    return ColoredBox(
      color: theme.colorScheme.surface,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final outcome in controller.outcomes)
                  ResultCard(
                    outcome: outcome,
                    languageCode: languageCode,
                    defaultLanguage: widget.defaultLanguage,
                    onRepeat: () => unawaited(
                      controller.repeatCurrent(element: outcome.element),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Tooltip(
              message: strings.practiceFinish,
              child: FilledButton.icon(
                onPressed: () => unawaited(controller.next()),
                icon: const Icon(Icons.check),
                label: Text(strings.practiceFinish),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
