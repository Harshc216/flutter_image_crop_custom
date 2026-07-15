import 'package:flutter/material.dart';
import '../image_crop_controller.dart';
import '../utils/constants.dart';
import 'crop_button.dart';

/// Toolbar containing crop adjustments and action buttons.
class CropToolbar extends StatelessWidget {
  /// The crop controller driving the state.
  final ImageCropController controller;

  /// Callback when user cancels cropping.
  final VoidCallback onCancel;

  /// Callback when user confirms cropping.
  final VoidCallback onConfirm;

  const CropToolbar({
    super.key,
    required this.controller,
    required this.onCancel,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return Container(
          color: CropConstants.toolbarColor,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: SafeArea(
            top: false,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Cancel
                CropButton(
                  onPressed: onCancel,
                  label: 'Cancel',
                  color: Colors.redAccent,
                ),

                // Core operations
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CropButton(
                      onPressed: controller.rotateClockwise,
                      icon: Icons.rotate_right,
                    ),
                    const SizedBox(width: 8),
                    
                    PopupMenuButton<double?>(
                      icon: const Icon(Icons.aspect_ratio, color: CropConstants.inactiveColor),
                      offset: const Offset(0, -180),
                      color: CropConstants.toolbarColor,
                      tooltip: 'Aspect Ratio',
                      onSelected: controller.setAspectRatio,
                      itemBuilder: (BuildContext context) => <PopupMenuEntry<double?>>[
                        const PopupMenuItem<double?>(
                          value: null,
                          child: Text('Freeform', style: TextStyle(color: Colors.white)),
                        ),
                        const PopupMenuItem<double?>(
                          value: 1.0,
                          child: Text('Square (1:1)', style: TextStyle(color: Colors.white)),
                        ),
                        const PopupMenuItem<double?>(
                          value: 4.0 / 3.0,
                          child: Text('4:3', style: TextStyle(color: Colors.white)),
                        ),
                        const PopupMenuItem<double?>(
                          value: 16.0 / 9.0,
                          child: Text('16:9', style: TextStyle(color: Colors.white)),
                        ),
                      ],
                    ),
                    const SizedBox(width: 8),

                    CropButton(
                      onPressed: controller.resetCropRect,
                      icon: Icons.refresh,
                    ),
                  ],
                ),

                // Confirm Crop
                CropButton(
                  onPressed: onConfirm,
                  label: 'Crop',
                  isPrimary: true,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
