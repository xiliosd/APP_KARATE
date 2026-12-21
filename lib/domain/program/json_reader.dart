import 'localized_text.dart';

/// Thrown when the program JSON has a missing or mistyped field.
class ProgramFormatException implements Exception {
  const ProgramFormatException(this.message, {this.errors = const []});

  final String message;

  /// Every consistency problem found when validating a whole program.
  final List<String> errors;

  @override
  String toString() => 'ProgramFormatException: $message';
}

/// Reads typed fields from a JSON object and reports the full field path
/// (e.g. `catalog.zenkutsu-dachi.criteria[0].target`) when something is wrong.
class JsonReader {
  JsonReader(this.map, this.path);

  final Map<String, dynamic> map;
  final String path;

  String pathOf(String key) => path.isEmpty ? key : '$path.$key';

  ProgramFormatException error(String key, String problem) {
    return ProgramFormatException('${pathOf(key)}: $problem');
  }

  String string(String key) {
    final value = map[key];
    if (value is String) {
      return value;
    }
    throw error(key, value == null ? 'missing' : 'expected a string');
  }

  String? optionalString(String key) {
    return map[key] == null ? null : string(key);
  }

  double number(String key) {
    final value = map[key];
    if (value is num) {
      return value.toDouble();
    }
    throw error(key, value == null ? 'missing' : 'expected a number');
  }

  int integer(String key) {
    final value = map[key];
    if (value is int) {
      return value;
    }
    throw error(key, value == null ? 'missing' : 'expected an integer');
  }

  JsonReader object(String key) {
    final value = map[key];
    if (value is Map<String, dynamic>) {
      return JsonReader(value, pathOf(key));
    }
    throw error(key, value == null ? 'missing' : 'expected an object');
  }

  /// Readers for each object of a list; a missing list counts as empty only
  /// when [required] is false.
  List<JsonReader> objectList(String key, {bool required = true}) {
    final items = _list(key, required: required);
    return [
      for (var index = 0; index < items.length; index++)
        _itemReader(key, items, index),
    ];
  }

  List<String> stringList(String key) {
    final items = _list(key, required: false);
    return [
      for (var index = 0; index < items.length; index++)
        items[index] is String
            ? items[index] as String
            : throw error('$key[$index]', 'expected a string'),
    ];
  }

  LocalizedText localizedText(String key) => _toLocalizedText(object(key));

  LocalizedText? optionalLocalizedText(String key) {
    return map[key] == null ? null : localizedText(key);
  }

  List<LocalizedText> localizedTextList(String key) {
    return [
      for (final reader in objectList(key, required: false))
        _toLocalizedText(reader),
    ];
  }

  T enumValue<T extends Enum>(String key, List<T> values) {
    final name = string(key);
    for (final value in values) {
      if (value.name == name) {
        return value;
      }
    }
    throw error(key, 'unknown value "$name"');
  }

  T? optionalEnumValue<T extends Enum>(String key, List<T> values) {
    return map[key] == null ? null : enumValue(key, values);
  }

  List<dynamic> _list(String key, {required bool required}) {
    final value = map[key];
    if (value is List<dynamic>) {
      return value;
    }
    if (value == null && !required) {
      return const [];
    }
    throw error(key, value == null ? 'missing' : 'expected a list');
  }

  JsonReader _itemReader(String key, List<dynamic> items, int index) {
    final item = items[index];
    if (item is Map<String, dynamic>) {
      return JsonReader(item, '${pathOf(key)}[$index]');
    }
    throw error('$key[$index]', 'expected an object');
  }

  LocalizedText _toLocalizedText(JsonReader reader) {
    return LocalizedText({
      for (final key in reader.map.keys) key: reader.string(key),
    });
  }
}
