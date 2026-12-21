import 'json_reader.dart';
import 'localized_text.dart';
import 'metric.dart';

/// One measurable rule of a posture: the metric should be near [target],
/// within [tolerance]; [weight] sets its share of the score.
class Criterion {
  const Criterion({
    required this.id,
    required this.metric,
    required this.target,
    required this.tolerance,
    required this.weight,
    required this.label,
    required this.correctionWhenLow,
    required this.correctionWhenHigh,
  });

  factory Criterion.fromJson(JsonReader reader) {
    return Criterion(
      id: reader.string('id'),
      metric: Metric.fromJson(reader.object('metric')),
      target: reader.number('target'),
      tolerance: reader.number('tolerance'),
      weight: reader.number('weight'),
      label: reader.localizedText('label'),
      correctionWhenLow: reader.localizedText('correctionWhenLow'),
      correctionWhenHigh: reader.localizedText('correctionWhenHigh'),
    );
  }

  final String id;
  final Metric metric;
  final double target;
  final double tolerance;
  final double weight;
  final LocalizedText label;
  final LocalizedText correctionWhenLow;
  final LocalizedText correctionWhenHigh;
}
