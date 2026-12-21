import 'package:app_karate/domain/program/localized_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const text = LocalizedText({'es': 'Rodilla', 'en': 'Knee'});

  test('resolve returns requested language', () {
    expect(text.resolve('en', 'es'), 'Knee');
  });

  test('resolve falls back to default language when missing', () {
    expect(text.resolve('it', 'es'), 'Rodilla');
  });

  test('resolve falls back to first value when default also missing', () {
    const onlyEnglish = LocalizedText({'en': 'Knee'});

    expect(onlyEnglish.resolve('it', 'es'), 'Knee');
  });

  test('resolve skips blank translations', () {
    const blank = LocalizedText({'en': '  ', 'es': 'Rodilla'});

    expect(blank.resolve('en', 'es'), 'Rodilla');
  });

  test('resolve returns empty string only when there are no values', () {
    expect(const LocalizedText({}).resolve('en', 'es'), '');
  });

  test('hasText reports whether a language has non blank text', () {
    expect(text.hasText('es'), isTrue);
    expect(text.hasText('it'), isFalse);
  });
}
