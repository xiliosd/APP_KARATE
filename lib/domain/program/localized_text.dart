/// Text with one value per language code, e.g. `{"es": "...", "en": "..."}`.
class LocalizedText {
  const LocalizedText(this.values);

  final Map<String, String> values;

  bool hasText(String languageCode) {
    final value = values[languageCode];
    return value != null && value.trim().isNotEmpty;
  }

  /// Never returns a blank string while some translation exists, so a missing
  /// language shows the program's default language instead of an empty label.
  String resolve(String languageCode, String defaultLanguage) {
    for (final code in [languageCode, defaultLanguage]) {
      if (hasText(code)) {
        return values[code]!;
      }
    }
    for (final value in values.values) {
      if (value.trim().isNotEmpty) {
        return value;
      }
    }
    return '';
  }
}
