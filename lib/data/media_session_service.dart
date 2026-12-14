import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';

import '../domain/track.dart';
import 'artwork_cache_service.dart';

/// Transport commands coming from the OS media session
/// (notification, lock screen, headset and Bluetooth buttons).
enum MediaSessionCommandType { play, pause, next, previous, seek, stop }

class MediaSessionCommand {
  final MediaSessionCommandType type;
  final Duration? position;

  const MediaSessionCommand(this.type, [this.position]);
}

/// Publishes the app-owned playback state to the OS media session and
/// relays system transport commands back to the app.
///
/// The queue lives in the app (PlayerBloc), so the system controls must be
/// routed to it rather than to the audio engine's internal one-item playlist.
abstract class MediaSessionService {
  Future<void> init();

  Stream<MediaSessionCommand> get commands;

  void update({
    required Track? track,
    required bool playing,
    required bool loading,
    required int positionMs,
    required int durationMs,
    required double speed,
  });
}

class MediaSessionServiceImpl implements MediaSessionService {
  final _commands = StreamController<MediaSessionCommand>.broadcast();
  _ResonanceAudioHandler? _handler;
  Future<void>? _initFuture;

  String? _artTrackId;
  Uri? _artUri;
  bool _dismissed = false;
  int _updateSeq = 0;

  @override
  Stream<MediaSessionCommand> get commands => _commands.stream;

  @override
  Future<void> init() => _initFuture ??= _init();

  Future<void> _init() async {
    try {
      _handler = await AudioService.init<_ResonanceAudioHandler>(
        builder: () => _ResonanceAudioHandler(_onCommand),
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'dev.flutter.simple_audio.playback',
          androidNotificationChannelName: 'Playback',
          androidNotificationOngoing: true,
          androidStopForegroundOnPause: true,
        ),
      );
    } catch (e, st) {
      debugPrint(
        '[MediaSession] init failed, system controls disabled: $e\n$st',
      );
    }
  }

  void _onCommand(MediaSessionCommand command) {
    if (command.type == MediaSessionCommandType.stop) {
      // Notification was dismissed: stay hidden until playback starts again.
      _dismissed = true;
    }
    if (!_commands.isClosed) _commands.add(command);
  }

  @override
  void update({
    required Track? track,
    required bool playing,
    required bool loading,
    required int positionMs,
    required int durationMs,
    required double speed,
  }) {
    final seq = ++_updateSeq;
    unawaited(
      _apply(seq, track, playing, loading, positionMs, durationMs, speed),
    );
  }

  Future<void> _apply(
    int seq,
    Track? track,
    bool playing,
    bool loading,
    int positionMs,
    int durationMs,
    double speed,
  ) async {
    await init();
    final handler = _handler;
    if (handler == null || seq != _updateSeq) return;

    if (track == null) {
      handler.publishIdle();
      return;
    }

    if (playing || loading) _dismissed = false;
    if (_dismissed) return;

    if (_artTrackId != track.id) {
      _artTrackId = track.id;
      _artUri = null;
    }

    handler.publish(
      track: track,
      artUri: _artUri,
      playing: playing,
      loading: loading,
      positionMs: positionMs,
      durationMs: durationMs,
      speed: speed,
    );

    if (_artUri == null) {
      final uriString = await ArtworkCacheService.getArtworkFileUri(
        int.tryParse(track.id) ?? 0,
        albumId: track.albumId,
      );
      if (uriString == null || _artTrackId != track.id) return;
      _artUri = Uri.tryParse(uriString);
      if (_artUri != null && !_dismissed) {
        handler.publishArtwork(track.id, _artUri!);
      }
    }
  }
}

class _ResonanceAudioHandler extends BaseAudioHandler with SeekHandler {
  final void Function(MediaSessionCommand) _emit;

  _ResonanceAudioHandler(this._emit);

  void publish({
    required Track track,
    required Uri? artUri,
    required bool playing,
    required bool loading,
    required int positionMs,
    required int durationMs,
    required double speed,
  }) {
    final effectiveDurationMs = durationMs > 0 ? durationMs : track.durationMs;
    final item = MediaItem(
      id: track.id,
      title: track.title,
      artist: track.artist,
      album: track.album,
      duration: effectiveDurationMs > 0
          ? Duration(milliseconds: effectiveDurationMs)
          : null,
      artUri: artUri,
    );
    if (mediaItem.value != item) mediaItem.add(item);

    playbackState.add(
      PlaybackState(
        controls: [
          MediaControl.skipToPrevious,
          if (playing) MediaControl.pause else MediaControl.play,
          MediaControl.skipToNext,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: loading
            ? AudioProcessingState.loading
            : AudioProcessingState.ready,
        playing: playing,
        updatePosition: Duration(milliseconds: positionMs < 0 ? 0 : positionMs),
        speed: speed,
      ),
    );
  }

  void publishArtwork(String trackId, Uri artUri) {
    final current = mediaItem.value;
    if (current != null && current.id == trackId) {
      mediaItem.add(current.copyWith(artUri: artUri));
    }
  }

  void publishIdle() {
    playbackState.add(
      PlaybackState(processingState: AudioProcessingState.idle, playing: false),
    );
  }

  @override
  Future<void> play() async =>
      _emit(const MediaSessionCommand(MediaSessionCommandType.play));

  @override
  Future<void> pause() async =>
      _emit(const MediaSessionCommand(MediaSessionCommandType.pause));

  @override
  Future<void> skipToNext() async =>
      _emit(const MediaSessionCommand(MediaSessionCommandType.next));

  @override
  Future<void> skipToPrevious() async =>
      _emit(const MediaSessionCommand(MediaSessionCommandType.previous));

  @override
  Future<void> seek(Duration position) async =>
      _emit(MediaSessionCommand(MediaSessionCommandType.seek, position));

  @override
  Future<void> onTaskRemoved() async {
    await stop();
  }

  @override
  Future<void> stop() async {
    _emit(const MediaSessionCommand(MediaSessionCommandType.stop));
    publishIdle();
    await super.stop();
  }
}
