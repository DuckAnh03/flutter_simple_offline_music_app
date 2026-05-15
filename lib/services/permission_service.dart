import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  Future<bool> requestMusicPermission() async {
    if (kIsWeb) return true;

    if (Platform.isIOS || Platform.isMacOS) {
      final status = await Permission.mediaLibrary.request();
      return status.isGranted || status.isLimited;
    }

    if (!Platform.isAndroid) return true;

    await Permission.notification.request();

    final audioStatus = await Permission.audio.request();
    if (audioStatus.isGranted) return true;

    final storageStatus = await Permission.storage.request();
    if (storageStatus.isGranted) return true;

    if (audioStatus.isPermanentlyDenied ||
        storageStatus.isPermanentlyDenied) {
      await openAppSettings();
    }

    return false;
  }

  Future<bool> requestStoragePermission() async {
    final status = await Permission.storage.request();
    if (status.isPermanentlyDenied) await openAppSettings();
    return status.isGranted;
  }

  Future<bool> requestAudioPermission() async {
    final status = await Permission.audio.request();
    if (status.isPermanentlyDenied) await openAppSettings();
    return status.isGranted;
  }

  Future<bool> hasPermissions() async {
    if (kIsWeb) return true;
    if (Platform.isIOS || Platform.isMacOS) {
      final status = await Permission.mediaLibrary.status;
      return status.isGranted || status.isLimited;
    }
    if (!Platform.isAndroid) return true;

    return await Permission.audio.isGranted ||
        await Permission.storage.isGranted;
  }
}
