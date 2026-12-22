import 'package:flutter/material.dart';

import '../../application/practice_session_controller.dart';
import '../../domain/evaluation/evaluation_result.dart';
import '../../domain/evaluation/body_geometry.dart';
import '../../domain/pose/landmark_type.dart';
import '../../domain/pose/pose_frame.dart';
import '../../domain/program/body_point.dart';
import '../../domain/program/element.dart';
import '../../domain/program/metric.dart';
import '../../l10n/app_localizations.dart';
import 'skeleton_painter.dart';

/// The result of one repetition: name and score, the frozen photo with the
/// skeleton (faulty joints thicker), corrections, what passed and what the
/// camera cannot check.
///
/// Errors are never shown by colour alone: each has an icon and a spoken
/// "Corrección" prefix, and faulty bones are drawn thicker.
class ResultCard extends StatelessWidget {
  const ResultCard({
    super.key,
    required this.outcome,
    required this.languageCode,
    required this.defaultLanguage,
    this.onRepeat,
  });

  final RepetitionOutcome outcome;
  final String languageCode;

  /// The program's language, used when a text lacks [languageCode].
  final String defaultLanguage;
  final VoidCallback? onRepeat;

  static const double _maxPhotoHeight = 360;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final element = outcome.element;
    final result = outcome.result;
    final secondaryName = element.name.resolve(languageCode, defaultLanguage);
    // Not a single merged node: the photo, score and each correction are read
    // (and navigated) separately.
    return Card(
      semanticContainer: false,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 4,
              children: [
                Semantics(
                  header: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        element.japaneseName,
                        style: theme.textTheme.titleLarge,
                      ),
                      if (secondaryName.isNotEmpty)
                        Text(secondaryName, style: theme.textTheme.bodyMedium),
                    ],
                  ),
                ),
                if (result is Evaluated)
                  Semantics(
                    label: strings.resultScoreSemantics(result.score),
                    excludeSemantics: true,
                    child: Text(
                      strings.resultScore(result.score),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            if (outcome.photo != null || outcome.frame != null) ...[
              const SizedBox(height: 12),
              _buildPhoto(context, strings),
            ],
            const SizedBox(height: 12),
            switch (result) {
              Evaluated() => _buildEvaluated(context, strings, result),
              NotEvaluable() => _buildNotEvaluable(strings, result),
            },
            if (onRepeat != null) ...[
              const SizedBox(height: 12),
              Tooltip(
                message: strings.practiceRepeatTooltip(element.japaneseName),
                child: OutlinedButton.icon(
                  onPressed: onRepeat,
                  icon: const Icon(Icons.replay),
                  label: Text(strings.practiceRepeat),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPhoto(BuildContext context, AppLocalizations strings) {
    final result = outcome.result;
    final name = outcome.element.japaneseName;
    final frame = outcome.frame;
    final photo = outcome.photo;
    final label = switch (result) {
      Evaluated() => strings.resultPhotoLabel(name, result.score),
      NotEvaluable() => strings.resultPhotoLabelNotEvaluable(name),
    };
    final highlighted = result is Evaluated && frame != null
        ? highlightedLandmarks(result, outcome.element, frame)
        : const <LandmarkType>{};
    return Semantics(
      image: true,
      label: label,
      child: ExcludeSemantics(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: _maxPhotoHeight),
            child: AspectRatio(
              aspectRatio: frameAspectRatio(frame),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const ColoredBox(color: Colors.black),
                    if (photo != null)
                      Image.memory(
                        photo,
                        fit: BoxFit.fill,
                        gaplessPlayback: true,
                        errorBuilder: (context, error, stackTrace) =>
                            const SizedBox.shrink(),
                      ),
                    if (frame != null)
                      CustomPaint(
                        painter: SkeletonPainter(
                          frame,
                          highlighted: highlighted,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEvaluated(
    BuildContext context,
    AppLocalizations strings,
    Evaluated result,
  ) {
    final theme = Theme.of(context);
    final rows = <Widget>[];
    for (final criterionResult in result.results) {
      final criterion = criterionResult.criterion;
      final deviation = criterionResult.deviation;
      if (deviation == Deviation.none) {
        final text = criterion.label.resolve(languageCode, defaultLanguage);
        rows.add(
          _CriterionRow(
            icon: Icons.check_circle,
            iconColor: Colors.green.shade800,
            semanticPrefix: strings.resultCorrectPrefix,
            text: text,
          ),
        );
      } else {
        final correction = deviation == Deviation.low
            ? criterion.correctionWhenLow
            : criterion.correctionWhenHigh;
        rows.add(
          _CriterionRow(
            icon: Icons.warning_amber,
            iconColor: Colors.orange.shade900,
            semanticPrefix: strings.resultCorrectionPrefix,
            text: correction.resolve(languageCode, defaultLanguage),
            emphasized: true,
          ),
        );
      }
    }
    final notChecked = [
      for (final item in result.notChecked)
        item.resolve(languageCode, defaultLanguage),
    ].where((text) => text.isNotEmpty).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...rows,
        if (notChecked.isNotEmpty) ...[
          const SizedBox(height: 8),
          Semantics(
            header: true,
            child: Text(
              strings.resultNotCheckedHeading,
              style: theme.textTheme.titleSmall,
            ),
          ),
          for (final text in notChecked)
            Padding(padding: const EdgeInsets.only(top: 2), child: Text(text)),
        ],
        if (!outcome.saved) ...[
          const SizedBox(height: 8),
          Text(strings.resultNotSaved, style: theme.textTheme.bodySmall),
        ],
      ],
    );
  }

  Widget _buildNotEvaluable(AppLocalizations strings, NotEvaluable result) {
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ExcludeSemantics(child: Icon(Icons.info_outline)),
          const SizedBox(width: 8),
          Expanded(child: Text(notEvaluableText(strings, result))),
        ],
      ),
    );
  }
}

class _CriterionRow extends StatelessWidget {
  const _CriterionRow({
    required this.icon,
    required this.iconColor,
    required this.semanticPrefix,
    required this.text,
    this.emphasized = false,
  });

  final IconData icon;
  final Color iconColor;
  final String semanticPrefix;
  final String text;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$semanticPrefix: $text',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: iconColor),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: emphasized
                    ? const TextStyle(fontWeight: FontWeight.bold)
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The text explaining why a repetition could not be judged. For
/// `bodyNotVisible` it names the missing body part when it is known and
/// falls back to a generic sentence when [NotEvaluable.missingJoints] is
/// empty.
String notEvaluableText(AppLocalizations strings, NotEvaluable result) {
  return switch (result.reason) {
    NotEvaluableReason.wrongView => strings.resultNotEvaluableWrongView,
    NotEvaluableReason.tooFewFrames => strings.resultNotEvaluableTooFewFrames,
    NotEvaluableReason.notEvaluableElement => strings.resultNotEvaluableElement,
    NotEvaluableReason.bodyNotVisible => _bodyNotVisibleText(
      strings,
      result.missingJoints,
    ),
  };
}

String _bodyNotVisibleText(AppLocalizations strings, List<BodyJoint> missing) {
  bool hasAny(Set<BodyJoint> group) => missing.any(group.contains);
  if (hasAny({BodyJoint.ankle, BodyJoint.heel, BodyJoint.footIndex})) {
    return strings.resultNotVisibleFeet;
  }
  if (hasAny({BodyJoint.knee})) {
    return strings.resultNotVisibleKnees;
  }
  if (hasAny({BodyJoint.hip})) {
    return strings.resultNotVisibleHips;
  }
  if (hasAny({BodyJoint.shoulder})) {
    return strings.resultNotVisibleShoulders;
  }
  if (hasAny({BodyJoint.elbow, BodyJoint.wrist})) {
    return strings.resultNotVisibleArms;
  }
  if (hasAny({BodyJoint.nose})) {
    return strings.resultNotVisibleHead;
  }
  return strings.resultNotVisibleGeneric;
}

/// Landmarks to draw thicker: those a failing criterion measures, resolved
/// in [frame] with the engine's rules (front view faces right; side view
/// uses [detectFacing]; `front`/`back` follow the leading ankle), so a
/// failing front knee never paints the correct back knee. For an angle it is
/// the joint where the angle is; the reference points of an offset only
/// normalise it, so they are not blamed.
Set<LandmarkType> highlightedLandmarks(
  Evaluated result,
  KarateElement element,
  PoseFrame frame,
) {
  final facing = element.cameraView == CameraView.front
      ? Facing.right
      : detectFacing(frame);
  final landmarks = <LandmarkType>{};
  for (final criterionResult in result.results) {
    if (criterionResult.deviation == Deviation.none) {
      continue;
    }
    final metric = criterionResult.criterion.metric;
    final points = switch (metric) {
      JointAngleMetric() => [metric.vertex],
      SegmentTiltMetric() => [metric.from, metric.to],
      NormalizedOffsetMetric() => [metric.a, metric.b],
    };
    for (final point in points) {
      landmarks.addAll(landmarksOf(frame, point, facing));
    }
  }
  return landmarks;
}

/// Width over height of the image a frame was detected in; portrait 3:4
/// when there is no frame yet.
double frameAspectRatio(PoseFrame? frame) {
  return frame == null || frame.imageHeight == 0
      ? 3 / 4
      : frame.imageWidth / frame.imageHeight;
}
