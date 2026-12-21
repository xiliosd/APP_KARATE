import 'landmark_type.dart';

/// One detected body point. Coordinates are image pixels; y grows downwards.
class PoseLandmark {
  const PoseLandmark({
    required this.type,
    required this.x,
    required this.y,
    required this.z,
    required this.likelihood,
  });

  final LandmarkType type;
  final double x;
  final double y;
  final double z;
  final double likelihood;
}

/// The body points detected in a single camera image.
class PoseFrame {
  const PoseFrame({
    required this.timestampMs,
    required this.landmarks,
    required this.imageWidth,
    required this.imageHeight,
  });

  factory PoseFrame.fromJson(Map<dynamic, dynamic> json) {
    final rows = json['lm'] as List<dynamic>;
    if (rows.length != LandmarkType.values.length) {
      throw FormatException(
        'Expected ${LandmarkType.values.length} landmarks, got ${rows.length}',
      );
    }
    final landmarks = <LandmarkType, PoseLandmark>{};
    for (final type in LandmarkType.values) {
      final row = rows[type.index] as List<dynamic>;
      if (row.length != 4) {
        throw FormatException('Landmark ${type.name} needs 4 values');
      }
      landmarks[type] = PoseLandmark(
        type: type,
        x: (row[0] as num).toDouble(),
        y: (row[1] as num).toDouble(),
        z: (row[2] as num).toDouble(),
        likelihood: (row[3] as num).toDouble(),
      );
    }
    return PoseFrame(
      timestampMs: json['t'] as int,
      imageWidth: json['w'] as int,
      imageHeight: json['h'] as int,
      landmarks: landmarks,
    );
  }

  final int timestampMs;
  final Map<LandmarkType, PoseLandmark> landmarks;
  final int imageWidth;
  final int imageHeight;

  /// Compact form: `lm` holds `[x, y, z, likelihood]` per enum value, in order.
  Map<String, dynamic> toJson() {
    return {
      't': timestampMs,
      'w': imageWidth,
      'h': imageHeight,
      'lm': [for (final type in LandmarkType.values) _encodeLandmark(type)],
    };
  }

  List<double> _encodeLandmark(LandmarkType type) {
    final landmark = landmarks[type];
    if (landmark == null) {
      throw StateError('Frame at $timestampMs ms has no ${type.name}');
    }
    return [landmark.x, landmark.y, landmark.z, landmark.likelihood];
  }
}
