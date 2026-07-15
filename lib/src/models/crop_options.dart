/// Supported image formats for encoding cropped images.
enum ImageFormat {
  jpg,
  png,
  gif,
  bmp,
}

/// Configuration options for the cropping process.
class CropOptions {
  /// Aspect ratio constraint for cropping, e.g. 1.0 (square), 16/9.
  /// If null, the crop window is free-form.
  final double? aspectRatio;

  /// The output image format. Defaults to [ImageFormat.jpg].
  final ImageFormat format;

  /// The compression quality (0-100) for lossy image compression.
  /// Defaults to 90.
  final int quality;

  const CropOptions({
    this.aspectRatio,
    this.format = ImageFormat.jpg,
    this.quality = 90,
  });
}
