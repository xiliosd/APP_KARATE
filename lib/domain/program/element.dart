import 'criterion.dart';
import 'json_reader.dart';
import 'localized_text.dart';

enum ElementKind { dachi, technique, kihon, kata, kumite }

enum EvaluationMode { criteria, reference, none }

enum CameraView { side, front }

/// Something the program asks the practitioner to learn: a stance, technique,
/// kihon or kata. Named `KarateElement` to avoid clashing with Flutter's `Element`.
class KarateElement {
  const KarateElement({
    required this.id,
    required this.kind,
    required this.japaneseName,
    required this.name,
    required this.description,
    required this.cameraView,
    required this.evaluation,
    required this.criteria,
    required this.notChecked,
    required this.components,
    required this.sources,
  });

  factory KarateElement.fromJson(JsonReader reader) {
    return KarateElement(
      id: reader.string('id'),
      kind: reader.enumValue('kind', ElementKind.values),
      japaneseName: reader.string('japaneseName'),
      name: reader.localizedText('name'),
      description: reader.localizedText('description'),
      cameraView: reader.optionalEnumValue('cameraView', CameraView.values),
      evaluation: reader.enumValue('evaluation', EvaluationMode.values),
      criteria: [
        for (final item in reader.objectList('criteria', required: false))
          Criterion.fromJson(item),
      ],
      notChecked: reader.localizedTextList('notChecked'),
      components: reader.stringList('components'),
      sources: reader.stringList('sources'),
    );
  }

  final String id;
  final ElementKind kind;
  final String japaneseName;
  final LocalizedText name;
  final LocalizedText description;
  final CameraView? cameraView;
  final EvaluationMode evaluation;
  final List<Criterion> criteria;
  final List<LocalizedText> notChecked;
  final List<String> components;
  final List<String> sources;
}
