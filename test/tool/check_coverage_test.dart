import 'package:flutter_test/flutter_test.dart';

import '../../tool/check_coverage.dart';

String _record(String file, int found, int hit) =>
    'SF:$file\nLF:$found\nLH:$hit\nend_of_record\n';

void main() {
  test('fails when domain below 80', () {
    final lcov =
        _record('lib/domain/x.dart', 10, 7) +
        _record('lib/presentation/y.dart', 10, 10);

    final errors = checkCoverage(lcov);

    expect(errors, hasLength(1));
    expect(errors.single, contains('lib/domain/'));
  });

  test('passes when domain 80 and total 60', () {
    final lcov =
        _record('lib/domain/x.dart', 10, 8) +
        _record('lib/presentation/y.dart', 10, 5);

    expect(checkCoverage(lcov), isEmpty);
  });

  test('fails when total below 60', () {
    final lcov =
        _record('lib/domain/x.dart', 10, 8) +
        _record('lib/presentation/y.dart', 30, 5);

    final errors = checkCoverage(lcov);

    expect(errors, hasLength(1));
    expect(errors.single, contains('lib/'));
  });

  test('excludes generated localization files', () {
    final lcov =
        _record('lib/l10n/app_localizations.dart', 100, 0) +
        _record('lib/domain/x.dart', 10, 10);

    expect(checkCoverage(lcov), isEmpty);
  });

  test('normalizes Windows path separators', () {
    final lcov = _record(r'lib\domain\x.dart', 10, 7);

    expect(checkCoverage(lcov), hasLength(1));
  });

  test('passes domain check when no domain files yet', () {
    final lcov = _record('lib/presentation/y.dart', 10, 8);

    expect(checkCoverage(lcov), isEmpty);
  });

  test('fails when lcov has no lib lines', () {
    expect(checkCoverage(''), hasLength(1));
    expect(
      checkCoverage(_record('lib/l10n/app_localizations.dart', 10, 10)),
      hasLength(1),
    );
  });
}
