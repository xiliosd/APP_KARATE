import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Degrees the sensor image must turn clockwise to look upright, following
/// ML Kit's guidance for Android camera streams.
int rotationCompensationDegrees({
  required int sensorOrientation,
  required int deviceOrientationDegrees,
  required bool isFrontCamera,
}) {
  if (isFrontCamera) {
    return (sensorOrientation + deviceOrientationDegrees) % 360;
  }
  return (sensorOrientation - deviceOrientationDegrees + 360) % 360;
}

/// Size of the image once turned by [rotationDegrees]; ML Kit reports body
/// points in this upright space.
({int width, int height}) uprightImageSize(
  int width,
  int height,
  int rotationDegrees,
) {
  final isQuarterTurn = rotationDegrees % 180 != 0;
  return isQuarterTurn
      ? (width: height, height: width)
      : (width: width, height: height);
}

/// Encodes an NV21 camera image as an upright JPEG.
///
/// NV21 is a full-resolution luminance plane followed by interleaved V/U
/// samples at half resolution, as the Android camera stream delivers it.
Uint8List encodeNv21AsJpeg(
  Uint8List bytes, {
  required int width,
  required int height,
  required int rotationDegrees,
  int quality = 85,
}) {
  final lumaSize = width * height;
  final expectedSize = lumaSize + 2 * ((width + 1) ~/ 2) * ((height + 1) ~/ 2);
  if (bytes.length < expectedSize) {
    throw ArgumentError.value(
      bytes.length,
      'bytes',
      'NV21 buffer for ${width}x$height needs $expectedSize bytes',
    );
  }
  final chromaRowLength = 2 * ((width + 1) ~/ 2);
  final image = img.Image(width: width, height: height);
  for (var y = 0; y < height; y++) {
    final chromaRow = lumaSize + (y ~/ 2) * chromaRowLength;
    for (var x = 0; x < width; x++) {
      final luma = bytes[y * width + x];
      final chromaIndex = chromaRow + (x ~/ 2) * 2;
      final v = bytes[chromaIndex] - 128;
      final u = bytes[chromaIndex + 1] - 128;
      image.setPixelRgb(
        x,
        y,
        (luma + 1.402 * v).round().clamp(0, 255),
        (luma - 0.344136 * u - 0.714136 * v).round().clamp(0, 255),
        (luma + 1.772 * u).round().clamp(0, 255),
      );
    }
  }
  final upright = rotationDegrees % 360 == 0
      ? image
      : img.copyRotate(image, angle: rotationDegrees);
  return img.encodeJpg(upright, quality: quality);
}
