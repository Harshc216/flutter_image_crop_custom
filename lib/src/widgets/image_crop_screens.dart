import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../flutter_image_crop_custom.dart';

/// The prepackaged demo application.
class ImageCropDemoApp extends StatelessWidget {
  const ImageCropDemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Custom Image Cropper Demo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light().copyWith(
        scaffoldBackgroundColor: const Color(0xFFF9FAFB),
        primaryColor: const Color(0xFF2563EB),
        colorScheme: const ColorScheme.light(
          primary: Color(0xFF2563EB),
          secondary: Color(0xFF10B981),
          surface: Colors.white,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF1F2937),
          elevation: 0,
        ),
      ),
      home: const ImageCropHomeScreen(),
    );
  }
}

/// The prepackaged testing application.
class ImageCropTestingApp extends StatelessWidget {
  const ImageCropTestingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Custom Image Cropper Testing',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light().copyWith(
        scaffoldBackgroundColor: const Color(0xFFF9FAFB),
        primaryColor: const Color(0xFF2563EB),
        colorScheme: const ColorScheme.light(
          primary: Color(0xFF2563EB),
          secondary: Color(0xFF10B981),
          surface: Colors.white,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF1F2937),
          elevation: 0,
        ),
      ),
      home: const ImageCropTestingPage(),
    );
  }
}

/// The primary home screen of the crop demo app.
class ImageCropHomeScreen extends StatefulWidget {
  const ImageCropHomeScreen({super.key});

  @override
  State<ImageCropHomeScreen> createState() => _ImageCropHomeScreenState();
}

class _ImageCropHomeScreenState extends State<ImageCropHomeScreen> {
  final ImagePicker _picker = ImagePicker();
  Uint8List? _croppedImageBytes;
  CropResult? _cropResult;

  final String _networkImageUrl =
      'https://images.unsplash.com/photo-1579783902614-a3fb3927b6a5?q=80&w=800&auto=format&fit=crop';

  Future<void> _pickDeviceImage(BuildContext context) async {
    try {
      final XFile? file = await _picker.pickImage(source: ImageSource.gallery);
      if (file == null) return;

      if (!context.mounted) return;
      _openCropper(context, sourceType: CropImageSourceType.file, path: file.path);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to pick device image: $e')),
      );
    }
  }

  void _loadNetworkImage(BuildContext context) {
    _openCropper(context, sourceType: CropImageSourceType.network, url: _networkImageUrl);
  }

  void _openCropper(
    BuildContext context, {
    required CropImageSourceType sourceType,
    String? path,
    String? url,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ImageCropperScreen(
          sourceType: sourceType,
          path: path,
          url: url,
          onCropCompleted: (CropResult result) {
            setState(() {
              _cropResult = result;
              _croppedImageBytes = result.croppedBytes;
            });
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Custom Image Cropper',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(color: Colors.grey.withOpacity(0.2), height: 1.0),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Premium Logo / Header Card
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.crop_free_rounded,
                      size: 64,
                      color: Color(0xFF2563EB),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Custom Crop Library',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF1F2937)),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'A custom, high-performance interactive image crop library in pure Dart and Flutter with hardware acceleration.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: Colors.grey[600], height: 1.4),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),

              // Action Buttons
              Column(
                children: [
                  ElevatedButton.icon(
                    onPressed: () => _pickDeviceImage(context),
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Crop Device Image'),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(260, 52),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      elevation: 2,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () => _loadNetworkImage(context),
                    icon: const Icon(Icons.cloud_download),
                    label: const Text('Crop Network Image'),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(260, 52),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF1F2937),
                      side: BorderSide(color: Colors.grey.withOpacity(0.3)),
                      elevation: 0,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 40),

              // Preview Section for the Cropped Result
              if (_croppedImageBytes != null && _cropResult != null) ...[
                const Divider(thickness: 1, height: 1),
                const SizedBox(height: 24),
                const Text(
                  'Cropped Preview',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF10B981)),
                ),
                const SizedBox(height: 8),
                Text(
                  'Original: ${_cropResult!.originalWidth}x${_cropResult!.originalHeight}  |  Cropped: ${_cropResult!.croppedWidth}x${_cropResult!.croppedHeight}',
                  style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
                ),
                const SizedBox(height: 16),
                Container(
                  constraints: const BoxConstraints(maxHeight: 300),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.withOpacity(0.2), width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.memory(
                    _croppedImageBytes!,
                    fit: BoxFit.contain,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The screen wrapping the Interactive Cropper.
class ImageCropperScreen extends StatefulWidget {
  final CropImageSourceType sourceType;
  final String? path;
  final String? url;
  final ValueChanged<CropResult> onCropCompleted;

  const ImageCropperScreen({
    super.key,
    required this.sourceType,
    this.path,
    this.url,
    required this.onCropCompleted,
  });

  @override
  State<ImageCropperScreen> createState() => _ImageCropperScreenState();
}

class _ImageCropperScreenState extends State<ImageCropperScreen> {
  late ImageCropController _controller;
  bool _isCropping = false;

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

  Future<void> _performCrop(BuildContext context) async {
    setState(() {
      _isCropping = true;
    });

    try {
      final CropResult? result = await _controller.crop(
        options: const CropOptions(
          format: ImageFormat.jpg,
          quality: 90,
        ),
      );

      if (result != null) {
        widget.onCropCompleted(result);
        if (context.mounted) {
          Navigator.of(context).pop();
        }
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Cropping failed. Please try again.')),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error during cropping: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isCropping = false;
        });
      }
    }
  }

  Widget _buildCropperView() {
    switch (widget.sourceType) {
      case CropImageSourceType.file:
        return ImageCropView.file(
          widget.path!,
          controller: _controller,
        );
      case CropImageSourceType.network:
        return ImageCropView.network(
          widget.url!,
          controller: _controller,
        );
      case CropImageSourceType.memory:
        return const Center(child: Text('Memory source not configured for this demo.'));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Photo', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1F2937),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(color: Colors.grey.withOpacity(0.2), height: 1.0),
        ),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: _buildCropperView(),
              ),
              Container(
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: Colors.grey.withOpacity(0.2))),
                ),
                child: CropToolbar(
                  controller: _controller,
                  onCancel: () => Navigator.of(context).pop(),
                  onConfirm: () => _performCrop(context),
                ),
              ),
            ],
          ),
          if (_isCropping)
            Container(
              color: Colors.black54,
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: CropConstants.activeColor),
                    SizedBox(height: 16),
                    Text(
                      'Processing image...',
                      style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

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
        title: const Text('Image Crop Testing', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1F2937),
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(color: Colors.grey.withOpacity(0.2), height: 1.0),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ImageCropView.network(
                _testImageUrl,
                controller: _controller,
              ),
            ),
            Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: Colors.grey.withOpacity(0.2))),
              ),
              child: CropToolbar(
                controller: _controller,
                onCancel: () {
                  setState(() {
                    _cropResult = null;
                  });
                  _controller.resetCropRect();
                },
                onConfirm: _onCropConfirmed,
              ),
            ),
            if (_cropResult != null) ...[
              Container(
                color: Colors.white,
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text(
                      'Crop Result Preview',
                      style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 120,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.withOpacity(0.2)),
                        borderRadius: BorderRadius.circular(12),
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
