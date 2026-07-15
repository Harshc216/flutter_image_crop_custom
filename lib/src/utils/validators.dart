import 'dart:ui';

/// Validators and bounding box calculation utilities.
class CropValidators {
  /// Clamps the given [rect] to ensure it lies fully within the [boundary].
  /// Maintains coordinates within logical boundaries to prevent errors during crop.
  static Rect clampCropRect(Rect rect, Rect boundary) {
    double left = rect.left.clamp(boundary.left, boundary.right);
    double top = rect.top.clamp(boundary.top, boundary.bottom);
    double right = rect.right.clamp(boundary.left, boundary.right);
    double bottom = rect.bottom.clamp(boundary.top, boundary.bottom);

    // If coordinates are invalid, force min size
    if (right - left < 1.0) {
      if (right < boundary.right) {
        right = left + 1.0;
      } else {
        left = right - 1.0;
      }
    }

    if (bottom - top < 1.0) {
      if (bottom < boundary.bottom) {
        bottom = top + 1.0;
      } else {
        top = bottom - 1.0;
      }
    }

    return Rect.fromLTRB(left, top, right, bottom);
  }

  /// Verifies if a crop rectangle is valid (has positive width/height, lies within the boundary).
  static bool isValidCrop(Rect rect, Rect boundary) {
    if (rect.width <= 0 || rect.height <= 0) return false;
    
    // Check if within bounds with tiny tolerance
    const eps = 1e-2;
    return rect.left >= boundary.left - eps &&
           rect.top >= boundary.top - eps &&
           rect.right <= boundary.right + eps &&
           rect.bottom <= boundary.bottom + eps;
  }
}
