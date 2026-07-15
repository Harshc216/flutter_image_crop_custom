import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import '../models/crop_options.dart';

/// Service that performs high-performance native image cropping logic.
class CropService {
  /// Decodes raw bytes to a [ui.Image] using the engine's native codecs.
  static Future<ui.Image> _decodeImage(Uint8List bytes) async {
    final ui.Codec codec = await ui.instantiateImageCodec(bytes);
    final ui.FrameInfo frameInfo = await codec.getNextFrame();
    return frameInfo.image;
  }

  /// Crops the given [imageBytes] according to [cropRect] and [options].
  /// Utilizes native [ui.PictureRecorder] and [ui.Canvas] for maximum speed.
  static Future<Uint8List> crop({
    required Uint8List imageBytes,
    required ui.Rect cropRect,
    required int rotation,
    required CropOptions options,
  }) async {
    // 1. Decode image natively using dart:ui
    final ui.Image image = await _decodeImage(imageBytes);

    // 2. Perform cropping and rotation using Canvas/PictureRecorder
    final double rotatedWidth = (rotation == 90 || rotation == 270)
        ? image.height.toDouble()
        : image.width.toDouble();
    final double rotatedHeight = (rotation == 90 || rotation == 270)
        ? image.width.toDouble()
        : image.height.toDouble();

    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final ui.Canvas canvas = ui.Canvas(recorder);

    // Shift coordinates so that crop window aligns with (0,0) on the canvas
    canvas.translate(-cropRect.left, -cropRect.top);

    // Apply rotation in the rotated space
    if (rotation == 90) {
      canvas.translate(rotatedWidth, 0);
      canvas.rotate(90 * math.pi / 180);
    } else if (rotation == 180) {
      canvas.translate(rotatedWidth, rotatedHeight);
      canvas.rotate(180 * math.pi / 180);
    } else if (rotation == 270) {
      canvas.translate(0, rotatedHeight);
      canvas.rotate(270 * math.pi / 180);
    }

    // Draw the image onto the canvas with high filter quality
    final paint = ui.Paint()
      ..isAntiAlias = true
      ..filterQuality = ui.FilterQuality.high;
    canvas.drawImage(image, ui.Offset.zero, paint);

    final ui.Picture picture = recorder.endRecording();
    final int cropWidth = cropRect.width.round().clamp(1, double.infinity).toInt();
    final int cropHeight = cropRect.height.round().clamp(1, double.infinity).toInt();

    final ui.Image croppedUiImage = await picture.toImage(cropWidth, cropHeight);
    final ByteData? byteData = await croppedUiImage.toByteData(format: ui.ImageByteFormat.png);

    if (byteData == null) {
      image.dispose();
      croppedUiImage.dispose();
      throw Exception('Failed to encode cropped image to byte data.');
    }

    final Uint8List pngBytes = byteData.buffer.asUint8List();

    // Dispose native image objects to avoid memory leaks
    image.dispose();
    croppedUiImage.dispose();

    // 3. Keep output format compatibility.
    // If output format is PNG, we can return the native PNG bytes directly.
    if (options.format == ImageFormat.png) {
      return pngBytes;
    }

    // Otherwise, decode the small cropped PNG bytes and encode to target format
    final img.Image? decoded = img.decodePng(pngBytes);
    if (decoded == null) {
      throw Exception('Failed to decode native cropped PNG bytes.');
    }

    switch (options.format) {
      case ImageFormat.jpg:
        return Uint8List.fromList(img.encodeJpg(decoded, quality: options.quality));
      case ImageFormat.gif:
        return Uint8List.fromList(img.encodeGif(decoded));
      case ImageFormat.bmp:
        return Uint8List.fromList(img.encodeBmp(decoded));
      case ImageFormat.png:
        return pngBytes;
    }
  }
}
