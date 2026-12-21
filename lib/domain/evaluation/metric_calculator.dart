import 'dart:math' as math;

import '../pose/pose_frame.dart';
import '../program/body_point.dart';
import '../program/metric.dart';
import 'body_geometry.dart';

const double _epsilon = 1e-6;

/// Whether [metric] refers to `each` side and so is measured once per side.
bool usesEachSide(Metric metric) {
  return metric.requiredPoints.any((point) => point.side == BodySide.each);
}

/// Measures [metric] in [frame]; null when a point is missing or the
/// geometry is degenerate (coinciding points, zero reference distance).
///
/// Image y grows downwards; here it is flipped so "up" is positive, and the
/// horizontal axis is flipped for [Facing.left] so "forward" is positive.
/// That makes the same stance measure the same toward either side.
double? measureMetric(
  Metric metric,
  PoseFrame frame,
  Facing facing, {
  BodySide? eachSide,
}) {
  final points = <ResolvedPoint>[];
  for (final point in metric.requiredPoints) {
    final resolved = resolvePoint(frame, point, facing, eachSide: eachSide);
    if (resolved == null) {
      return null;
    }
    points.add(resolved);
  }
  return switch (metric) {
    JointAngleMetric() => _jointAngle(points[0], points[1], points[2]),
    SegmentTiltMetric() => _segmentTilt(points[0], points[1], facing),
    NormalizedOffsetMetric(:final axis) => _normalizedOffset(
      points,
      axis,
      facing,
    ),
  };
}

/// Angle at [vertex], 0 to 180 degrees.
double? _jointAngle(ResolvedPoint a, ResolvedPoint vertex, ResolvedPoint c) {
  final firstX = a.x - vertex.x;
  final firstY = a.y - vertex.y;
  final secondX = c.x - vertex.x;
  final secondY = c.y - vertex.y;
  final lengths =
      math.sqrt(firstX * firstX + firstY * firstY) *
      math.sqrt(secondX * secondX + secondY * secondY);
  if (lengths < _epsilon) {
    return null;
  }
  final cosine = (firstX * secondX + firstY * secondY) / lengths;
  return _degrees(math.acos(cosine.clamp(-1.0, 1.0)));
}

/// Deviation of the segment from the vertical line, -90 to 90 degrees,
/// positive when [to] lies toward [facing]. Works for segments pointing up
/// (trunk) or down (shin) alike.
double? _segmentTilt(ResolvedPoint from, ResolvedPoint to, Facing facing) {
  final forward = (to.x - from.x) * _forwardSign(facing);
  final vertical = (to.y - from.y).abs();
  if (forward.abs() < _epsilon && vertical < _epsilon) {
    return null;
  }
  return _degrees(math.atan2(forward, vertical));
}

double? _normalizedOffset(
  List<ResolvedPoint> points,
  OffsetAxis axis,
  Facing facing,
) {
  final [a, b, referenceFrom, referenceTo] = points;
  final reference = distanceBetween(referenceFrom, referenceTo);
  if (reference < _epsilon) {
    return null;
  }
  final offset = switch (axis) {
    OffsetAxis.horizontal => (a.x - b.x) * _forwardSign(facing),
    OffsetAxis.vertical => b.y - a.y,
  };
  return offset / reference;
}

double _forwardSign(Facing facing) => facing == Facing.right ? 1 : -1;

double _degrees(double radians) => radians * 180 / math.pi;
