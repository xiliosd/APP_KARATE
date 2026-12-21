import 'dart:io';

const double domainMinimumPercent = 80;
const double totalMinimumPercent = 60;
const String _domainPrefix = 'lib/domain/';
const List<String> _excludedPrefixes = ['lib/l10n/'];

/// Revisa un informe lcov y devuelve los incumplimientos de cobertura
/// (lista vacía si todo cumple). El dominio es crítico: exige más que el resto.
List<String> checkCoverage(String lcovContent) {
  var totalFound = 0;
  var totalHit = 0;
  var domainFound = 0;
  var domainHit = 0;
  var currentFile = '';
  var currentFound = 0;
  var currentHit = 0;

  for (final line in lcovContent.split('\n')) {
    final text = line.trim();
    if (text.startsWith('SF:')) {
      currentFile = text.substring(3).replaceAll(r'\', '/');
      currentFound = 0;
      currentHit = 0;
    } else if (text.startsWith('LF:')) {
      currentFound = int.parse(text.substring(3));
    } else if (text.startsWith('LH:')) {
      currentHit = int.parse(text.substring(3));
    } else if (text == 'end_of_record') {
      final isExcluded = _excludedPrefixes.any(currentFile.startsWith);
      if (currentFile.startsWith('lib/') && !isExcluded) {
        totalFound += currentFound;
        totalHit += currentHit;
        if (currentFile.startsWith(_domainPrefix)) {
          domainFound += currentFound;
          domainHit += currentHit;
        }
      }
    }
  }

  // Un informe sin líneas de lib/ (vacío o de otro proyecto) nunca debe pasar.
  if (totalFound == 0) {
    return ['El informe no contiene líneas de lib/ (excluyendo lib/l10n/)'];
  }

  final errors = <String>[];
  // Mientras no exista código en lib/domain/ no hay nada que exigir allí;
  // en cuanto aparezca el primer archivo, se aplica el umbral completo.
  if (domainFound > 0) {
    _verifyThreshold(
      errors,
      _domainPrefix,
      domainHit,
      domainFound,
      domainMinimumPercent,
    );
  }
  _verifyThreshold(errors, 'lib/', totalHit, totalFound, totalMinimumPercent);
  return errors;
}

void _verifyThreshold(
  List<String> errors,
  String scope,
  int hit,
  int found,
  double minimumPercent,
) {
  final percent = hit * 100 / found;
  if (percent < minimumPercent) {
    errors.add(
      'Cobertura de $scope es ${percent.toStringAsFixed(1)} % '
      '(mínimo $minimumPercent %)',
    );
  }
}

void main(List<String> arguments) {
  if (arguments.isEmpty) {
    stderr.writeln('Uso: dart run tool/check_coverage.dart coverage/lcov.info');
    exit(2);
  }
  final errors = checkCoverage(File(arguments.first).readAsStringSync());
  if (errors.isEmpty) {
    stdout.writeln('Cobertura OK');
    return;
  }
  errors.forEach(stderr.writeln);
  exit(1);
}
