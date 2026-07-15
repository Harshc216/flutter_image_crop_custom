import 'dart:typed_data';
import 'dart:ui';

/// Model representing the results of a crop operation.
class CropResult {
  /// The cropped image bytes.
  final Uint8List croppedBytes;

  /// The coordinates used to crop the image, relative to the original dimensions.
  final Rect cropRect;

  /// The width of the original image.
  final int originalWidth;

  /// The height of the original image.
  final int originalHeight;

  /// The width of the cropped image.
  final int croppedWidth;

  /// The height of the cropped image.
  final int croppedHeight;

  const CropResult({
    required this.croppedBytes,
    required this.cropRect,
    required this.originalWidth,
    required this.originalHeight,
    required this.croppedWidth,
    required this.croppedHeight,
  });

  @override
  String toString() {
    return 'CropResult(croppedBytesSize: ${croppedBytes.length}, cropRect: $cropRect, originalSize: ${originalWidth}x$originalHeight, croppedSize: ${croppedWidth}x$croppedHeight)';
  }
}
