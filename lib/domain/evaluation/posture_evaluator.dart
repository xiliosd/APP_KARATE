import 'dart:math' as math;

import '../pose/landmark_type.dart';
import '../pose/pose_frame.dart';
import '../program/body_point.dart';
import '../program/criterion.dart';
import '../program/element.dart';
import 'body_geometry.dart';
import 'evaluation_result.dart';
import 'metric_calculator.dart';
import 'strictness.dart';

/// Cost given to a criterion a frame cannot measure when picking the
/// representative frame, so fully measurable frames always win.
const double _unmeasurablePenalty = 1e6;

/// Judges a held posture from the frames captured while holding it.
///
/// The product must never invent a correction: whenever the frames do not
/// support a judgement (wrong camera view, hidden body parts, too little
/// footage) the result is [NotEvaluable] with the reason, not a low score.
class PostureEvaluator {
  const PostureEvaluator();

  /// Points detected with less confidence than this are treated as unseen.
  static const double minimumLikelihood = 0.5;

  /// The first frames after the practitioner reaches the posture are still
  /// moving; they are discarded.
  static const int settleMilliseconds = 500;

  /// Fewer settled frames than this are too little to judge.
  static const int minimumFrames = 5;

  EvaluationResult evaluate(
    List<PoseFrame> frames,
    KarateElement element,
    Strictness strictness, {
    int? representativeTimestampMs,
  }) {
    final view = element.cameraView;
    if (!_hasValidCriteria(element) || view == null) {
      return const NotEvaluable(NotEvaluableReason.notEvaluableElement);
    }
    final settled = _settledIndices(frames);
    if (settled.length < minimumFrames) {
      return const NotEvaluable(NotEvaluableReason.tooFewFrames);
    }
    // From here on only frames in the element's camera view count: a frame
    // seen from another angle distorts every measurement and would turn into
    // a false correction (or be shown as the representative frame).
    final inView = [
      for (final index in settled)
        if (detectView(frames[index]) == view) index,
    ];
    if (inView.length * 2 < settled.length) {
      return const NotEvaluable(NotEvaluableReason.wrongView);
    }
    if (inView.length < minimumFrames) {
      return const NotEvaluable(NotEvaluableReason.tooFewFrames);
    }
    // Front and back legs depend on the facing, so it is settled before
    // checking which points are visible. In a front view the nose sits
    // between the shoulders and the toes point at the camera, so the vote
    // would be a coin toss that flips the sign of every horizontal measure.
    // The practitioner faces the camera there (their left at image +x),
    // which Facing.right describes; a back to the camera is not supported.
    final facing = view == CameraView.front
        ? Facing.right
        : _majorityFacing(frames, inView);
    final lowJointsByFrame = <int, Set<BodyJoint>>{};
    final samples = [
      for (final criterion in element.criteria)
        _sampleCriterion(criterion, frames, inView, facing, lowJointsByFrame),
    ];
    // Visibility is judged relative to the in-view frames.
    if (samples.any((sample) => sample.usableCount * 2 < inView.length)) {
      return NotEvaluable(
        NotEvaluableReason.bodyNotVisible,
        missingJoints: _jointsMissingInHalf(lowJointsByFrame, inView.length),
      );
    }
    final scored = [
      for (final sample in samples) _scoreSample(sample, strictness),
    ];
    return Evaluated(
      score: _totalScore(scored),
      results: _ordered(scored),
      representativeFrameIndex: representativeTimestampMs == null
          ? _closestToMedians(scored, inView)
          : _nearestInTime(frames, inView, representativeTimestampMs),
      notChecked: element.notChecked,
    );
  }

  /// Joints the [element]'s criteria need that [frame] does not show with
  /// enough confidence, by the same rule [evaluate] uses; empty when the
  /// whole posture can be measured. Lets the practice screen wait until the
  /// body is in frame instead of recording a repetition it cannot judge.
  Set<BodyJoint> unseenJoints(PoseFrame frame, KarateElement element) {
    final facing = element.cameraView == CameraView.front
        ? Facing.right
        : detectFacing(frame);
    final unseen = <BodyJoint>{};
    for (final criterion in element.criteria) {
      final sides = usesEachSide(criterion.metric)
          ? const [BodySide.left, BodySide.right]
          : const <BodySide?>[null];
      for (final side in sides) {
        unseen.addAll(_unseenJoints(criterion, frame, facing, side));
      }
    }
    return unseen;
  }

  bool _hasValidCriteria(KarateElement element) {
    return element.evaluation == EvaluationMode.criteria &&
        element.criteria.isNotEmpty &&
        element.criteria.every(
          (criterion) => criterion.tolerance > 0 && criterion.weight > 0,
        );
  }

  List<int> _settledIndices(List<PoseFrame> frames) {
    if (frames.isEmpty) {
      return const [];
    }
    final start = frames.map((frame) => frame.timestampMs).reduce(math.min);
    return [
      for (var index = 0; index < frames.length; index++)
        if (frames[index].timestampMs >= start + settleMilliseconds) index,
    ];
  }

  Facing _majorityFacing(List<PoseFrame> frames, List<int> candidates) {
    final left = candidates
        .where((index) => detectFacing(frames[index]) == Facing.left)
        .length;
    return left * 2 > candidates.length ? Facing.left : Facing.right;
  }

  /// Measures [criterion] on every candidate frame (settled, in view) where
  /// all its points are seen confidently, and records in [lowJointsByFrame]
  /// the joints that were not.
  _CriterionSample _sampleCriterion(
    Criterion criterion,
    List<PoseFrame> frames,
    List<int> candidates,
    Facing facing,
    Map<int, Set<BodyJoint>> lowJointsByFrame,
  ) {
    final sides = usesEachSide(criterion.metric)
        ? const [BodySide.left, BodySide.right]
        : const <BodySide?>[null];
    final valuesBySide = {for (final side in sides) side: <int, double>{}};
    for (final index in candidates) {
      final frame = frames[index];
      final lowJoints = lowJointsByFrame.putIfAbsent(index, () => {});
      final measured = <BodySide?, double>{};
      for (final side in sides) {
        final unseen = _unseenJoints(criterion, frame, facing, side);
        lowJoints.addAll(unseen);
        final value = unseen.isEmpty
            ? measureMetric(criterion.metric, frame, facing, eachSide: side)
            : null;
        if (value != null) {
          measured[side] = value;
        }
      }
      // A frame counts only when every side could be measured, so both
      // sides of an `each` criterion are judged on the same frames.
      if (measured.length == sides.length) {
        for (final MapEntry(key: side, value: value) in measured.entries) {
          valuesBySide[side]![index] = value;
        }
      }
    }
    return _CriterionSample(criterion, valuesBySide);
  }

  /// Joints of [criterion]'s points that are missing or below
  /// [minimumLikelihood] in [frame].
  Set<BodyJoint> _unseenJoints(
    Criterion criterion,
    PoseFrame frame,
    Facing facing,
    BodySide? eachSide,
  ) {
    final unseen = <BodyJoint>{};
    for (final point in criterion.metric.requiredPoints) {
      // Front and back are told apart by the ankles: with an ankle unseen
      // the legs could be swapped, so the point is not trusted either.
      if (point.side == BodySide.front || point.side == BodySide.back) {
        if (!_bothAnklesSeen(frame)) {
          unseen.add(BodyJoint.ankle);
          continue;
        }
      }
      final resolved = resolvePoint(frame, point, facing, eachSide: eachSide);
      if (resolved == null || resolved.likelihood < minimumLikelihood) {
        unseen.add(point.joint);
      }
    }
    return unseen;
  }

  bool _bothAnklesSeen(PoseFrame frame) {
    return [LandmarkType.leftAnkle, LandmarkType.rightAnkle].every((type) {
      final landmark = frame.landmarks[type];
      return landmark != null && landmark.likelihood >= minimumLikelihood;
    });
  }

  /// Joints unseen in at least half of the [frameCount] in-view frames, in
  /// [BodyJoint] order.
  List<BodyJoint> _jointsMissingInHalf(
    Map<int, Set<BodyJoint>> lowJointsByFrame,
    int frameCount,
  ) {
    return [
      for (final joint in BodyJoint.values)
        if (lowJointsByFrame.values.where((set) => set.contains(joint)).length *
                2 >=
            frameCount)
          joint,
    ];
  }

  /// Scores each side of the sample and keeps the worse one.
  _ScoredCriterion _scoreSample(
    _CriterionSample sample,
    Strictness strictness,
  ) {
    final criterion = sample.criterion;
    final tolerance = criterion.tolerance * strictness.toleranceFactor;
    _ScoredCriterion? worst;
    for (final values in sample.valuesBySide.values) {
      final measured = _median(values.values.toList());
      final distance = (measured - criterion.target).abs();
      final score = distance <= tolerance
          ? 1.0
          : math.max(0.0, 1 - (distance - tolerance) / (2 * tolerance));
      final deviation = distance <= tolerance
          ? Deviation.none
          : measured < criterion.target
          ? Deviation.low
          : Deviation.high;
      final candidate = _ScoredCriterion(
        CriterionResult(
          criterion: criterion,
          measured: measured,
          score: score,
          deviation: deviation,
        ),
        values,
        tolerance,
      );
      if (worst == null || candidate.result.score < worst.result.score) {
        worst = candidate;
      }
    }
    return worst!;
  }

  int _totalScore(List<_ScoredCriterion> scored) {
    var weighted = 0.0;
    var weights = 0.0;
    for (final item in scored) {
      weighted += item.result.criterion.weight * item.result.score;
      weights += item.result.criterion.weight;
    }
    return (100 * weighted / weights).round();
  }

  List<CriterionResult> _ordered(List<_ScoredCriterion> scored) {
    final results = [for (final item in scored) item.result];
    final failing = results
        .where((result) => result.deviation != Deviation.none)
        .toList();
    // List.sort is not stable; the program order breaks ties explicitly.
    failing.sort((a, b) {
      final byLoss = _weightedLoss(b).compareTo(_weightedLoss(a));
      return byLoss != 0
          ? byLoss
          : results.indexOf(a).compareTo(results.indexOf(b));
    });
    return [
      ...failing,
      ...results.where((result) => result.deviation == Deviation.none),
    ];
  }

  double _weightedLoss(CriterionResult result) {
    return result.criterion.weight * (1 - result.score);
  }

  int _nearestInTime(List<PoseFrame> frames, List<int> candidates, int target) {
    return _argMin(
      candidates,
      (index) => (frames[index].timestampMs - target).abs().toDouble(),
    );
  }

  /// The candidate frame whose measurements sit closest to the medians, in
  /// tolerance units summed over the criteria.
  int _closestToMedians(List<_ScoredCriterion> scored, List<int> candidates) {
    return _argMin(candidates, (index) {
      var cost = 0.0;
      for (final item in scored) {
        final value = item.values[index];
        cost += value == null
            ? _unmeasurablePenalty
            : (value - item.result.measured).abs() / item.tolerance;
      }
      return cost;
    });
  }

  /// The first of [indices] with the lowest [cost].
  int _argMin(List<int> indices, double Function(int index) cost) {
    var best = indices.first;
    var bestCost = cost(best);
    for (final index in indices.skip(1)) {
      final current = cost(index);
      if (current < bestCost) {
        best = index;
        bestCost = current;
      }
    }
    return best;
  }

  double _median(List<double> values) {
    final sorted = [...values]..sort();
    final middle = sorted.length ~/ 2;
    return sorted.length.isOdd
        ? sorted[middle]
        : (sorted[middle - 1] + sorted[middle]) / 2;
  }
}

/// Per-frame measurements of one criterion, keyed by side (`null` when the
/// metric has no `each` side) and then by frame index.
class _CriterionSample {
  const _CriterionSample(this.criterion, this.valuesBySide);

  final Criterion criterion;
  final Map<BodySide?, Map<int, double>> valuesBySide;

  int get usableCount => valuesBySide.values.first.length;
}

class _ScoredCriterion {
  const _ScoredCriterion(this.result, this.values, this.tolerance);

  final CriterionResult result;

  /// Measurements of the side that was kept, by frame index.
  final Map<int, double> values;
  final double tolerance;
}
