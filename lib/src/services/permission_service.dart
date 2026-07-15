import 'package:permission_handler/permission_handler.dart';

/// Service to handle permissions required for accessing camera and gallery.
class PermissionService {
  /// Request gallery/storage access permissions.
  static Future<bool> requestStoragePermission() async {
    // On Android 13+ (SDK 33+), storage permissions are split into media permissions
    final photosStatus = await Permission.photos.request();
    if (photosStatus.isGranted || photosStatus.isLimited) {
      return true;
    }

    final storageStatus = await Permission.storage.request();
    return storageStatus.isGranted;
  }

  /// Request camera access permission.
  static Future<bool> requestCameraPermission() async {
    final status = await Permission.camera.request();
    return status.isGranted;
  }

  /// Check if gallery/storage permission is granted.
  static Future<bool> checkStoragePermission() async {
    final photosGranted = await Permission.photos.isGranted || await Permission.photos.isLimited;
    if (photosGranted) return true;

    return await Permission.storage.isGranted;
  }

  /// Check if camera permission is granted.
  static Future<bool> checkCameraPermission() async {
    return await Permission.camera.isGranted;
  }

  /// Opens app settings if permissions were denied permanently.
  static Future<bool> openSettings() async {
    return await openAppSettings();
  }
}
