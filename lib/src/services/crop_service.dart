import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import '../models/crop_options.dart';

/// Parameters passed to the background cropping isolate.
class _CropParams {
  final Uint8List bytes;
  final int x;
  final int y;
  final int width;
  final int height;
  final int rotation;
  final ImageFormat format;
  final int quality;

  _CropParams({
    required this.bytes,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.rotation,
    required this.format,
    required this.quality,
  });
}

/// Top-level function executed in the background isolate to crop the image.
Uint8List _cropIsolate(_CropParams params) {
  var image = img.decodeImage(params.bytes);
  if (image == null) {
    throw Exception('Failed to decode image.');
  }

  // Rotate image if needed
  if (params.rotation != 0) {
    image = img.copyRotate(image, angle: params.rotation);
  }

  // Use the image library to crop
  final cropped = img.copyCrop(
    image,
    x: params.x,
    y: params.y,
    width: params.width,
    height: params.height,
  );

  // Encode the cropped image to the desired format
  switch (params.format) {
    case ImageFormat.png:
      return Uint8List.fromList(img.encodePng(cropped));
    case ImageFormat.gif:
      return Uint8List.fromList(img.encodeGif(cropped));
    case ImageFormat.bmp:
      return Uint8List.fromList(img.encodeBmp(cropped));
    case ImageFormat.jpg:
      return Uint8List.fromList(img.encodeJpg(cropped, quality: params.quality));
  }
}

/// Service that performs image cropping logic.
class CropService {
  /// Crops the given [imageBytes] according to [cropRect] and [options].
  /// Runs in a background isolate using [compute].
  static Future<Uint8List> crop({
    required Uint8List imageBytes,
    required Rect cropRect,
    required int rotation,
    required CropOptions options,
  }) async {
    // Ensure boundaries are non-negative integers
    final x = cropRect.left.round().clamp(0, double.infinity).toInt();
    final y = cropRect.top.round().clamp(0, double.infinity).toInt();
    final width = cropRect.width.round().clamp(1, double.infinity).toInt();
    final height = cropRect.height.round().clamp(1, double.infinity).toInt();

    final params = _CropParams(
      bytes: imageBytes,
      x: x,
      y: y,
      width: width,
      height: height,
      rotation: rotation,
      format: options.format,
      quality: options.quality,
    );

    return await compute(_cropIsolate, params);
  }
}
