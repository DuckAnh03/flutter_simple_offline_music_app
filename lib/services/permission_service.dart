import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  /// Kiểm tra phiên bản Android để dùng đúng permission
  Future<bool> _isAndroid13OrAbove() async {
    if (!Platform.isAndroid) return false;
    // Android 13 = API 33
    // DeviceInfoPlugin cũng được, nhưng dùng cách đơn giản hơn:
    try {
      final status = await Permission.audio.status;
      // Nếu permission.audio tồn tại (không phải restricted) → Android 13+
      return status != PermissionStatus.restricted;
    } catch (_) {
      return false;
    }
  }

  /// Request đúng permission tùy theo phiên bản Android
  Future<bool> requestMusicPermission() async {
    if (Platform.isIOS) {
      // iOS dùng mediaLibrary
      var status = await Permission.mediaLibrary.status;
      if (status.isGranted) return true;
      status = await Permission.mediaLibrary.request();
      return status.isGranted;
    }

    // Android 13+ dùng READ_MEDIA_AUDIO
    if (await _isAndroid13OrAbove()) {
      return await requestAudioPermission();
    }

    // Android < 13 dùng READ_EXTERNAL_STORAGE
    return await requestStoragePermission();
  }

  // Request storage permission (Android < 13)
  Future<bool> requestStoragePermission() async {
    var status = await Permission.storage.status;

    if (status.isGranted) return true;

    if (status.isDenied) {
      status = await Permission.storage.request();
      return status.isGranted;
    }

    if (status.isPermanentlyDenied) {
      await openAppSettings();
      return false;
    }

    return false;
  }

  // Request audio permission (Android 13+)
  Future<bool> requestAudioPermission() async {
    var status = await Permission.audio.status;

    if (status.isGranted) return true;

    if (status.isDenied) {
      status = await Permission.audio.request();
      return status.isGranted;
    }

    if (status.isPermanentlyDenied) {
      await openAppSettings();
      return false;
    }

    return status.isGranted;
  }

  // Check if any music permission is granted
  Future<bool> hasPermissions() async {
    if (Platform.isIOS) {
      return await Permission.mediaLibrary.isGranted;
    }

    // Kiểm tra cả hai, một trong hai granted là đủ
    final audio = await Permission.audio.isGranted;
    final storage = await Permission.storage.isGranted;
    return audio || storage;
  }
}
