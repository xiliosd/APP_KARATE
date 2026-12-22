import 'dart:typed_data';

import 'package:app_karate/data/pose/camera_frame_utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

/// NV21 image whose left half is white and right half black (grey chroma).
Uint8List _halfWhiteNv21(int width, int height) {
  final bytes = Uint8List(width * height * 3 ~/ 2);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      bytes[y * width + x] = x < width ~/ 2 ? 255 : 0;
    }
  }
  bytes.fillRange(width * height, bytes.length, 128);
  return bytes;
}

double _meanLuminance(img.Image image, int x0, int y0, int x1, int y1) {
  var total = 0.0;
  var count = 0;
  for (var y = y0; y < y1; y++) {
    for (var x = x0; x < x1; x++) {
      total += image.getPixel(x, y).luminance;
      count++;
    }
  }
  return total / count;
}

void main() {
  group('rotationCompensationDegrees', () {
    test('back camera in portrait uses the sensor orientation', () {
      expect(
        rotationCompensationDegrees(
          sensorOrientation: 90,
          deviceOrientationDegrees: 0,
          isFrontCamera: false,
        ),
        90,
      );
      expect(
        rotationCompensationDegrees(
          sensorOrientation: 90,
          deviceOrientationDegrees: 90,
          isFrontCamera: false,
        ),
        0,
      );
    });

    test('front camera adds the device orientation', () {
      expect(
        rotationCompensationDegrees(
          sensorOrientation: 270,
          deviceOrientationDegrees: 180,
          isFrontCamera: true,
        ),
        90,
      );
    });
  });

  test('uprightImageSize swaps sides for quarter turns', () {
    expect(uprightImageSize(640, 480, 90), (width: 480, height: 640));
    expect(uprightImageSize(640, 480, 270), (width: 480, height: 640));
    expect(uprightImageSize(640, 480, 180), (width: 640, height: 480));
  });

  test('encodeNv21AsJpeg rotates the image upright', () {
    const width = 32;
    const height = 16;
    final jpeg = encodeNv21AsJpeg(
      _halfWhiteNv21(width, height),
      width: width,
      height: height,
      rotationDegrees: 90,
    );

    final decoded = img.decodeJpg(jpeg)!;
    expect(decoded.width, height);
    expect(decoded.height, width);
    // A clockwise quarter turn moves the white left half to the top.
    expect(_meanLuminance(decoded, 0, 0, height, 12), greaterThan(0.8));
    expect(_meanLuminance(decoded, 0, 20, height, width), lessThan(0.2));
  });

  test('encodeNv21AsJpeg skips the padding at the end of each row', () {
    const width = 32;
    const height = 16;
    const bytesPerRow = 48;
    // Left half white, right half black; the 16 padding bytes of every row
    // are white, so reading them as pixels would shear white into the right.
    final bytes = Uint8List(bytesPerRow * height + bytesPerRow * height ~/ 2)
      ..fillRange(0, bytesPerRow * height, 255)
      ..fillRange(bytesPerRow * height, bytesPerRow * height * 3 ~/ 2, 128);
    for (var y = 0; y < height; y++) {
      bytes.fillRange(y * bytesPerRow + width ~/ 2, y * bytesPerRow + width, 0);
    }

    final decoded = img.decodeJpg(
      encodeNv21AsJpeg(
        bytes,
        width: width,
        height: height,
        bytesPerRow: bytesPerRow,
        rotationDegrees: 0,
      ),
    )!;

    expect(decoded.width, width);
    expect(decoded.height, height);
    expect(_meanLuminance(decoded, 0, 0, 12, height), greaterThan(0.8));
    expect(_meanLuminance(decoded, 20, 0, width, height), lessThan(0.2));
  });

  test('encodeNv21AsJpeg rejects rows shorter than the image', () {
    expect(
      () => encodeNv21AsJpeg(
        _halfWhiteNv21(32, 16),
        width: 32,
        height: 16,
        bytesPerRow: 16,
        rotationDegrees: 0,
      ),
      throwsArgumentError,
    );
  });

  test('encodeNv21AsJpeg rejects a buffer of the wrong size', () {
    expect(
      () => encodeNv21AsJpeg(
        Uint8List(10),
        width: 32,
        height: 16,
        rotationDegrees: 0,
      ),
      throwsArgumentError,
    );
  });
}
