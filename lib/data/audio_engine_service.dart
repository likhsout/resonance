import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:simple_audio_kit/simple_audio_kit.dart';

import '../core/errors.dart';
import '../domain/track.dart';

abstract class AudioEngineService {
  Future<void> init();
  Future<void> play(Track track, {int initialPositionMs = 0});
  Future<void> pause();
  Future<void> resume();
  Future<void> stop();
  Future<void> seek(Duration duration);
  Future<void> setSpeed(double speed);
  Future<void> setVolume(double volume);

  Stream<Duration> get positionStream;
  Stream<Duration?> get durationStream;
  Stream<AudioPlaybackState> get playbackStateStream;
  void setOnComplete(VoidCallback onComplete);
}

class AudioEngineServiceImpl implements AudioEngineService {
  AudioEngineServiceImpl();

  @override
  Future<void> init() async {
    await Audio.init();
  }

  @override
  Future<void> play(Track track, {int initialPositionMs = 0}) async {
    final rawPath = track.uri;

    final filePath = rawPath.startsWith('file://')
        ? rawPath.replaceFirst('file://', '')
        : rawPath;

    final file = File(filePath);
    if (!file.existsSync()) {
      throw const AudioEngineException('Audio file not found on disk or SD card unmounted');
    }

    final playUrl = rawPath.startsWith('file://') ? rawPath : 'file://$rawPath';

    Object? loadError;
    final errorSub = Audio.errorStream.listen((e) => loadError ??= e);

    try {
      // The engine's play future only completes when playback ends or is
      // paused, unless it was already playing. Waiting on it would block the
      // caller for the whole track, so wait for "loaded and started" instead.
      final wasPlaying = Audio.playbackStateNow == AudioPlaybackState.playing;
      final playFuture = Audio.play(
        playUrl,
        id: track.id,
        title: track.title,
        artist: track.artist,
        album: track.album,
        duration: Duration(milliseconds: track.durationMs),
      );

      var startedPlaying = wasPlaying;
      if (wasPlaying) {
        await playFuture;
      } else {
        final started = Audio.playbackStateStream
            .firstWhere((s) => s == AudioPlaybackState.playing)
            .then<void>((_) => startedPlaying = true, onError: (Object _) {});
        await Future.any<void>([
          playFuture.catchError((Object e) {
            loadError ??= e;
          }),
          started,
        ]);
      }

      // Let a just-reported load error reach the listener.
      await Future<void>.delayed(Duration.zero);
      if (loadError != null) {
        throw AudioEngineException('Could not play this file: $loadError');
      }
      if (!startedPlaying &&
          Audio.playbackStateNow != AudioPlaybackState.playing) {
        throw const AudioEngineException('Playback could not be started');
      }
    } finally {
      await errorSub.cancel();
    }

    if (initialPositionMs > 0) {
      await Audio.seek(Duration(milliseconds: initialPositionMs));
    }
  }

  @override
  Future<void> pause() async {
    await Audio.pause();
  }

  @override
  Future<void> resume() async {
    // Not awaited: the engine's resume future completes only when playback
    // next pauses or ends.
    unawaited(Audio.resume().catchError((Object _) {}));
  }

  @override
  Future<void> stop() async {
    await Audio.stop();
  }

  @override
  Future<void> seek(Duration duration) async {
    await Audio.seek(duration);
  }

  @override
  Future<void> setSpeed(double speed) async {
    await Audio.setSpeed(speed);
  }

  @override
  Future<void> setVolume(double volume) async {
    await Audio.setVolume(volume);
  }

  @override
  Stream<Duration> get positionStream => Audio.positionStream;

  @override
  Stream<Duration?> get durationStream => Audio.durationStream;

  @override
  Stream<AudioPlaybackState> get playbackStateStream => Audio.playbackStateStream;

  @override
  void setOnComplete(VoidCallback onComplete) {
    Audio.onComplete = onComplete;
  }
}
