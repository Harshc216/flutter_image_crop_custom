import 'package:flutter/material.dart';

/// Design system and configuration constants for the image cropping library.
class CropConstants {
  // Colors (Sleek Modern Dark Palette)
  static const Color backgroundColor = Color(0xFF121212);
  static const Color overlayColor = Color(0x99000000); // 60% opacity black
  static const Color cropGridColor = Color(0xCCFFFFFF); // 80% white for grid lines
  static const Color cropGridColorSecondary = Color(0x55FFFFFF); // 33% white for grid
  static const Color handleColor = Color(0xFF3B82F6); // Premium Vibrant Blue
  static const Color activeColor = Color(0xFF3B82F6);
  static const Color inactiveColor = Color(0xFF9CA3AF); // Neutral Grey
  static const Color toolbarColor = Color(0xFF1F2937); // Dark Slate Grey
  static const Color iconButtonColor = Colors.white;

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
