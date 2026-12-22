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

  @override
  String get practiceTitle => 'Practice';

  @override
  String get practiceStarting => 'Opening the camera…';

  @override
  String get practiceCameraError =>
      'The camera could not be opened. Check the camera permission.';

  @override
  String get practiceFailureMessage =>
      'The practice was interrupted. Please try again.';

  @override
  String get practicePreviewLabel => 'Camera preview with your skeleton';

  @override
  String get practicePlacementSide =>
      'Stand sideways to the camera, full body in view';

  @override
  String get practicePlacementFront => 'Face the camera, full body in view';

  @override
  String get practiceBodyInFrame => 'I can see you: full body in view';

  @override
  String get practiceBodyNotInFrame =>
      'I can\'t see you well yet. Step back or move until your full body is in view.';

  @override
  String get practicePhaseAnnouncing => 'Get ready';

  @override
  String get practicePhaseHolding => 'Hold the stance';

  @override
  String get practicePhaseEvaluating => 'Evaluating…';

  @override
  String get practiceReviewTitle => 'Summary';

  @override
  String get practiceRepeat => 'Repeat';

  @override
  String practiceRepeatTooltip(String name) {
    return 'Repeat $name';
  }

  @override
  String get practiceFinish => 'Finish';

  @override
  String resultScore(int score) {
    return '$score/100';
  }

  @override
  String resultScoreSemantics(int score) {
    return 'Score: $score out of 100';
  }

  @override
  String resultPhotoLabel(String name, int score) {
    return 'Photo of $name with the detected skeleton. Score: $score out of 100';
  }

  @override
  String resultPhotoLabelNotEvaluable(String name) {
    return 'Photo of $name. Not evaluable.';
  }

  @override
  String get resultCorrectionPrefix => 'Correction';

  @override
  String get resultCorrectPrefix => 'Correct';

  @override
  String get resultNotCheckedHeading => 'What the camera cannot check';

  @override
  String get resultNotSaved => 'This repetition was not saved to your history.';

  @override
  String get resultNotEvaluableWrongView =>
      'I didn\'t see you in the requested position. Stand as shown and try again.';

  @override
  String get resultNotEvaluableTooFewFrames =>
      'Too few frames were captured. Hold the stance still and try again.';

  @override
  String get resultNotEvaluableElement =>
      'This stance cannot be evaluated with the camera yet.';

  @override
  String get resultNotVisibleGeneric =>
      'I can\'t see your body well. Move so your whole body is visible.';

  @override
  String get resultNotVisibleFeet =>
      'I can\'t see your feet. Step back until your whole body is visible.';

  @override
  String get resultNotVisibleKnees =>
      'I can\'t see your knees. Step back until your whole body is visible.';

  @override
  String get resultNotVisibleHips =>
      'I can\'t see your hips. Step back until your whole body is visible.';

  @override
  String get resultNotVisibleShoulders =>
      'I can\'t see your shoulders. Step back until your whole body is visible.';

  @override
  String get resultNotVisibleArms =>
      'I can\'t see your arms. Step back until your whole body is visible.';

  @override
  String get resultNotVisibleHead =>
      'I can\'t see your head. Step back until your whole body is visible.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get programLoadError => 'The program could not be loaded.';

  @override
  String get appTagline => 'The tiger\'s precision';

  @override
  String get homeCurrentGrade => 'Your grade';

  @override
  String get homeNoGradeTitle => 'You have not chosen your grade yet';

  @override
  String get homeNoGradeBody =>
      'Choose your grade in Syllabus to practice what the exam asks for.';

  @override
  String get homeChooseGrade => 'Choose grade';

  @override
  String get homePractice => 'Practice';

  @override
  String get homeNothingToPractice =>
      'This grade has no elements the camera can evaluate yet.';

  @override
  String get programTitle => 'Syllabus';

  @override
  String programElementCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elements',
      one: '1 element',
    );
    return '$_temp0';
  }

  @override
  String get programPracticeGrade => 'Practice this grade';

  @override
  String get programChooseGrade => 'Use as my grade';

  @override
  String get programCurrentGrade => 'This is your current grade';

  @override
  String get programStudyOnly => 'Study only';

  @override
  String get programStudyOnlyHint =>
      'Study only: the camera does not evaluate it yet';

  @override
  String elementCameraView(String view) {
    return 'Camera view: $view';
  }

  @override
  String get elementPractice => 'Practice';

  @override
  String get elementStudyOnlyNote =>
      'This element is for study only: the camera does not evaluate it yet.';

  @override
  String get progressTitle => 'Progress';

  @override
  String get progressEmpty =>
      'You have not practiced yet. Your results will appear here.';

  @override
  String progressBest(int score) {
    return 'Best recent score: $score/100';
  }

  @override
  String progressAttempts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count attempts',
      one: '1 attempt',
    );
    return '$_temp0';
  }

  @override
  String progressTrendUp(int points) {
    return 'Improving: +$points';
  }

  @override
  String progressTrendDown(int points) {
    return 'Declining: $points';
  }

  @override
  String get progressTrendSteady => 'Steady';

  @override
  String get progressTrendUnknown => 'No trend yet: more attempts needed';

  @override
  String progressRecurringError(String criterion) {
    return 'Recurring error: $criterion';
  }

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguagePhone => 'Phone language';

  @override
  String get settingsLanguageSpanish => 'Español';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsStrictness => 'Strictness';

  @override
  String get strictnessFlexible => 'Flexible';

  @override
  String get strictnessNormal => 'Normal';

  @override
  String get strictnessStrict => 'Strict';

  @override
  String settingsHoldSeconds(int seconds) {
    return 'Hold seconds: $seconds';
  }

  @override
  String get settingsVoice => 'Voice';

  @override
  String get settingsVoiceHint => 'The app speaks during practice';

  @override
  String get settingsSounds => 'Sounds (gong)';

  @override
  String get settingsSoundsHint =>
      'Gong at the end of the hold and, without voice, wooden clappers (hyoshigi) on the countdown';
}
