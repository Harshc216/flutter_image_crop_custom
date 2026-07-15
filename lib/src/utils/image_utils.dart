import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Utilities for reading image bytes and retrieving image dimensions.
class CropImageUtils {
  /// Loads raw image bytes from a local file path.
  static Future<Uint8List> loadFromFilePath(String path) async {
    final file = File(path);
    if (!await file.exists()) {
      throw Exception('File does not exist at path: $path');
    }
    return await file.readAsBytes();
  }

  /// Loads image bytes from a network URL.
  /// Uses [DefaultCacheManager] (from cached_network_image/flutter_cache_manager) to cache the resource.
  static Future<Uint8List> loadFromNetworkUrl(String url) async {
    try {
      final file = await DefaultCacheManager().getSingleFile(url);
      return await file.readAsBytes();
    } catch (e) {
      throw Exception('Failed to load image from network: $e');
    }
  }

  /// Resolves image dimensions (width, height) from raw bytes.
  static Future<ui.Size> getImageSize(Uint8List bytes) async {
    final Completer<ui.Size> completer = Completer();
    ui.decodeImageFromList(bytes, (ui.Image img) {
      completer.complete(ui.Size(img.width.toDouble(), img.height.toDouble()));
    });
    return completer.future;
  }
}
