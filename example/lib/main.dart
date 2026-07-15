import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_crop_custom/flutter_image_crop_custom.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Custom Image Cropper Demo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF121212),
        primaryColor: const Color(0xFF3B82F6),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF3B82F6),
          secondary: Color(0xFF10B981),
          surface: Color(0xFF1F2937),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ImagePicker _picker = ImagePicker();
  Uint8List? _croppedImageBytes;
  CropResult? _cropResult;

  // Preset network image url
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
        builder: (context) => CropperScreen(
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
        title: const Text('Custom Image Cropper'),
        elevation: 0,
        backgroundColor: const Color(0xFF1F2937),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Hero logo card
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: const Color(0xFF1F2937),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(76),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.crop_free_rounded,
                      size: 64,
                      color: Color(0xFF3B82F6),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Custom Crop Library',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'A custom, lightweight, interactive image crop library in pure Dart and Flutter.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: Colors.grey[400]),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),

              // Selection buttons
              Column(
                children: [
                  ElevatedButton.icon(
                    onPressed: () => _pickDeviceImage(context),
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Crop Device Image'),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(260, 50),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      backgroundColor: const Color(0xFF3B82F6),
                      foregroundColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () => _loadNetworkImage(context),
                    icon: const Icon(Icons.cloud_download),
                    label: const Text('Crop Network Image'),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(260, 50),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      backgroundColor: const Color(0xFF1F2937),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 40),

              // Preview Section for the Cropped Result
              if (_croppedImageBytes != null && _cropResult != null) ...[
                const Divider(color: Colors.grey, thickness: 0.5),
                const SizedBox(height: 20),
                const Text(
                  'Cropped Preview',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF10B981)),
                ),
                const SizedBox(height: 8),
                Text(
                  'Original: ${_cropResult!.originalWidth}x${_cropResult!.originalHeight}  |  Cropped: ${_cropResult!.croppedWidth}x${_cropResult!.croppedHeight}',
                  style: TextStyle(fontSize: 12, color: Colors.grey[400]),
                ),
                const SizedBox(height: 16),
                Container(
                  constraints: const BoxConstraints(maxHeight: 300),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF1F2937), width: 2),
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

class CropperScreen extends StatefulWidget {
  final CropImageSourceType sourceType;
  final String? path;
  final String? url;
  final ValueChanged<CropResult> onCropCompleted;

  const CropperScreen({
    super.key,
    required this.sourceType,
    this.path,
    this.url,
    required this.onCropCompleted,
  });

  @override
  State<CropperScreen> createState() => _CropperScreenState();
}

class _CropperScreenState extends State<CropperScreen> {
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
        title: const Text('Edit Photo'),
        backgroundColor: const Color(0xFF121212),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: _buildCropperView(),
              ),
              CropToolbar(
                controller: _controller,
                onCancel: () => Navigator.of(context).pop(),
                onConfirm: () => _performCrop(context),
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
