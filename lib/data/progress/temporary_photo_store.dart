import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Writes practice photos to the app's private cache, where the progress
/// repository picks them up and copies them to its own storage.
///
/// Photos never go anywhere else; [discard] removes the temporary copy.
class TemporaryPhotoStore {
  TemporaryPhotoStore({Future<Directory> Function()? directory})
    : _directory = directory ?? getTemporaryDirectory;

  final Future<Directory> Function() _directory;

  /// Saves [jpeg] and returns its path; [repetitionNumber] keeps the names of
  /// one session apart.
  Future<String> save(Uint8List jpeg, int repetitionNumber) async {
    final directory = await _directory();
    final file = File(
      p.join(directory.path, 'practice-photo-$repetitionNumber.jpg'),
    );
    await file.writeAsBytes(jpeg, flush: true);
    return file.path;
  }

  Future<void> discard(String path) async {
    final file = File(path);
    if (file.existsSync()) {
      await file.delete();
    }
  }
}
