import 'dart:io';

import 'package:app_karate/data/progress/practice_attempt.dart';
import 'package:app_karate/data/progress/progress_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late SqfliteProgressRepository repository;
  late Directory photosDirectory;
  var clock = DateTime.utc(2026, 1, 1);

  PracticeAttempt attempt(
    int score, {
    String elementId = 'kiba-dachi',
    List<String> failed = const [],
    String? photoPath,
  }) {
    clock = clock.add(const Duration(minutes: 1));
    return PracticeAttempt(
      elementId: elementId,
      performedAt: clock,
      score: score,
      failedCriterionIds: failed,
      photoPath: photoPath,
    );
  }

  setUp(() async {
    clock = DateTime.utc(2026, 1, 1);
    photosDirectory = Directory.systemTemp.createTempSync('photos_');
    repository = await SqfliteProgressRepository.open(
      databaseFactory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
      photosDirectory: photosDirectory,
    );
  });

  tearDown(() async {
    await repository.close();
    photosDirectory.deleteSync(recursive: true);
  });

  Future<void> saveScores(
    List<int> scores, {
    String elementId = 'kiba-dachi',
  }) async {
    for (final score in scores) {
      await repository.saveAttempt(attempt(score, elementId: elementId));
    }
  }

  test('saves and reads attempts newest first', () async {
    final firstId = await repository.saveAttempt(
      attempt(60, failed: ['knee', 'torso']),
    );
    await repository.saveAttempt(attempt(80));

    final attempts = await repository.attemptsFor('kiba-dachi');

    expect(attempts.map((a) => a.score), [80, 60]);
    expect(attempts.last.id, firstId);
    expect(attempts.last.failedCriterionIds, ['knee', 'torso']);
    expect(
      attempts.last.performedAt,
      clock.subtract(const Duration(minutes: 1)),
    );
  });

  test('attemptsFor respects the limit and the element', () async {
    await saveScores([1, 2, 3]);
    await saveScores([9], elementId: 'otro');

    expect(await repository.attemptsFor('kiba-dachi', limit: 2), hasLength(2));
    expect(await repository.attemptsFor('otro'), hasLength(1));
  });

  test('summary best recent score uses last 10', () async {
    await saveScores([100, ...List.filled(10, 50)]);

    final progress = (await repository.summary())['kiba-dachi']!;

    expect(progress.attemptCount, 11);
    expect(progress.bestRecentScore, 50);
  });

  test('trend null with fewer than 10 attempts', () async {
    await saveScores(List.filled(9, 70));

    expect((await repository.summary())['kiba-dachi']!.trend, isNull);
  });

  test('trend positive when improving', () async {
    await saveScores([50, 50, 50, 50, 50, 70, 70, 70, 70, 70]);

    expect((await repository.summary())['kiba-dachi']!.trend, 20);
  });

  test('most frequent failed criterion', () async {
    await repository.saveAttempt(attempt(40, failed: ['knee', 'torso']));
    await repository.saveAttempt(attempt(40, failed: ['torso']));
    await repository.saveAttempt(attempt(40, failed: ['torso', 'stance']));
    await repository.saveAttempt(attempt(90));

    final progress = (await repository.summary())['kiba-dachi']!;

    expect(progress.mostFrequentFailedCriterionId, 'torso');
  });

  test('most frequent failed criterion is null when nothing failed', () async {
    await saveScores([90]);

    expect(
      (await repository.summary())['kiba-dachi']!.mostFrequentFailedCriterionId,
      isNull,
    );
  });

  test('element id with quotes is stored safely', () async {
    const hostile = "kiba'; DROP TABLE attempts;--";

    await repository.saveAttempt(attempt(77, elementId: hostile));
    await saveScores([10]);

    final attempts = await repository.attemptsFor(hostile);
    expect(attempts.single.elementId, hostile);
    expect(attempts.single.score, 77);
    expect(await repository.attemptsFor('kiba-dachi'), hasLength(1));
    expect((await repository.summary()).keys, contains(hostile));
  });

  test('photo is stored in the private photos directory', () async {
    final source = File(
      '${photosDirectory.path}${Platform.pathSeparator}tmp.jpg',
    )..writeAsBytesSync([1, 2, 3]);

    final id = await repository.saveAttempt(
      attempt(88, photoPath: source.path),
    );

    final saved = (await repository.attemptsFor('kiba-dachi')).single;
    expect(saved.id, id);
    expect(
      saved.photoPath,
      '${photosDirectory.path}${Platform.pathSeparator}$id.jpg',
    );
    expect(File(saved.photoPath!).readAsBytesSync(), [1, 2, 3]);
  });

  test('photo copy failure keeps attempt without photo', () async {
    final missing = '${photosDirectory.path}${Platform.pathSeparator}no.jpg';

    final id = await repository.saveAttempt(attempt(70, photoPath: missing));

    final saved = (await repository.attemptsFor('kiba-dachi')).single;
    expect(saved.id, id);
    expect(saved.photoPath, isNull);
  });

  test('attempt without photo keeps photoPath null', () async {
    await saveScores([50]);

    expect(
      (await repository.attemptsFor('kiba-dachi')).single.photoPath,
      isNull,
    );
  });
}
