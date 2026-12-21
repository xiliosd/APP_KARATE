import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'practice_attempt.dart';

abstract class ProgressRepository {
  /// Stores [attempt] and returns its new id.
  Future<int> saveAttempt(PracticeAttempt attempt);

  /// Newest first.
  Future<List<PracticeAttempt>> attemptsFor(String elementId, {int limit = 50});

  Future<Map<String, ElementProgress>> summary();
}

class SqfliteProgressRepository implements ProgressRepository {
  SqfliteProgressRepository._(this._database, this._photosDirectory);

  static const int _recentWindow = 10;
  static const int _trendHalf = 5;
  static const int _failureWindow = 20;

  final Database _database;
  final Directory _photosDirectory;

  /// [photosDirectory] must be app-private storage.
  static Future<SqfliteProgressRepository> open({
    required DatabaseFactory databaseFactory,
    required String path,
    required Directory photosDirectory,
  }) async {
    final database = await databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (database, version) => database.execute('''
          CREATE TABLE attempts (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            element_id TEXT NOT NULL,
            performed_at INTEGER NOT NULL,
            score INTEGER NOT NULL,
            failed_criteria TEXT NOT NULL,
            photo_path TEXT
          )
        '''),
        onOpen: (database) => database.execute(
          'CREATE INDEX IF NOT EXISTS attempts_element '
          'ON attempts (element_id, performed_at)',
        ),
      ),
    );
    return SqfliteProgressRepository._(database, photosDirectory);
  }

  Future<void> close() => _database.close();

  @override
  Future<int> saveAttempt(PracticeAttempt attempt) async {
    final id = await _database.insert('attempts', {
      'element_id': attempt.elementId,
      'performed_at': attempt.performedAt.millisecondsSinceEpoch,
      'score': attempt.score,
      'failed_criteria': jsonEncode(attempt.failedCriterionIds),
      'photo_path': null,
    });
    final source = attempt.photoPath;
    if (source != null) await _storePhoto(id, source);
    return id;
  }

  /// The score matters more than the photo: a file-system failure leaves
  /// the attempt saved without a photo instead of failing (and being retried
  /// as a duplicate).
  Future<void> _storePhoto(int id, String source) async {
    try {
      await _photosDirectory.create(recursive: true);
      final target = p.join(_photosDirectory.path, '$id.jpg');
      await File(source).copy(target);
      await _database.update(
        'attempts',
        {'photo_path': target},
        where: 'id = ?',
        whereArgs: [id],
      );
    } on FileSystemException {
      return;
    }
  }

  @override
  Future<List<PracticeAttempt>> attemptsFor(
    String elementId, {
    int limit = 50,
  }) async {
    final rows = await _database.query(
      'attempts',
      where: 'element_id = ?',
      whereArgs: [elementId],
      orderBy: 'performed_at DESC, id DESC',
      limit: limit,
    );
    return rows.map(_attemptFromRow).toList();
  }

  @override
  Future<Map<String, ElementProgress>> summary() async {
    final elementIds = await _database.rawQuery(
      'SELECT DISTINCT element_id FROM attempts',
    );
    final result = <String, ElementProgress>{};
    for (final row in elementIds) {
      final elementId = row['element_id']! as String;
      result[elementId] = await _progressFor(elementId);
    }
    return result;
  }

  Future<ElementProgress> _progressFor(String elementId) async {
    final count =
        Sqflite.firstIntValue(
          await _database.rawQuery(
            'SELECT COUNT(*) FROM attempts WHERE element_id = ?',
            [elementId],
          ),
        ) ??
        0;
    final recent = await attemptsFor(elementId, limit: _failureWindow);
    final scores = recent.map((attempt) => attempt.score).toList();
    final lastTen = scores.take(_recentWindow);
    return ElementProgress(
      elementId: elementId,
      attemptCount: count,
      bestRecentScore: lastTen.reduce((a, b) => a > b ? a : b),
      trend: _trend(scores),
      mostFrequentFailedCriterionId: _mostFrequentFailure(recent),
    );
  }

  /// [newestFirst] holds the scores of the latest attempts, newest first.
  double? _trend(List<int> newestFirst) {
    if (newestFirst.length < _recentWindow) return null;
    double mean(Iterable<int> values) =>
        values.reduce((a, b) => a + b) / values.length;
    final latest = mean(newestFirst.take(_trendHalf));
    final previous = mean(newestFirst.skip(_trendHalf).take(_trendHalf));
    return latest - previous;
  }

  String? _mostFrequentFailure(List<PracticeAttempt> attempts) {
    final counts = <String, int>{};
    for (final attempt in attempts) {
      for (final id in attempt.failedCriterionIds) {
        counts[id] = (counts[id] ?? 0) + 1;
      }
    }
    if (counts.isEmpty) return null;
    return counts.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  }

  PracticeAttempt _attemptFromRow(Map<String, Object?> row) {
    final failed = jsonDecode(row['failed_criteria']! as String) as List;
    return PracticeAttempt(
      id: row['id']! as int,
      elementId: row['element_id']! as String,
      performedAt: DateTime.fromMillisecondsSinceEpoch(
        row['performed_at']! as int,
        isUtc: true,
      ),
      score: row['score']! as int,
      failedCriterionIds: failed.cast<String>(),
      photoPath: row['photo_path'] as String?,
    );
  }
}
