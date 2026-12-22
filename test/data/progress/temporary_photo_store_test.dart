import 'dart:io';
import 'dart:typed_data';

import 'package:app_karate/data/progress/temporary_photo_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory directory;
  late TemporaryPhotoStore store;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('photo_store_');
    store = TemporaryPhotoStore(directory: () async => directory);
  });

  tearDown(() => directory.deleteSync(recursive: true));

  test('save writes the jpeg inside the given directory', () async {
    final jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]);

    final path = await store.save(jpeg, 3);

    expect(path, startsWith(directory.path));
    expect(path, endsWith('practice-photo-3.jpg'));
    expect(File(path).readAsBytesSync(), jpeg);
  });

  test('repetition numbers keep files apart', () async {
    final first = await store.save(Uint8List.fromList([1]), 1);
    final second = await store.save(Uint8List.fromList([2]), 2);

    expect(first, isNot(second));
    expect(File(first).readAsBytesSync(), [1]);
  });

  test('discard deletes the file and ignores a missing one', () async {
    final path = await store.save(Uint8List.fromList([1]), 1);

    await store.discard(path);
    await store.discard(path);

    expect(File(path).existsSync(), isFalse);
  });
}
