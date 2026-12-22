import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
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

  /// The history keeps a thumbnail, not the camera photo: small enough that
  /// months of practice do not fill the phone.
  static const int thumbnailLongestSide = 320;

  /// Saves [jpeg] as a thumbnail and returns its path; [repetitionNumber]
  /// keeps the names of one session apart. Throws [ArgumentError] when
  /// [jpeg] is not a picture, and nothing is written.
  Future<String> save(Uint8List jpeg, int repetitionNumber) async {
    // Decoding and encoding take a while; the session's timers keep going.
    final thumbnail = await Isolate.run(
      () => shrinkJpeg(jpeg, longestSide: thumbnailLongestSide),
    );
    final directory = await _directory();
    final file = File(
      p.join(directory.path, 'practice-photo-$repetitionNumber.jpg'),
    );
    await file.writeAsBytes(thumbnail, flush: true);
    return file.path;
  }

  Future<void> discard(String path) async {
    final file = File(path);
    if (file.existsSync()) {
      await file.delete();
    }
  }
}

/// [jpeg] scaled down so that its longest side is at most [longestSide],
/// keeping its proportions; returned unchanged when already that small.
Uint8List shrinkJpeg(Uint8List jpeg, {required int longestSide}) {
  img.Image? image;
  try {
    image = img.decodeJpg(jpeg);
  } on img.ImageException {
    image = null;
  }
  if (image == null) {
    throw ArgumentError.value(jpeg.length, 'jpeg', 'not a JPEG picture');
  }
  if (image.width <= longestSide && image.height <= longestSide) {
    return jpeg;
  }
  final resized = image.width >= image.height
      ? img.copyResize(image, width: longestSide)
      : img.copyResize(image, height: longestSide);
  return img.encodeJpg(resized, quality: 80);
}
