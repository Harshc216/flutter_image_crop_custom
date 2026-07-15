import 'package:flutter/material.dart';
import 'package:flutter_image_crop_custom/flutter_image_crop_custom.dart';

/// A simplified test page for verifying the image crop library.
class ImageCropTestingPage extends StatefulWidget {
  const ImageCropTestingPage({super.key});

  @override
  State<ImageCropTestingPage> createState() => _ImageCropTestingPageState();
}

class _ImageCropTestingPageState extends State<ImageCropTestingPage> {
  late ImageCropController _controller;
  bool _isCropping = false;
  CropResult? _cropResult;

  // Stable network image URL for testing
  final String _testImageUrl =
      'https://images.unsplash.com/photo-1579783902614-a3fb3927b6a5?q=80&w=800&auto=format&fit=crop';

  @override
  void initState() {
    super.initState();
    _controller = ImageCropController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onCropConfirmed() async {
    setState(() {
      _isCropping = true;
    });

    try {
      final result = await _controller.crop(
        options: const CropOptions(
          format: ImageFormat.jpg,
          quality: 90,
        ),
      );

      setState(() {
        _cropResult = result;
      });

      if (!mounted) return;

      if (result != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Crop Succeeded! Size: ${result.croppedWidth}x${result.croppedHeight}'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cropping failed!'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      setState(() {
        _isCropping = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Image Crop Testing Page'),
        backgroundColor: const Color(0xFF1F2937),
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // The main interactive crop view
            Expanded(
              child: ImageCropView.network(
                _testImageUrl,
                controller: _controller,
              ),
            ),

            // Toolbar with rotation, aspect ratio selector and reset
            CropToolbar(
              controller: _controller,
              onCancel: () {
                setState(() {
                  _cropResult = null;
                });
                _controller.resetCropRect();
              },
              onConfirm: _onCropConfirmed,
            ),

            // Visual check of the cropped result
            if (_cropResult != null) ...[
              Container(
                color: const Color(0xFF1F2937),
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text(
                      'Crop Result Preview',
                      style: TextStyle(fontWeight: FontWeight.bold, color: Colors.greenAccent),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 120,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.white24),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Image.memory(_cropResult!.croppedBytes, fit: BoxFit.contain),
                    ),
                  ],
                ),
              ),
            ],

            if (_isCropping)
              const LinearProgressIndicator(color: CropConstants.activeColor),
          ],
        ),
      ),
    );
  }
}
