import 'dart:io';
import 'dart:typed_data';

import 'package:app_karate/data/progress/temporary_photo_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

Uint8List _jpeg(int width, int height) {
  return img.encodeJpg(img.Image(width: width, height: height));
}

void main() {
  late Directory directory;
  late TemporaryPhotoStore store;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('photo_store_');
    store = TemporaryPhotoStore(directory: () async => directory);
  });

  tearDown(() => directory.deleteSync(recursive: true));

  test('save writes the jpeg inside the given directory', () async {
    final jpeg = _jpeg(40, 30);

    final path = await store.save(jpeg, 3);

    expect(path, startsWith(directory.path));
    expect(path, endsWith('practice-photo-3.jpg'));
    // Already a thumbnail: kept as it came.
    expect(File(path).readAsBytesSync(), jpeg);
  });

  test('save shrinks a camera photo to a thumbnail', () async {
    final path = await store.save(_jpeg(480, 640), 1);

    final saved = File(path).readAsBytesSync();
    final decoded = img.decodeJpg(saved)!;
    expect(decoded.height, TemporaryPhotoStore.thumbnailLongestSide);
    expect(decoded.width, 240);
    expect(saved.length, lessThan(_jpeg(480, 640).length));
  });

  test('a landscape photo keeps its proportions', () async {
    final path = await store.save(_jpeg(640, 480), 1);

    final decoded = img.decodeJpg(File(path).readAsBytesSync())!;
    expect(decoded.width, TemporaryPhotoStore.thumbnailLongestSide);
    expect(decoded.height, 240);
  });

  test('bytes that are not a picture are not stored', () async {
    await expectLater(
      store.save(Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]), 1),
      throwsArgumentError,
    );
    expect(directory.listSync(), isEmpty);
  });

  test('repetition numbers keep files apart', () async {
    final first = await store.save(_jpeg(10, 10), 1);
    final second = await store.save(_jpeg(20, 20), 2);

    expect(first, isNot(second));
    expect(img.decodeJpg(File(first).readAsBytesSync())!.width, 10);
  });

  test('discard deletes the file and ignores a missing one', () async {
    final path = await store.save(_jpeg(10, 10), 1);

    await store.discard(path);
    await store.discard(path);

    expect(File(path).existsSync(), isFalse);
  });
}
