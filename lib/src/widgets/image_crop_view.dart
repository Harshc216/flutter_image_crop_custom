import 'dart:io';
import 'dart:typed_data';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../image_crop_controller.dart';
import '../utils/constants.dart';

/// Supported image sources.
enum CropImageSourceType {
  file,
  network,
  memory,
}

/// The primary widget that displays the image to crop, drawing an interactive crop rectangle.
class ImageCropView extends StatefulWidget {
  /// The crop controller driving the state.
  final ImageCropController controller;

  /// Local path of the image (used when [sourceType] is [CropImageSourceType.file]).
  final String? imagePath;

  /// Network URL of the image (used when [sourceType] is [CropImageSourceType.network]).
  final String? imageUrl;

  /// Raw bytes of the image (used when [sourceType] is [CropImageSourceType.memory]).
  final Uint8List? imageBytes;

  /// The source type for loading the image.
  final CropImageSourceType sourceType;

  const ImageCropView.file(
    String path, {
    super.key,
    required this.controller,
  })  : imagePath = path,
        imageUrl = null,
        imageBytes = null,
        sourceType = CropImageSourceType.file;

  const ImageCropView.network(
    String url, {
    super.key,
    required this.controller,
  })  : imageUrl = url,
        imagePath = null,
        imageBytes = null,
        sourceType = CropImageSourceType.network;

  const ImageCropView.memory(
    Uint8List bytes, {
    super.key,
    required this.controller,
  })  : imageBytes = bytes,
        imagePath = null,
        imageUrl = null,
        sourceType = CropImageSourceType.memory;

  @override
  State<ImageCropView> createState() => _ImageCropViewState();
}

class _ImageCropViewState extends State<ImageCropView> {
  int _activeHandle = -1; // -1 = none, 0 = TL, 1 = TR, 2 = BL, 3 = BR, 4 = center/pan

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  @override
  void didUpdateWidget(covariant ImageCropView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sourceType != widget.sourceType ||
        oldWidget.imagePath != widget.imagePath ||
        oldWidget.imageUrl != widget.imageUrl ||
        oldWidget.imageBytes != widget.imageBytes) {
      _loadImage();
    }
  }

  void _loadImage() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      switch (widget.sourceType) {
        case CropImageSourceType.file:
          widget.controller.loadImageFromFile(widget.imagePath!);
          break;
        case CropImageSourceType.network:
          widget.controller.loadImageFromUrl(widget.imageUrl!);
          break;
        case CropImageSourceType.memory:
          widget.controller.loadImageBytes(widget.imageBytes!);
          break;
      }
    });
  }

  int _getHitHandle(Offset localPosition, Rect cropRect) {
    const double hitLimit = CropConstants.handleSize;

    // Check corner distances
    if ((localPosition - Offset(cropRect.left, cropRect.top)).distance < hitLimit) {
      return 0; // Top-Left
    }
    if ((localPosition - Offset(cropRect.right, cropRect.top)).distance < hitLimit) {
      return 1; // Top-Right
    }
    if ((localPosition - Offset(cropRect.left, cropRect.bottom)).distance < hitLimit) {
      return 2; // Bottom-Left
    }
    if ((localPosition - Offset(cropRect.right, cropRect.bottom)).distance < hitLimit) {
      return 3; // Bottom-Right
    }
    // Check if inside the crop rect for panning
    if (cropRect.contains(localPosition)) {
      return 4; // Center
    }

    return -1;
  }

  void _onDragStart(DragStartDetails details, Rect cropRect) {
    setState(() {
      _activeHandle = _getHitHandle(details.localPosition, cropRect);
    });
  }

  void _onDragUpdate(DragUpdateDetails details, Rect cropRect, Rect displayRect, double? aspectRatio) {
    if (_activeHandle == -1) return;

    double left = cropRect.left;
    double top = cropRect.top;
    double right = cropRect.right;
    double bottom = cropRect.bottom;

    final double dx = details.delta.dx;
    final double dy = details.delta.dy;

    if (_activeHandle == 4) {
      // Panning/Moving the entire crop area
      left += dx;
      right += dx;
      top += dy;
      bottom += dy;

      // Bound boundaries checking
      if (left < displayRect.left) {
        final double width = right - left;
        left = displayRect.left;
        right = left + width;
      }
      if (right > displayRect.right) {
        final double width = right - left;
        right = displayRect.right;
        left = right - width;
      }
      if (top < displayRect.top) {
        final double height = bottom - top;
        top = displayRect.top;
        bottom = top + height;
      }
      if (bottom > displayRect.bottom) {
        final double height = bottom - top;
        bottom = displayRect.bottom;
        top = bottom - height;
      }
    } else {
      // Resize handles
      if (aspectRatio != null) {
        // Locked aspect ratio resizing
        switch (_activeHandle) {
          case 0: // Top-Left
            final double baseDelta = (dx + dy) / 2;
            left += baseDelta;
            top += baseDelta / aspectRatio;
            break;
          case 1: // Top-Right
            final double baseDelta = (dx - dy) / 2;
            right += baseDelta;
            top -= baseDelta / aspectRatio;
            break;
          case 2: // Bottom-Left
            final double baseDelta = (-dx + dy) / 2;
            left -= baseDelta;
            bottom += baseDelta / aspectRatio;
            break;
          case 3: // Bottom-Right
            final double baseDelta = (dx + dy) / 2;
            right += baseDelta;
            bottom += baseDelta / aspectRatio;
            break;
        }
      } else {
        // Freeform resizing
        switch (_activeHandle) {
          case 0: // Top-Left
            left += dx;
            top += dy;
            break;
          case 1: // Top-Right
            right += dx;
            top += dy;
            break;
          case 2: // Bottom-Left
            left += dx;
            bottom += dy;
            break;
          case 3: // Bottom-Right
            right += dx;
            bottom += dy;
            break;
        }
      }

      // Constrain coordinates to image frame with min boundaries
      left = left.clamp(displayRect.left, displayRect.right - CropConstants.minCropSize);
      right = right.clamp(left + CropConstants.minCropSize, displayRect.right);
      top = top.clamp(displayRect.top, displayRect.bottom - CropConstants.minCropSize);
      bottom = bottom.clamp(top + CropConstants.minCropSize, displayRect.bottom);

      // Adjust for aspect ratio limits after clamp
      if (aspectRatio != null) {
        double w = right - left;
        double h = w / aspectRatio;

        if (top + h <= displayRect.bottom) {
          bottom = top + h;
        } else {
          // Fit height and compute matching width
          h = displayRect.bottom - top;
          w = h * aspectRatio;
          right = left + w;
        }
      }
    }

    // Convert back to normalized coordinates
    final double normLeft = (left - displayRect.left) / displayRect.width;
    final double normTop = (top - displayRect.top) / displayRect.height;
    final double normWidth = (right - left) / displayRect.width;
    final double normHeight = (bottom - top) / displayRect.height;

    widget.controller.updateNormalizedCropRect(
      Rect.fromLTWH(normLeft, normTop, normWidth, normHeight),
    );
  }

  void _onDragEnd(DragEndDetails details) {
    setState(() {
      _activeHandle = -1;
    });
  }

  Widget _buildImageWidget() {
    switch (widget.sourceType) {
      case CropImageSourceType.file:
        return Image.file(
          File(widget.imagePath!),
          fit: BoxFit.fill,
        );
      case CropImageSourceType.network:
        return CachedNetworkImage(
          imageUrl: widget.imageUrl!,
          fit: BoxFit.fill,
          placeholder: (context, url) => const Center(
            child: CircularProgressIndicator(color: CropConstants.activeColor),
          ),
          errorWidget: (context, url, error) => Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.broken_image, color: Colors.redAccent, size: 48),
                const SizedBox(height: 8),
                Text('Error loading image', style: TextStyle(color: Colors.grey[400])),
              ],
            ),
          ),
        );
      case CropImageSourceType.memory:
        return Image.memory(
          widget.imageBytes!,
          fit: BoxFit.fill,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: CropConstants.backgroundColor,
      child: AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) {
          if (widget.controller.status == CropImageStatus.loading ||
              widget.controller.status == CropImageStatus.idle) {
            return const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(CropConstants.activeColor),
              ),
            );
          }

          if (widget.controller.status == CropImageStatus.error) {
            return Center(
              child: Text(
                widget.controller.errorMessage ?? 'An error occurred loading image',
                style: const TextStyle(color: Colors.redAccent, fontSize: 16),
              ),
            );
          }

          return LayoutBuilder(
            builder: (context, constraints) {
              final Size rotatedSize = widget.controller.getRotatedImageSize();

              // Calculate how image fits inside container
              final FittedSizes fitted = applyBoxFit(
                BoxFit.contain,
                rotatedSize,
                Size(constraints.maxWidth, constraints.maxHeight),
              );

              final double displayW = fitted.destination.width;
              final double displayH = fitted.destination.height;
              final double displayL = (constraints.maxWidth - displayW) / 2;
              final double displayT = (constraints.maxHeight - displayH) / 2;

              final Rect displayRect = Rect.fromLTWH(displayL, displayT, displayW, displayH);

              // Scale crop rect to match current viewport size
              final double cropL = displayRect.left + widget.controller.normalizedCropRect.left * displayRect.width;
              final double cropT = displayRect.top + widget.controller.normalizedCropRect.top * displayRect.height;
              final double cropW = widget.controller.normalizedCropRect.width * displayRect.width;
              final double cropH = widget.controller.normalizedCropRect.height * displayRect.height;

              final Rect cropRect = Rect.fromLTWH(cropL, cropT, cropW, cropH);

              return GestureDetector(
                onPanStart: (details) => _onDragStart(details, cropRect),
                onPanUpdate: (details) => _onDragUpdate(details, cropRect, displayRect, widget.controller.aspectRatio),
                onPanEnd: _onDragEnd,
                child: Stack(
                  children: [
                    // The Centered Image Container
                    Positioned.fromRect(
                      rect: displayRect,
                      child: RotatedBox(
                        quarterTurns: widget.controller.rotation ~/ 90,
                        child: _buildImageWidget(),
                      ),
                    ),

                    // Painting overlay shadows, grids, and handles
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: CropOverlayPainter(
                            cropRect: cropRect,
                            displayRect: displayRect,
                            aspectRatio: widget.controller.aspectRatio,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// Custom painter that draws the crop margins, lines, grids and corner handles.
class CropOverlayPainter extends CustomPainter {
  final Rect cropRect;
  final Rect displayRect;
  final double? aspectRatio;

  CropOverlayPainter({
    required this.cropRect,
    required this.displayRect,
    this.aspectRatio,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Draw transparent overlay mask outside the crop window
    final Paint maskPaint = Paint()
      ..color = CropConstants.overlayColor
      ..style = PaintingStyle.fill;

    final Path maskPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRect(cropRect);
    maskPath.fillType = PathFillType.evenOdd;
    canvas.drawPath(maskPath, maskPaint);

    // 2. Draw crop boundary borders
    final Paint borderPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = CropConstants.borderThickness
      ..style = PaintingStyle.stroke;
    canvas.drawRect(cropRect, borderPaint);

    // 3. Draw standard 3x3 crop grids
    final Paint gridPaint = Paint()
      ..color = CropConstants.cropGridColorSecondary
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;

    final double stepX = cropRect.width / 3.0;
    final double stepY = cropRect.height / 3.0;

    // Vertical lines
    canvas.drawLine(
      Offset(cropRect.left + stepX, cropRect.top),
      Offset(cropRect.left + stepX, cropRect.bottom),
      gridPaint,
    );
    canvas.drawLine(
      Offset(cropRect.left + 2.0 * stepX, cropRect.top),
      Offset(cropRect.left + 2.0 * stepX, cropRect.bottom),
      gridPaint,
    );

    // Horizontal lines
    canvas.drawLine(
      Offset(cropRect.left, cropRect.top + stepY),
      Offset(cropRect.right, cropRect.top + stepY),
      gridPaint,
    );
    canvas.drawLine(
      Offset(cropRect.left, cropRect.top + 2.0 * stepY),
      Offset(cropRect.right, cropRect.top + 2.0 * stepY),
      gridPaint,
    );

    // 4. Draw corner grab handles
    final Paint handlePaint = Paint()
      ..color = CropConstants.handleColor
      ..strokeWidth = CropConstants.handleThickness
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square;

    const double cornerLen = 18.0;

    // Top-Left corner L shape
    canvas.drawPath(
      Path()
        ..moveTo(cropRect.left, cropRect.top + cornerLen)
        ..lineTo(cropRect.left, cropRect.top)
        ..lineTo(cropRect.left + cornerLen, cropRect.top),
      handlePaint,
    );

    // Top-Right corner L shape
    canvas.drawPath(
      Path()
        ..moveTo(cropRect.right - cornerLen, cropRect.top)
        ..lineTo(cropRect.right, cropRect.top)
        ..lineTo(cropRect.right, cropRect.top + cornerLen),
      handlePaint,
    );

    // Bottom-Left corner L shape
    canvas.drawPath(
      Path()
        ..moveTo(cropRect.left, cropRect.bottom - cornerLen)
        ..lineTo(cropRect.left, cropRect.bottom)
        ..lineTo(cropRect.left + cornerLen, cropRect.bottom),
      handlePaint,
    );

    // Bottom-Right corner L shape
    canvas.drawPath(
      Path()
        ..moveTo(cropRect.right - cornerLen, cropRect.bottom)
        ..lineTo(cropRect.right, cropRect.bottom)
        ..lineTo(cropRect.right, cropRect.bottom - cornerLen),
      handlePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CropOverlayPainter oldDelegate) {
    return oldDelegate.cropRect != cropRect ||
        oldDelegate.displayRect != displayRect ||
        oldDelegate.aspectRatio != aspectRatio;
  }
}
