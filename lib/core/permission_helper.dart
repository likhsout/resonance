import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:permission_handler/permission_handler.dart';

/// Helper to handle offline audio read permissions safely across Android & iOS.
///
/// Adheres strictly to Directive #5:
/// - Android 13+ (API 33+): Request and verify READ_MEDIA_AUDIO via [Permission.audio]
/// - Android <= 32: Request and verify READ_EXTERNAL_STORAGE via [Permission.storage]
class PermissionHelper {
  const PermissionHelper._();

  static int? _androidSdkInt;

  /// Retrieves Android SDK level asynchronously via [OnAudioQuery.queryDeviceInfo].
  static Future<int> getAndroidSdkInt() async {
    if (_androidSdkInt != null) return _androidSdkInt!;
    if (!Platform.isAndroid) return 0;

    try {
      final info = await OnAudioQuery().queryDeviceInfo();
      if (info.version > 0) {
        _androidSdkInt = info.version;
        return _androidSdkInt!;
      }
    } catch (e) {
      debugPrint('[PermissionHelper] queryDeviceInfo error: $e');
    }

    // Fallback: Check Platform.operatingSystemVersion if available
    final apiMatch = RegExp(r'API\s+(\d+)')
        .firstMatch(Platform.operatingSystemVersion);
    if (apiMatch != null) {
      _androidSdkInt = int.tryParse(apiMatch.group(1) ?? '');
    }

    _androidSdkInt ??= 33; // Safe modern default
    return _androidSdkInt!;
  }

  /// Synchronous fallback getter for tests or when cached
  static int get androidSdkInt => _androidSdkInt ?? 33;

  @visibleForTesting
  static void setMockAndroidSdkInt(int? sdk) {
    _androidSdkInt = sdk;
  }

  /// Checks if audio permission has already been granted.
  /// Dual-check: If EITHER audio permission (API 33+) or storage permission (API <= 32)
  /// is granted, returns true immediately.
  static Future<bool> hasAudioPermission() async {
    if (Platform.isAndroid) {
      // If either audio or storage is granted, the app has read access
      final audioGranted = await Permission.audio.isGranted;
      if (audioGranted) return true;
      final storageGranted = await Permission.storage.isGranted;
      if (storageGranted) return true;

      // In case neither is already granted, verify based on SDK version
      final sdk = await getAndroidSdkInt();
      if (sdk >= 33) {
        return Permission.audio.isGranted;
      } else {
        return Permission.storage.isGranted;
      }
    } else if (Platform.isIOS) {
      return Permission.mediaLibrary.isGranted;
    }
    return true;
  }

  static bool _notificationPermissionAsked = false;

  /// Asks once per app run for permission to show the playback notification
  /// (Android 13+). Without it the lock-screen and notification controls stay
  /// hidden. Call when playback starts, so the request has clear context.
  static Future<void> ensureNotificationPermission() async {
    if (_notificationPermissionAsked || !Platform.isAndroid) return;
    _notificationPermissionAsked = true;
    try {
      final sdk = await getAndroidSdkInt();
      if (sdk < 33) return;
      final status = await Permission.notification.status;
      if (status.isDenied) {
        await Permission.notification.request();
      }
    } catch (e) {
      debugPrint('[PermissionHelper] notification permission error: $e');
    }
  }

  /// Requests storage/media audio permission according to platform and API level.
  ///
  /// MUST only be invoked from user interactions (e.g. tapping "Grant Access"),
  /// never from automated widget builds or initState.
  static Future<bool> requestAudioPermission() async {
    if (Platform.isAndroid) {
      final sdk = await getAndroidSdkInt();
      if (sdk >= 33) {
        // Android 13+ (API 33+): Exclusively READ_MEDIA_AUDIO
        final status = await Permission.audio.status;
        if (status.isGranted) return true;
        final result = await Permission.audio.request();
        if (result.isGranted) return true;
        if (result.isPermanentlyDenied) {
          await openAppSettings();
          return false;
        }

        // Fallback for custom ROMs/OEMs where storage might be required
        if (await Permission.storage.isGranted) return true;
        return false;
      } else {
        // Android <= 32: Exclusively READ_EXTERNAL_STORAGE
        final status = await Permission.storage.status;
        if (status.isGranted) return true;
        final result = await Permission.storage.request();
        if (result.isPermanentlyDenied) {
          await openAppSettings();
          return false;
        }
        return result.isGranted;
      }
    } else if (Platform.isIOS) {
      final status = await Permission.mediaLibrary.status;
      if (status.isGranted) return true;
      final result = await Permission.mediaLibrary.request();
      if (result.isPermanentlyDenied) {
        await openAppSettings();
        return false;
      }
      return result.isGranted;
    }
    return true;
  }
}
