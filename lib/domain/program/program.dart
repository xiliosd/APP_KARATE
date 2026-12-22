import 'element.dart';
import 'json_reader.dart';
import 'localized_text.dart';

export 'json_reader.dart' show ProgramFormatException;

/// An element a grade asks for, with an optional note (e.g. "left side only").
class Requirement {
  const Requirement({required this.elementId, this.note});

  factory Requirement.fromJson(JsonReader reader) {
    return Requirement(
      elementId: reader.string('elementId'),
      note: reader.optionalLocalizedText('note'),
    );
  }

  final String elementId;
  final LocalizedText? note;
}

/// A belt level (kyu/dan) and what its exam requires.
class Grade {
  const Grade({
    required this.id,
    required this.order,
    required this.name,
    required this.beltColor,
    required this.requirements,
  });

  factory Grade.fromJson(JsonReader reader) {
    return Grade(
      id: reader.string('id'),
      order: reader.integer('order'),
      name: reader.localizedText('name'),
      beltColor: reader.string('beltColor'),
      requirements: [
        for (final item in reader.objectList('requirements'))
          Requirement.fromJson(item),
      ],
    );
  }

  final String id;
  final int order;
  final LocalizedText name;
  final String beltColor;
  final List<Requirement> requirements;
}

/// A full exam program: grades plus the catalog of elements they refer to.
class Program {
  const Program({
    required this.id,
    required this.name,
    required this.version,
    required this.author,
    required this.defaultLanguage,
    required this.grades,
    required this.catalog,
    required this.sources,
  });

  factory Program.fromJson(Map<String, dynamic> json) {
    final reader = JsonReader(json, '');
    final catalogReader = reader.object('catalog');
    return Program(
      id: reader.string('id'),
      name: reader.localizedText('name'),
      version: reader.string('version'),
      author: reader.string('author'),
      defaultLanguage: reader.string('defaultLanguage'),
      grades: [
        for (final item in reader.objectList('grades')) Grade.fromJson(item),
      ],
      catalog: {
        for (final key in catalogReader.map.keys)
          key: KarateElement.fromJson(catalogReader.object(key)),
      },
      sources: reader.stringList('sources'),
    );
  }

  final String id;
  final LocalizedText name;
  final String version;
  final String author;
  final String defaultLanguage;
  final List<Grade> grades;
  final Map<String, KarateElement> catalog;
  final List<String> sources;

  /// What the camera can judge in [grade]: its requirements whose element
  /// has criteria, in program order. The rest is study-only.
  List<KarateElement> practicableElements(Grade grade) {
    return [
      for (final requirement in grade.requirements)
        if (catalog[requirement.elementId]?.evaluation ==
            EvaluationMode.criteria)
          catalog[requirement.elementId]!,
    ];
  }
}
