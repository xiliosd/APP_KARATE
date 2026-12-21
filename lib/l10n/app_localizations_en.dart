// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Karate';

  @override
  String get navHome => 'Home';

  @override
  String get navProgram => 'Syllabus';

  @override
  String get navProgress => 'Progress';

  @override
  String get navSettings => 'Settings';

  @override
  String get settingsRecordingMode => 'Recording mode';

  @override
  String get settingsRecordingModeHint =>
      'Record body points to calibrate criteria';

  @override
  String get recordingTitle => 'Recording mode';

  @override
  String get recordingPrivacyNote =>
      'Only body points are saved, never images.';

  @override
  String get recordingPreviewLabel =>
      'Camera preview with the detected skeleton';

  @override
  String get recordingCameraError =>
      'The camera could not be opened. Check the camera permission.';

  @override
  String get recordingElementLabel => 'Element';

  @override
  String get recordingElementHint => 'e.g. zenkutsu-dachi';

  @override
  String get recordingLabelLabel => 'Label';

  @override
  String get recordingLabelHint => 'correcta, or error: what is wrong';

  @override
  String get recordingViewLabel => 'Camera view';

  @override
  String get cameraViewSide => 'Side';

  @override
  String get cameraViewFront => 'Front';

  @override
  String get recordingStart => 'Record';

  @override
  String get recordingStop => 'Stop and save';

  @override
  String get recordingCancel => 'Cancel';

  @override
  String get recordingMissingFields =>
      'Enter the element and the label before recording.';

  @override
  String recordingCountdown(int seconds) {
    return 'Starting in $seconds';
  }

  @override
  String recordingFrameCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Recording: $count frames',
      one: 'Recording: 1 frame',
    );
    return '$_temp0';
  }

  @override
  String recordingSaved(String path) {
    return 'Saved to $path';
  }

  @override
  String get recordingSaveFailed => 'The recording could not be saved.';

  @override
  String get startupErrorTitle => 'The app could not start';

  @override
  String get startupErrorMessage =>
      'Close the app and open it again. If the problem continues, reinstall it or check the program content.';

  @override
  String get practiceVoiceReady => 'I can see you. Let\'s start.';

  @override
  String practiceVoiceAnnounce(String name) {
    return '$name. Get ready.';
  }

  @override
  String practiceVoiceCount(int count) {
    return '$count';
  }

  @override
  String get practiceVoiceHold => 'Hold';

  @override
  String get practiceVoiceStop => 'Yame';

  @override
  String get practiceVoiceNotEvaluable =>
      'I couldn\'t evaluate this repetition.';
}
