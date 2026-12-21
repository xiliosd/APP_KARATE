import '../program/element.dart';
import 'pose_frame.dart';

/// A recorded run of pose frames for one element (body points only, no video).
class PoseSequence {
  const PoseSequence({
    required this.elementId,
    required this.expectedView,
    required this.recordedAt,
    required this.frames,
    this.label,
  });

  factory PoseSequence.fromJson(Map<dynamic, dynamic> json) {
    final version = json['formatVersion'];
    if (version != formatVersion) {
      throw FormatException('Unsupported pose sequence version: $version');
    }
    return PoseSequence(
      elementId: json['elementId'] as String,
      label: json['label'] as String?,
      expectedView: CameraView.values.byName(json['expectedView'] as String),
      recordedAt: DateTime.parse(json['recordedAt'] as String),
      frames: [
        for (final frame in json['frames'] as List<dynamic>)
          PoseFrame.fromJson(frame as Map<dynamic, dynamic>),
      ],
    );
  }

  static const int formatVersion = 1;

  final String elementId;
  final String? label;
  final CameraView expectedView;
  final DateTime recordedAt;
  final List<PoseFrame> frames;

  Map<String, dynamic> toJson() {
    return {
      'formatVersion': formatVersion,
      'elementId': elementId,
      'label': label,
      'expectedView': expectedView.name,
      'recordedAt': recordedAt.toIso8601String(),
      'frames': [for (final frame in frames) frame.toJson()],
    };
  }
}
