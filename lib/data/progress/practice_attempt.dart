/// One evaluated hold of an element.
class PracticeAttempt {
  const PracticeAttempt({
    this.id,
    required this.elementId,
    required this.performedAt,
    required this.score,
    this.failedCriterionIds = const [],
    this.photoPath,
  });

  final int? id;
  final String elementId;
  final DateTime performedAt;
  final int score;
  final List<String> failedCriterionIds;

  /// A photo kept in app-private storage; null when none was taken.
  final String? photoPath;
}

/// How the practitioner is doing in one element.
class ElementProgress {
  const ElementProgress({
    required this.elementId,
    required this.attemptCount,
    required this.bestRecentScore,
    this.trend,
    this.mostFrequentFailedCriterionId,
  });

  final String elementId;
  final int attemptCount;

  /// Best score among the last 10 attempts.
  final int bestRecentScore;

  /// Mean of the last 5 minus mean of the 5 before; null below 10 attempts.
  final double? trend;

  /// Criterion failed most often in the last 20 attempts.
  final String? mostFrequentFailedCriterionId;
}
