import 'dart:async';

import 'package:flutter/material.dart';

import '../../application/recording_controller.dart';
import '../../data/platform/portrait_lock.dart';
import '../../data/pose/pose_camera.dart';
import '../../dependencies_scope.dart';
import '../../domain/pose/pose_frame.dart';
import '../../domain/program/element.dart';
import '../../l10n/app_localizations.dart';
import '../components/skeleton_painter.dart';

/// Element ids offered until the program catalog exists; any text is valid.
const List<String> recordingElementSuggestions = [
  'zenkutsu-dachi',
  'kiba-dachi',
  'kokutsu-dachi',
];

/// Label values written into the recordings. They are data for calibration,
/// not interface text, so they stay the same in every language.
const List<String> recordingLabelSuggestions = ['correcta', 'error: '];

/// Seconds between pressing record and the start of recording, so the owner
/// can walk to their place in front of the phone.
const int recordingCountdownSeconds = 5;

/// Records labelled body-point sequences (never images) to calibrate criteria.
class RecordingScreen extends StatefulWidget {
  const RecordingScreen({super.key});

  @override
  State<RecordingScreen> createState() => _RecordingScreenState();
}

class _RecordingScreenState extends State<RecordingScreen>
    with WidgetsBindingObserver {
  PoseCamera? _camera;
  RecordingController? _controller;
  StreamSubscription<PoseFrame>? _frameSubscription;
  PoseFrame? _latestFrame;
  bool _cameraFailed = false;
  Timer? _countdownTimer;
  int? _secondsLeft;
  CameraView _view = CameraView.side;
  final TextEditingController _elementText = TextEditingController();
  final TextEditingController _labelText = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(PortraitLock.lock());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_camera != null) {
      return;
    }
    final dependencies = DependenciesScope.of(context);
    final camera = dependencies.createPoseCamera();
    _camera = camera;
    _controller = RecordingController(camera, dependencies.recordings)
      ..addListener(_refresh);
    _frameSubscription = camera.frames.listen(
      (frame) => setState(() => _latestFrame = frame),
      onError: (Object _) {},
    );
    unawaited(_startCamera());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // A half-made recording is worthless and the camera must be released
    // whenever the app leaves the foreground. `inactive` is not enough: the
    // camera permission dialog alone triggers it.
    if (state == AppLifecycleState.resumed) {
      unawaited(_startCamera());
    } else if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      _stopCountdown();
      unawaited(_controller?.cancel());
      unawaited(_camera?.stop());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(PortraitLock.release());
    _countdownTimer?.cancel();
    unawaited(_frameSubscription?.cancel());
    _controller
      ?..removeListener(_refresh)
      ..dispose();
    unawaited(_camera?.dispose());
    _elementText.dispose();
    _labelText.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  Future<void> _startCamera() async {
    try {
      await _camera?.start();
      if (mounted) {
        setState(() => _cameraFailed = false);
      }
    } on Object {
      if (mounted) {
        setState(() => _cameraFailed = true);
      }
    }
  }

  void _onRecordPressed() {
    final strings = AppLocalizations.of(context);
    if (_elementText.text.trim().isEmpty || _labelText.text.trim().isEmpty) {
      _showMessage(strings.recordingMissingFields);
      return;
    }
    setState(() => _secondsLeft = recordingCountdownSeconds);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final secondsLeft = (_secondsLeft ?? 1) - 1;
      if (secondsLeft > 0) {
        setState(() => _secondsLeft = secondsLeft);
        return;
      }
      _stopCountdown();
      unawaited(
        _controller!.startRecording(
          elementId: _elementText.text.trim(),
          label: _labelText.text.trim(),
          view: _view,
        ),
      );
    });
  }

  void _stopCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    if (mounted && _secondsLeft != null) {
      setState(() => _secondsLeft = null);
    }
  }

  Future<void> _onStopPressed() async {
    final strings = AppLocalizations.of(context);
    try {
      final file = await _controller!.stopAndSave();
      _showMessage(strings.recordingSaved(file.path));
    } on Object {
      _showMessage(strings.recordingSaveFailed);
    }
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.recordingTitle)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(flex: 3, child: _buildPreview(strings)),
            Expanded(
              flex: 2,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: _buildFields(strings),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: _buildActions(strings),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreview(AppLocalizations strings) {
    if (_cameraFailed) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            strings.recordingCameraError,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    final frame = _latestFrame;
    final aspectRatio = frame == null || frame.imageHeight == 0
        ? 3 / 4
        : frame.imageWidth / frame.imageHeight;
    final secondsLeft = _secondsLeft;
    return ColoredBox(
      color: Colors.black,
      child: Center(
        child: AspectRatio(
          aspectRatio: aspectRatio,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Semantics(
                image: true,
                label: strings.recordingPreviewLabel,
                child: ExcludeSemantics(child: _camera!.buildPreview()),
              ),
              if (frame != null) CustomPaint(painter: SkeletonPainter(frame)),
              if (secondsLeft != null)
                Center(
                  child: Semantics(
                    liveRegion: true,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      color: Colors.black54,
                      child: Text(
                        strings.recordingCountdown(secondsLeft),
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(color: Colors.white),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  bool get _isBusy => _controller!.isRecording || _secondsLeft != null;

  Widget _buildFields(AppLocalizations strings) {
    final isBusy = _isBusy;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(strings.recordingPrivacyNote),
        const SizedBox(height: 12),
        _SuggestionField(
          controller: _elementText,
          label: strings.recordingElementLabel,
          hint: strings.recordingElementHint,
          suggestions: recordingElementSuggestions,
          enabled: !isBusy,
        ),
        const SizedBox(height: 12),
        _SuggestionField(
          controller: _labelText,
          label: strings.recordingLabelLabel,
          hint: strings.recordingLabelHint,
          suggestions: recordingLabelSuggestions,
          enabled: !isBusy,
        ),
        const SizedBox(height: 12),
        Text(strings.recordingViewLabel),
        const SizedBox(height: 4),
        SegmentedButton<CameraView>(
          segments: [
            ButtonSegment(
              value: CameraView.side,
              label: Text(strings.cameraViewSide),
              tooltip: strings.cameraViewSide,
            ),
            ButtonSegment(
              value: CameraView.front,
              label: Text(strings.cameraViewFront),
              tooltip: strings.cameraViewFront,
            ),
          ],
          selected: {_view},
          onSelectionChanged: isBusy
              ? null
              : (selection) => setState(() => _view = selection.first),
        ),
      ],
    );
  }

  /// Kept outside the scrolling fields so the main action is always visible.
  Widget _buildActions(AppLocalizations strings) {
    final controller = _controller!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (controller.isRecording) ...[
          Semantics(
            liveRegion: true,
            child: Text(strings.recordingFrameCount(controller.frameCount)),
          ),
          const SizedBox(height: 8),
          Tooltip(
            message: strings.recordingStop,
            child: FilledButton.icon(
              onPressed: _onStopPressed,
              icon: const Icon(Icons.stop),
              label: Text(strings.recordingStop),
            ),
          ),
        ] else if (_secondsLeft != null)
          Tooltip(
            message: strings.recordingCancel,
            child: OutlinedButton.icon(
              onPressed: _stopCountdown,
              icon: const Icon(Icons.close),
              label: Text(strings.recordingCancel),
            ),
          )
        else
          Tooltip(
            message: strings.recordingStart,
            child: FilledButton.icon(
              onPressed: _cameraFailed ? null : _onRecordPressed,
              icon: const Icon(Icons.fiber_manual_record),
              label: Text(strings.recordingStart),
            ),
          ),
      ],
    );
  }
}

/// Free-text field that also offers [suggestions] while typing.
class _SuggestionField extends StatefulWidget {
  const _SuggestionField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.suggestions,
    required this.enabled,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final List<String> suggestions;
  final bool enabled;

  @override
  State<_SuggestionField> createState() => _SuggestionFieldState();
}

class _SuggestionFieldState extends State<_SuggestionField> {
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RawAutocomplete<String>(
      textEditingController: widget.controller,
      focusNode: _focusNode,
      optionsBuilder: (value) => widget.suggestions.where(
        (option) => option.startsWith(value.text.toLowerCase()),
      ),
      fieldViewBuilder: (context, textController, focusNode, onSubmitted) {
        return TextField(
          controller: textController,
          focusNode: focusNode,
          enabled: widget.enabled,
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: widget.hint,
            border: const OutlineInputBorder(),
          ),
          onSubmitted: (_) => onSubmitted(),
        );
      },
      optionsViewBuilder: (context, onSelected, options) {
        return Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 4,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 200, maxWidth: 320),
              child: ListView(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                children: [
                  for (final option in options)
                    ListTile(
                      title: Text(option),
                      onTap: () => onSelected(option),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
