import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'models/crop_options.dart';
import 'models/crop_result.dart';
import 'services/crop_service.dart';
import 'utils/image_utils.dart';

/// Loading status of the cropper image.
enum CropImageStatus {
  idle,
  loading,
  loaded,
  error,
}

/// Controller that coordinates state and logic for the image crop library.
class ImageCropController extends ChangeNotifier {
  Uint8List? _imageBytes;
  CropImageStatus _status = CropImageStatus.idle;
  String? _errorMessage;
  Size? _originalImageSize;

  // Visual/Logic states
  int _rotation = 0; // 0, 90, 180, 270 degrees
  double? _aspectRatio; // Aspect ratio constraint
  Rect _normalizedCropRect = const Rect.fromLTWH(0.1, 0.1, 0.8, 0.8); // 0.0 to 1.0

  // Getters
  Uint8List? get imageBytes => _imageBytes;
  CropImageStatus get status => _status;
  String? get errorMessage => _errorMessage;
  Size? get originalImageSize => _originalImageSize;
  int get rotation => _rotation;
  double? get aspectRatio => _aspectRatio;
  Rect get normalizedCropRect => _normalizedCropRect;

  /// Whether the image is currently loaded.
  bool get isLoaded => _status == CropImageStatus.loaded && _imageBytes != null;

  /// Initializes the controller with raw image bytes.
  Future<void> loadImageBytes(Uint8List bytes) async {
    _status = CropImageStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      _imageBytes = bytes;
      _originalImageSize = await CropImageUtils.getImageSize(bytes);
      _status = CropImageStatus.loaded;
      _rotation = 0;
      resetCropRect();
    } catch (e) {
      _status = CropImageStatus.error;
      _errorMessage = 'Failed to load image: $e';
    }
    notifyListeners();
  }

  /// Initializes the controller from a device file path.
  Future<void> loadImageFromFile(String path) async {
    _status = CropImageStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final bytes = await CropImageUtils.loadFromFilePath(path);
      await loadImageBytes(bytes);
    } catch (e) {
      _status = CropImageStatus.error;
      _errorMessage = 'Failed to load local file: $e';
      notifyListeners();
    }
  }

  /// Initializes the controller from a network URL.
  Future<void> loadImageFromUrl(String url) async {
    _status = CropImageStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final bytes = await CropImageUtils.loadFromNetworkUrl(url);
      await loadImageBytes(bytes);
    } catch (e) {
      _status = CropImageStatus.error;
      _errorMessage = 'Failed to load network image: $e';
      notifyListeners();
    }
  }

  /// Set a new crop aspect ratio constraint.
  void setAspectRatio(double? ratio) {
    _aspectRatio = ratio;
    resetCropRect();
    notifyListeners();
  }

  /// Swaps the current aspect ratio (e.g. from landscape 16:9 to portrait 9:16).
  void flipAspectRatio() {
    if (!isLoaded || _aspectRatio == null || _aspectRatio == 1.0) return;
    _aspectRatio = 1.0 / _aspectRatio!;
    resetCropRect();
    notifyListeners();
  }

  /// Rotates the image visually by 90 degrees clockwise.
  void rotateClockwise() {
    if (!isLoaded) return;
    _rotation = (_rotation + 90) % 360;
    resetCropRect();
    notifyListeners();
  }

  /// Resets the crop rectangle to the default centered state matching the current aspect ratio.
  void resetCropRect() {
    if (!isLoaded) return;

    final Size currentSize = getRotatedImageSize();
    final double imgRatio = currentSize.width / currentSize.height;

    double targetRatio = _aspectRatio ?? imgRatio;

    double w = 0.8;
    double h = 0.8;

    // Adjust dimensions based on ratios
    if (targetRatio > imgRatio) {
      // Crop area is wider than image
      w = 0.9;
      h = w / targetRatio * imgRatio;
    } else {
      // Crop area is taller than image
      h = 0.9;
      w = h * targetRatio / imgRatio;
    }

    // Centered crop rect
    final double x = (1.0 - w) / 2;
    final double y = (1.0 - h) / 2;

    _normalizedCropRect = Rect.fromLTWH(x, y, w, h);
  }

  /// Updates the crop rectangle with a new normalized rectangle.
  void updateNormalizedCropRect(Rect newRect) {
    // Keep it clamped between 0.0 and 1.0
    double left = newRect.left.clamp(0.0, 1.0);
    double top = newRect.top.clamp(0.0, 1.0);
    double right = newRect.right.clamp(0.0, 1.0);
    double bottom = newRect.bottom.clamp(0.0, 1.0);

    // Enforce minimum width/height fraction
    const double minFraction = 0.05;
    if (right - left < minFraction) {
      if (right < 1.0) {
        right = left + minFraction;
      } else {
        left = right - minFraction;
      }
    }
    if (bottom - top < minFraction) {
      if (bottom < 1.0) {
        bottom = top + minFraction;
      } else {
        top = bottom - minFraction;
      }
    }

    _normalizedCropRect = Rect.fromLTRB(left, top, right, bottom);
    notifyListeners();
  }

  /// Retrieves the size of the image, taking visual rotation into account.
  Size getRotatedImageSize() {
    if (_originalImageSize == null) return Size.zero;
    if (_rotation == 90 || _rotation == 270) {
      return Size(_originalImageSize!.height, _originalImageSize!.width);
    }
    return _originalImageSize!;
  }

  /// Triggers the background image crop and returns a [CropResult].
  Future<CropResult?> crop({CropOptions options = const CropOptions()}) async {
    if (!isLoaded || _imageBytes == null || _originalImageSize == null) return null;

    final Size rotatedSize = getRotatedImageSize();

    // Map normalized crop coordinates to pixel coordinates on the rotated image
    final double leftPixel = _normalizedCropRect.left * rotatedSize.width;
    final double topPixel = _normalizedCropRect.top * rotatedSize.height;
    final double widthPixel = _normalizedCropRect.width * rotatedSize.width;
    final double heightPixel = _normalizedCropRect.height * rotatedSize.height;

    final Rect pixelCropRect = Rect.fromLTWH(leftPixel, topPixel, widthPixel, heightPixel);

    try {
      // Request background crop service to perform rotation and cropping
      final Uint8List croppedBytes = await CropService.crop(
        imageBytes: _imageBytes!,
        cropRect: pixelCropRect,
        rotation: _rotation,
        options: CropOptions(
          aspectRatio: _aspectRatio,
          format: options.format,
          quality: options.quality,
        ),
      );

      final int croppedWidth = widthPixel.round();
      final int croppedHeight = heightPixel.round();

      return CropResult(
        croppedBytes: croppedBytes,
        cropRect: pixelCropRect,
        originalWidth: _originalImageSize!.width.toInt(),
        originalHeight: _originalImageSize!.height.toInt(),
        croppedWidth: croppedWidth,
        croppedHeight: croppedHeight,
      );
    } catch (e) {
      debugPrint('Error cropping image: $e');
      return null;
    }
  }
}
