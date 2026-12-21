import 'body_point.dart';
import 'element.dart';
import 'localized_text.dart';
import 'program.dart';

/// Returns every consistency problem of [program]; empty means it is valid.
List<String> validateProgram(Program program) {
  final errors = <String>[];
  final language = program.defaultLanguage;

  void requireDefaultText(String where, LocalizedText? text) {
    if (text != null && !text.hasText(language)) {
      errors.add('$where: missing text in default language "$language"');
    }
  }

  requireDefaultText('name', program.name);
  final seenOrders = <int>{};
  for (final grade in program.grades) {
    if (!seenOrders.add(grade.order)) {
      errors.add('grade ${grade.id}: duplicate order ${grade.order}');
    }
    requireDefaultText('grade ${grade.id}.name', grade.name);
    for (final requirement in grade.requirements) {
      final where = 'grade ${grade.id}';
      if (!program.catalog.containsKey(requirement.elementId)) {
        errors.add(
          '$where: requirement references unknown element '
          '"${requirement.elementId}"',
        );
      }
      requireDefaultText(
        '$where.requirement ${requirement.elementId}.note',
        requirement.note,
      );
    }
  }
  for (final entry in program.catalog.entries) {
    _validateElement(
      program,
      entry.key,
      entry.value,
      errors,
      requireDefaultText,
    );
  }
  return errors;
}

void _validateElement(
  Program program,
  String key,
  KarateElement element,
  List<String> errors,
  void Function(String, LocalizedText?) requireDefaultText,
) {
  final where = 'element $key';
  if (element.id != key) {
    errors.add('$where: id "${element.id}" does not match its catalog key');
  }
  requireDefaultText('$where.name', element.name);
  requireDefaultText('$where.description', element.description);
  for (var index = 0; index < element.notChecked.length; index++) {
    requireDefaultText('$where.notChecked[$index]', element.notChecked[index]);
  }
  for (final component in element.components) {
    if (!program.catalog.containsKey(component)) {
      errors.add('$where: component references unknown element "$component"');
    }
  }
  if (element.evaluation != EvaluationMode.criteria) {
    return;
  }
  if (element.criteria.isEmpty) {
    errors.add('$where: criteria evaluation without criteria');
  }
  if (element.cameraView == null) {
    errors.add('$where: criteria evaluation without cameraView');
  }
  for (final criterion in element.criteria) {
    final at = '$where.criterion ${criterion.id}';
    if (criterion.tolerance <= 0) {
      errors.add('$at: tolerance must be positive');
    }
    if (criterion.weight <= 0) {
      errors.add('$at: weight must be positive');
    }
    requireDefaultText('$at.label', criterion.label);
    requireDefaultText('$at.correctionWhenLow', criterion.correctionWhenLow);
    requireDefaultText('$at.correctionWhenHigh', criterion.correctionWhenHigh);
    if (element.cameraView == CameraView.front) {
      for (final point in criterion.metric.requiredPoints) {
        if (point.side == BodySide.front || point.side == BodySide.back) {
          errors.add(
            '$at: point "$point" uses front/back side, which does '
            'not exist in front camera view',
          );
        }
      }
    }
  }
}
