import 'package:flutter/services.dart';

/// Requests deletion of a local audio file via Android's Scoped Storage
/// `MediaStore.createDeleteRequest` (API 30+), requiring zero write permissions.
abstract final class MediaDeleteService {
  static const MethodChannel _channel = MethodChannel(
    'com.resonance.player.resonance/media_delete',
  );

  /// Returns `true` if the user confirmed deletion in the OS prompt and the
  /// file was removed, or `false` if cancelled or unsupported.
  static Future<bool> deleteTrack(String trackId) async {
    final id = int.tryParse(trackId);
    if (id == null || id <= 0) return false;
    try {
      final deleted = await _channel.invokeMethod<bool>('deleteAudioTrack', {
        'id': id,
      });
      return deleted ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
