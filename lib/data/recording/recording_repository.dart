import 'dart:convert';
import 'dart:io';

import 'package:intl/intl.dart';

import '../../domain/pose/pose_sequence.dart';

/// Stores recorded [PoseSequence]s as JSON files (body points only, never
/// images), so they can be copied to a computer to calibrate criteria.
///
/// In production [baseDirectory] is `<external app storage>/recordings`,
/// reachable with
/// `adb pull /sdcard/Android/data/co.appkarate.app_karate/files/recordings`.
class RecordingRepository {
  RecordingRepository(this.baseDirectory);

  final Directory baseDirectory;

  static final DateFormat _timestampFormat = DateFormat('yyyyMMdd-HHmmss');

  /// Writes [sequence] as `<elementId>__<label-in-kebab>__<yyyyMMdd-HHmmss>.json`.
  /// A second recording in the same second gets a `-2`, `-3`… suffix instead
  /// of overwriting the first.
  Future<File> save(PoseSequence sequence) async {
    await baseDirectory.create(recursive: true);
    final baseName = [
      _toKebab(sequence.elementId, fallback: 'unknown'),
      _toKebab(sequence.label ?? '', fallback: 'unlabeled'),
      _timestampFormat.format(sequence.recordedAt),
    ].join('__');
    var file = _fileNamed('$baseName.json');
    for (var copy = 2; await file.exists(); copy++) {
      file = _fileNamed('$baseName-$copy.json');
    }
    return file.writeAsString(jsonEncode(sequence.toJson()), flush: true);
  }

  /// Saved recordings, sorted by file name.
  Future<List<File>> list() async {
    if (!await baseDirectory.exists()) {
      return [];
    }
    final files = await baseDirectory
        .list()
        .where((entity) => entity is File && entity.path.endsWith('.json'))
        .cast<File>()
        .toList();
    files.sort((a, b) => a.path.compareTo(b.path));
    return files;
  }

  File _fileNamed(String name) =>
      File('${baseDirectory.path}${Platform.pathSeparator}$name');
}

const Map<String, String> _accentFree = {
  'á': 'a',
  'à': 'a',
  'ä': 'a',
  'â': 'a',
  'é': 'e',
  'è': 'e',
  'ë': 'e',
  'ê': 'e',
  'í': 'i',
  'ì': 'i',
  'ï': 'i',
  'î': 'i',
  'ó': 'o',
  'ò': 'o',
  'ö': 'o',
  'ô': 'o',
  'ú': 'u',
  'ù': 'u',
  'ü': 'u',
  'û': 'u',
  'ñ': 'n',
  'ç': 'c',
};

/// File-safe kebab case: lower-case ASCII letters and digits joined by `-`.
String _toKebab(String text, {required String fallback}) {
  final lower = text.toLowerCase();
  final ascii = StringBuffer();
  for (final character in lower.split('')) {
    ascii.write(_accentFree[character] ?? character);
  }
  final kebab = ascii
      .toString()
      .replaceAll(RegExp('[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  return kebab.isEmpty ? fallback : kebab;
}
