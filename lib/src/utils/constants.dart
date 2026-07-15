import 'package:flutter/material.dart';

/// Design system and configuration constants for the image cropping library.
class CropConstants {
  // Colors (Premium Light Theme Palette)
  static const Color backgroundColor = Color(0xFFE5E7EB); // Soft Grey
  static const Color overlayColor = Color(0x77000000); // Semi-transparent dark mask
  static const Color cropGridColor = Color(0xCCFFFFFF); // White grid lines
  static const Color cropGridColorSecondary = Color(0x55FFFFFF); // Soft white grid lines
  static const Color handleColor = Color(0xFF2563EB); // Premium Vibrant Blue
  static const Color activeColor = Color(0xFF2563EB);
  static const Color inactiveColor = Color(0xFF4B5563); // Charcoal/Grey
  static const Color toolbarColor = Colors.white; // White toolbar
  static const Color iconButtonColor = Color(0xFF374151); // Dark charcoal icons

  // Sizes & Tolerances
  static const double handleSize = 28.0; // Touch target area for handles
  static const double handleThickness = 3.0; // Visible thickness of handles
  static const double borderThickness = 1.5; // Visible crop boundary border
  static const double minCropSize = 50.0; // Minimum size for the crop box

  // Durations
  static const Duration animationDuration = Duration(milliseconds: 200);

  // Layout Paddings
  static const double screenPadding = 16.0;
  static const double toolbarHeight = 64.0;
}
