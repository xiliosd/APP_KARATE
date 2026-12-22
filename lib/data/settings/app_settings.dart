import '../../domain/evaluation/strictness.dart';

class AppSettings {
  const AppSettings({
    this.gradeId,
    int holdSeconds = defaultHoldSeconds,
    this.voiceEnabled = true,
    this.soundsEnabled = true,
    this.languageCode,
    this.strictness = Strictness.normal,
  }) : holdSeconds = holdSeconds < minHoldSeconds
           ? minHoldSeconds
           : holdSeconds > maxHoldSeconds
           ? maxHoldSeconds
           : holdSeconds;

  static const int defaultHoldSeconds = 3;
  static const int minHoldSeconds = 2;
  static const int maxHoldSeconds = 10;

  final String? gradeId;

  /// Seconds the posture must be held; always within 2..10.
  final int holdSeconds;
  final bool voiceEnabled;

  /// The gong at the end of a hold and, with the voice off, the hyoshigi
  /// clap on each countdown number.
  final bool soundsEnabled;

  /// Null follows the phone's language.
  final String? languageCode;
  final Strictness strictness;

  /// Nullable fields use a sentinel so passing `null` clears them.
  AppSettings copyWith({
    Object? gradeId = _keep,
    int? holdSeconds,
    bool? voiceEnabled,
    bool? soundsEnabled,
    Object? languageCode = _keep,
    Strictness? strictness,
  }) {
    return AppSettings(
      gradeId: identical(gradeId, _keep) ? this.gradeId : gradeId as String?,
      holdSeconds: holdSeconds ?? this.holdSeconds,
      voiceEnabled: voiceEnabled ?? this.voiceEnabled,
      soundsEnabled: soundsEnabled ?? this.soundsEnabled,
      languageCode: identical(languageCode, _keep)
          ? this.languageCode
          : languageCode as String?,
      strictness: strictness ?? this.strictness,
    );
  }
}

const Object _keep = Object();
