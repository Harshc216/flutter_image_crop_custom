import 'dart:io';
import 'dart:math' as math;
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
  double _scale = 1.0;
  Offset _translation = Offset.zero;
  int _activeHandle = -1; // -1 = none, 0 = TL, 1 = TR, 2 = BL, 3 = BR, 4 = center/pan, 5 = zoom/pan image

  Offset _dragStartFocalPoint = Offset.zero;
  Rect _dragStartCropRect = Rect.zero;
  double _dragStartScale = 1.0;
  Offset _dragStartTranslation = Offset.zero;

  Rect? _normalizedViewportCropRect;
  int? _lastRotation;
  double? _lastAspectRatio;
  bool _isUpdatingFromGesture = false;

  @override
  void initState() {
    super.initState();
    _loadImage();
    widget.controller.addListener(_handleControllerUpdate);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleControllerUpdate);
    super.dispose();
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

  void _handleControllerUpdate() {
    if (widget.controller.isLoaded) {
      if (!_isUpdatingFromGesture ||
          _lastRotation != widget.controller.rotation ||
          _lastAspectRatio != widget.controller.aspectRatio) {
        setState(() {
          _scale = 1.0;
          _translation = Offset.zero;
          _lastRotation = widget.controller.rotation;
          _lastAspectRatio = widget.controller.aspectRatio;
          _normalizedViewportCropRect = widget.controller.normalizedCropRect;
        });
      }
    }
  }

  (double, Offset) _clampScaleAndTranslation(
    double newScale,
    Offset newTranslation,
    Rect cropRect,
    Rect displayRect,
  ) {
    double minScale = math.max(
      cropRect.width / displayRect.width,
      cropRect.height / displayRect.height,
    );
    double scale = newScale.clamp(minScale, 8.0);

    double imgW = displayRect.width * scale;
    double imgH = displayRect.height * scale;

    double maxTx = cropRect.left - displayRect.center.dx + imgW / 2;
    double minTx = cropRect.right - displayRect.center.dx - imgW / 2;
    double maxTy = cropRect.top - displayRect.center.dy + imgH / 2;
    double minTy = cropRect.bottom - displayRect.center.dy - imgH / 2;

    double tx = newTranslation.dx.clamp(minTx, maxTx);
    double ty = newTranslation.dy.clamp(minTy, maxTy);

    return (scale, Offset(tx, ty));
  }

  int _getHitHandle(Offset localPosition, Rect cropRect) {
    const double hitLimit = CropConstants.handleSize;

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
    if (cropRect.contains(localPosition)) {
      return 4; // Center
    }

    return -1;
  }

  void _onScaleStart(ScaleStartDetails details, Rect cropRect) {
    _isUpdatingFromGesture = true;
    _dragStartFocalPoint = details.localFocalPoint;
    _dragStartCropRect = cropRect;
    _dragStartScale = _scale;
    _dragStartTranslation = _translation;

    if (details.pointerCount == 1) {
      _activeHandle = _getHitHandle(details.localFocalPoint, cropRect);
      if (_activeHandle == -1) {
        _activeHandle = 5; // Drag outside -> Pan the image
      }
    } else {
      _activeHandle = 5; // Multi-touch -> Zoom/pan image
    }
    setState(() {});
  }

  void _onScaleUpdate(
    ScaleUpdateDetails details,
    Rect displayRect,
    double? aspectRatio,
  ) {
    if (_activeHandle == -1) return;

    final Offset delta = details.localFocalPoint - _dragStartFocalPoint;

    // 1. Image zooming/panning
    if (_activeHandle == 5 || details.pointerCount > 1) {
      double newScale = _dragStartScale * details.scale;
      Offset newTranslation = _dragStartTranslation + delta;

      final (clampedScale, clampedTranslation) = _clampScaleAndTranslation(
        newScale,
        newTranslation,
        _dragStartCropRect,
        displayRect,
      );

      setState(() {
        _scale = clampedScale;
        _translation = clampedTranslation;
      });

      final double imgW = displayRect.width * _scale;
      final double imgH = displayRect.height * _scale;
      final double imgL = displayRect.center.dx + _translation.dx - imgW / 2;
      final double imgT = displayRect.center.dy + _translation.dy - imgH / 2;
      final Rect imageBounds = Rect.fromLTWH(imgL, imgT, imgW, imgH);

      final double cropL_img = (_dragStartCropRect.left - imageBounds.left) / imageBounds.width;
      final double cropT_img = (_dragStartCropRect.top - imageBounds.top) / imageBounds.height;
      final double cropW_img = _dragStartCropRect.width / imageBounds.width;
      final double cropH_img = _dragStartCropRect.height / imageBounds.height;

      widget.controller.updateNormalizedCropRect(
        Rect.fromLTWH(cropL_img, cropT_img, cropW_img, cropH_img),
      );
      return;
    }

    // 2. Crop rectangle resizing/moving
    double left = _dragStartCropRect.left;
    double top = _dragStartCropRect.top;
    double right = _dragStartCropRect.right;
    double bottom = _dragStartCropRect.bottom;

    final double imgW = displayRect.width * _scale;
    final double imgH = displayRect.height * _scale;
    final double imgL = displayRect.center.dx + _translation.dx - imgW / 2;
    final double imgT = displayRect.center.dy + _translation.dy - imgH / 2;
    final Rect imageBounds = Rect.fromLTWH(imgL, imgT, imgW, imgH);

    if (_activeHandle == 4) {
      left += delta.dx;
      right += delta.dx;
      top += delta.dy;
      bottom += delta.dy;

      if (left < imageBounds.left) {
        final double w = right - left;
        left = imageBounds.left;
        right = left + w;
      }
      if (right > imageBounds.right) {
        final double w = right - left;
        right = imageBounds.right;
        left = right - w;
      }
      if (top < imageBounds.top) {
        final double h = bottom - top;
        top = imageBounds.top;
        bottom = top + h;
      }
      if (bottom > imageBounds.bottom) {
        final double h = bottom - top;
        bottom = imageBounds.bottom;
        top = bottom - h;
      }
    } else {
      final double dx = delta.dx;
      final double dy = delta.dy;

      if (aspectRatio != null) {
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

      left = left.clamp(imageBounds.left, imageBounds.right - CropConstants.minCropSize);
      right = right.clamp(left + CropConstants.minCropSize, imageBounds.right);
      top = top.clamp(imageBounds.top, imageBounds.bottom - CropConstants.minCropSize);
      bottom = bottom.clamp(top + CropConstants.minCropSize, imageBounds.bottom);

      if (aspectRatio != null) {
        double w = right - left;
        double h = w / aspectRatio;

        if (top + h <= imageBounds.bottom) {
          bottom = top + h;
        } else {
          h = imageBounds.bottom - top;
          w = h * aspectRatio;
          right = left + w;
        }
      }
    }

    final Rect newCropRect = Rect.fromLTRB(left, top, right, bottom);

    final double normL = (newCropRect.left - displayRect.left) / displayRect.width;
    final double normT = (newCropRect.top - displayRect.top) / displayRect.height;
    final double normW = newCropRect.width / displayRect.width;
    final double normH = newCropRect.height / displayRect.height;

    setState(() {
      _normalizedViewportCropRect = Rect.fromLTWH(normL, normT, normW, normH);
    });

    final double cropL_img = (newCropRect.left - imageBounds.left) / imageBounds.width;
    final double cropT_img = (newCropRect.top - imageBounds.top) / imageBounds.height;
    final double cropW_img = newCropRect.width / imageBounds.width;
    final double cropH_img = newCropRect.height / imageBounds.height;

    widget.controller.updateNormalizedCropRect(
      Rect.fromLTWH(cropL_img, cropT_img, cropW_img, cropH_img),
    );
  }

  void _onScaleEnd(ScaleEndDetails details) {
    _isUpdatingFromGesture = false;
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

              if (_normalizedViewportCropRect == null && widget.controller.isLoaded) {
                _normalizedViewportCropRect = widget.controller.normalizedCropRect;
              }

              // Current viewport crop window coordinates
              final double cropL = displayRect.left + (_normalizedViewportCropRect?.left ?? 0.1) * displayRect.width;
              final double cropT = displayRect.top + (_normalizedViewportCropRect?.top ?? 0.1) * displayRect.height;
              final double cropW = (_normalizedViewportCropRect?.width ?? 0.8) * displayRect.width;
              final double cropH = (_normalizedViewportCropRect?.height ?? 0.8) * displayRect.height;

              final Rect cropRect = Rect.fromLTWH(cropL, cropT, cropW, cropH);

              return GestureDetector(
                onScaleStart: (details) => _onScaleStart(details, cropRect),
                onScaleUpdate: (details) => _onScaleUpdate(details, displayRect, widget.controller.aspectRatio),
                onScaleEnd: _onScaleEnd,
                child: ClipRect(
                  child: Stack(
                    children: [
                      Positioned.fromRect(
                        rect: displayRect,
                        child: Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.identity()
                            ..translate(_translation.dx, _translation.dy)
                            ..scale(_scale),
                          child: RotatedBox(
                            quarterTurns: widget.controller.rotation ~/ 90,
                            child: _buildImageWidget(),
                          ),
                        ),
                      ),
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
