import 'package:flutter/material.dart';
import '../utils/constants.dart';

/// A custom, highly reusable button widget styled according to design guidelines.
class CropButton extends StatelessWidget {
  /// Callback executed when the button is pressed.
  final VoidCallback onPressed;

  /// Optional icon to display.
  final IconData? icon;

  /// Optional text label to display.
  final String? label;

  /// Custom color override for the button.
  final Color? color;

  /// Whether this is a primary action button (e.g. Confirm vs Cancel).
  final bool isPrimary;

  const CropButton({
    super.key,
    required this.onPressed,
    this.icon,
    this.label,
    this.color,
    this.isPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    final themeColor = color ?? (isPrimary ? CropConstants.activeColor : CropConstants.inactiveColor);

    if (label == null && icon != null) {
      return IconButton(
        icon: Icon(icon, color: themeColor),
        onPressed: onPressed,
        splashRadius: 24,
      );
    }

    if (icon == null && label != null) {
      return TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: themeColor,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: Text(
          label!,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isPrimary ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      );
    }

    return TextButton.icon(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: themeColor,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      icon: Icon(icon, size: 18, color: themeColor),
      label: Text(
        label!,
        style: TextStyle(
          fontSize: 14,
          fontWeight: isPrimary ? FontWeight.bold : FontWeight.w600,
        ),
      ),
    );
  }
}
