import '../program/body_point.dart';
import 'body_geometry.dart';
import '../program/criterion.dart';
import '../program/localized_text.dart';

/// Which way a measurement misses its target: `low` below, `high` above.
enum Deviation { none, low, high }

/// The outcome of one criterion over the held posture.
class CriterionResult {
  const CriterionResult({
    required this.criterion,
    required this.measured,
    required this.score,
    required this.deviation,
    this.side,
  });

  final Criterion criterion;

  /// For a criterion measured on each side (`each`), the side kept because
  /// it scored worse (`left` or `right`); null for any other criterion.
  final BodySide? side;

  /// Median of the metric over the usable frames.
  final double measured;

  /// From 0 (far off) to 1 (within tolerance).
  final double score;
  final Deviation deviation;
}

/// Why a posture could not be judged. The app says so instead of giving a
/// score, so it never invents a correction from data it cannot trust.
enum NotEvaluableReason {
  wrongView,
  bodyNotVisible,
  tooFewFrames,
  notEvaluableElement,
}

sealed class EvaluationResult {
  const EvaluationResult();
}

class NotEvaluable extends EvaluationResult {
  const NotEvaluable(this.reason, {this.missingJoints = const []});

  final NotEvaluableReason reason;

  /// Joints seen with low confidence; only for
  /// [NotEvaluableReason.bodyNotVisible].
  final List<BodyJoint> missingJoints;
}

class Evaluated extends EvaluationResult {
  const Evaluated({
    required this.score,
    required this.results,
    required this.representativeFrameIndex,
    required this.notChecked,
    required this.facing,
  });

  /// From 0 to 100, weighted by each criterion's weight.
  final int score;

  /// Failing criteria first (largest weighted loss first), then the correct
  /// ones in program order.
  final List<CriterionResult> results;

  /// Index in the evaluated frame list of the frame to show.
  final int representativeFrameIndex;

  /// Aspects of the posture the camera cannot check.
  final List<LocalizedText> notChecked;

  /// The facing the criteria were measured with, which decides the front
  /// and back legs. Whoever shows the result uses it instead of guessing
  /// again from one frame.
  final Facing facing;
}
