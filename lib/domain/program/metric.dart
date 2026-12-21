import 'body_point.dart';
import 'json_reader.dart';

enum OffsetAxis { horizontal, vertical }

/// A measurement taken from body points; the evaluator compares it with a
/// criterion's target.
sealed class Metric {
  const Metric();

  factory Metric.fromJson(JsonReader reader) {
    final type = reader.string('type');
    return switch (type) {
      'jointAngle' => JointAngleMetric(
        _point(reader, 'a'),
        _point(reader, 'vertex'),
        _point(reader, 'c'),
      ),
      'segmentTilt' => SegmentTiltMetric(
        _point(reader, 'from'),
        _point(reader, 'to'),
      ),
      'normalizedOffset' => NormalizedOffsetMetric(
        _point(reader, 'a'),
        _point(reader, 'b'),
        reader.enumValue('axis', OffsetAxis.values),
        _point(reader, 'referenceFrom'),
        _point(reader, 'referenceTo'),
      ),
      _ => throw reader.error('type', 'unknown metric type "$type"'),
    };
  }

  List<BodyPoint> get requiredPoints;

  static BodyPoint _point(JsonReader reader, String key) {
    return BodyPoint.parse(reader.string(key), path: reader.pathOf(key));
  }
}

/// Angle at [vertex] between segments to [a] and [c], from 0 to 180 degrees.
class JointAngleMetric extends Metric {
  const JointAngleMetric(this.a, this.vertex, this.c);

  final BodyPoint a;
  final BodyPoint vertex;
  final BodyPoint c;

  @override
  List<BodyPoint> get requiredPoints => [a, vertex, c];
}

/// Angle of the segment from the vertical, in degrees; positive when [to] is
/// toward where the practitioner faces.
class SegmentTiltMetric extends Metric {
  const SegmentTiltMetric(this.from, this.to);

  final BodyPoint from;
  final BodyPoint to;

  @override
  List<BodyPoint> get requiredPoints => [from, to];
}

/// `(coord(a) - coord(b)) / distance(referenceFrom, referenceTo)`; horizontal
/// is positive toward where the practitioner faces, vertical positive upwards.
class NormalizedOffsetMetric extends Metric {
  const NormalizedOffsetMetric(
    this.a,
    this.b,
    this.axis,
    this.referenceFrom,
    this.referenceTo,
  );

  final BodyPoint a;
  final BodyPoint b;
  final OffsetAxis axis;
  final BodyPoint referenceFrom;
  final BodyPoint referenceTo;

  @override
  List<BodyPoint> get requiredPoints => [a, b, referenceFrom, referenceTo];
}
