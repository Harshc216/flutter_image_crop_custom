# flutter_image_crop_custom

[![Flutter Version](https://img.shields.io/badge/Flutter-%3E%3D1.17.0-blue.svg)](https://flutter.dev)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](https://opensource.org/licenses/MIT)
[![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS%20%7C%20Web%20%7C%20Desktop-orange.svg)](#)

**flutter_image_crop_custom** is a high-performance, custom image cropping library for Flutter. Engineered with hardware acceleration using Flutter's native canvas painting (`ui.PictureRecorder`), it provides a responsive, fluid interface for cropping, zooming, panning, and rotating images without blocking the main UI thread.

---

## 📷 Preview

<!--
<p align="center">
  <img src="assets/cropper_preview.gif" alt="Image Cropper Preview" width="300"/>
</p>
-->

*A premium, high-performance interactive image cropper featuring precise handle resizing, pinch-to-zoom, built-in ratio selectors, and instant GPU-backed rendering.*

---

## ✨ Features

- **🚀 GPU-Accelerated Cropping**
  - Utilizes Flutter's native `ui.PictureRecorder` and `ui.Canvas` engine for instant crops.
  - Multi-threaded speed: avoids heavy CPU-bound image manipulation on large files.
- **🎨 Interactive Grid & Custom Overlays**
  - Semi-transparent dark mask with a clean white boundary.
  - Standard 3x3 rule-of-thirds grid line guide to help users compose shots.
  - Generous handle touch targets on all 4 corners for precise crop control.
- **📱 Pinch-to-Zoom & Pan Gestures**
  - Natural multi-touch gesture support to move and scale both the image and the crop window.
  - Clamps image translation to prevent users from scrolling outside the image boundary.
- **📐 Predefined Aspect Ratios & Orientation Swapping**
  - Dynamic aspect ratios: Freeform, 1:1, 4:3, 3:4, 16:9, 9:16, 3:2, 2:3, 5:4, 4:5.
  - On-the-fly orientation swap (swaps aspect ratio height & width) and 90° clockwise rotation.
- **🔄 Multi-Source Inputs**
  - Out-of-the-box constructors for local files, network URLs, or raw in-memory bytes.
  - Built-in caching for network resources using a cache manager.
- **🎯 Output Control**
  - Custom format selection (`png`, `jpg`, `gif`, `bmp`).
  - Compression quality adjustments (0-100) for lossy image compression.
- **🛠️ Built-in Permission Service**
  - Simple wrapper API to check and request gallery, storage, and camera permissions natively.

---

## 📦 Installation

To use this library in your Flutter project, add it to your `pubspec.yaml` dependencies:

```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_image_crop_custom:
    path: E:/Flutter_Codes/image_crop_library/flutter_image_crop_custom
```

*Note: Update the relative path where your library is located.*

---

## 🚀 Usage

Import the package in your Dart code:

```dart
import 'package:flutter_image_crop_custom/flutter_image_crop_custom.dart';
```

### 1. Launch the Packaged Cropper Screen

The library comes with a ready-made fullscreen interactive editor (`ImageCropperScreen`).

```dart
Navigator.of(context).push(
  MaterialPageRoute(
    builder: (context) => ImageCropperScreen(
      sourceType: CropImageSourceType.network, // Or file, memory
      url: 'https://images.unsplash.com/photo-1579783902614-a3fb3927b6a5',
      onCropCompleted: (CropResult result) {
        // Access cropped image bytes
        Uint8List croppedBytes = result.croppedBytes;
        print("Cropped: ${result.croppedWidth}x${result.croppedHeight}");
      },
    ),
  ),
);
```

### 2. Embed standard `ImageCropView` inside a Custom Layout

For advanced custom UI styling, you can embed the raw widget directly and bind it to an `ImageCropController`.

```dart
class CustomCropperWidget extends StatefulWidget {
  final String imagePath;
  const CustomCropperWidget({super.key, required this.imagePath});

  @override
  State<CustomCropperWidget> createState() => _CustomCropperWidgetState();
}

class _CustomCropperWidgetState extends State<CustomCropperWidget> {
  late final ImageCropController _controller;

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

  Future<void> _onCropPressed() async {
    final result = await _controller.crop(
      options: const CropOptions(
        format: ImageFormat.jpg,
        quality: 85,
      ),
    );

    if (result != null) {
      // Use the cropped image bytes
      print("Cropped bytes size: ${result.croppedBytes.length}");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Custom Editor'),
        actions: [
          IconButton(
            icon: const Icon(Icons.crop),
            onPressed: _onCropPressed,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ImageCropView.file(
              widget.imagePath,
              controller: _controller,
            ),
          ),
          // Toolbars
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                icon: const Icon(Icons.rotate_right),
                onPressed: () => _controller.rotateClockwise(),
              ),
              IconButton(
                icon: const Icon(Icons.aspect_ratio),
                onPressed: () => _controller.setAspectRatio(1.0), // Square crop
              ),
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () => _controller.resetCropRect(),
              ),
            ],
          )
        ],
      ),
    );
  }
}
```

---

## 🛠️ API Reference

### `ImageCropController`
Manages cropper state (loading status, error messages, rotation angle, aspect ratio, crop rectangles) and coordinates the engine.
- `loadImageFromFile(String path)` / `loadImageFromUrl(String url)` / `loadImageBytes(Uint8List bytes)`
- `setAspectRatio(double? ratio)` - Constrains the crop frame aspect ratio (use `null` for freeform).
- `flipAspectRatio()` - Swaps width and height of the current aspect ratio constraint.
- `rotateClockwise()` - Rotates image by 90 degrees.
- `resetCropRect()` - Resets crop rectangle to a centered default.
- `crop({CropOptions options})` - Asynchronously crop the image using standard canvas instructions and return a `CropResult`.

### `CropOptions`
Configures the output format and encoding properties of the cropped file.
- `aspectRatio`: Constrains crop frame (e.g. 1.0, 16/9).
- `format`: Target output (`ImageFormat.jpg`, `ImageFormat.png`, `ImageFormat.gif`, `ImageFormat.bmp`).
- `quality`: Quality setting (0 to 100) for JPG lossy compression.

### `CropResult`
Data model returned from a successful crop execution.
- `croppedBytes`: The encoded cropped image as a `Uint8List`.
- `cropRect`: The precise `Rect` bounding box coordinates used relative to the original image.
- `originalWidth` / `originalHeight`: Original dimensions.
- `croppedWidth` / `croppedHeight`: Resized cropped dimensions.

---

## 📄 License

```lic
MIT License

Copyright (c) 2026 Excelsior Technologies

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```
