import 'package:app_karate/data/progress/practice_attempt.dart';
import 'package:app_karate/data/progress/progress_repository.dart';

/// [ProgressRepository] kept in a list; ids start at 1.
class InMemoryProgressRepository implements ProgressRepository {
  final List<PracticeAttempt> saved = [];

  /// What [summary] answers.
  Map<String, ElementProgress> summaryData = {};

  @override
  Future<int> saveAttempt(PracticeAttempt attempt) async {
    saved.add(attempt);
    return saved.length;
  }

  @override
  Future<List<PracticeAttempt>> attemptsFor(
    String elementId, {
    int limit = 50,
  }) async {
    return saved
        .where((attempt) => attempt.elementId == elementId)
        .toList()
        .reversed
        .take(limit)
        .toList();
  }

  @override
  Future<Map<String, ElementProgress>> summary() async => summaryData;
}
