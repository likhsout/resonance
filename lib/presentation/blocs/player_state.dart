import 'package:equatable/equatable.dart';
import '../../domain/playback_state.dart';
import '../../domain/queue_item.dart';
import '../../domain/track.dart';

class PlayerState extends Equatable {
  final PlaybackStatus status;
  final Track? currentTrack;
  final int currentIndex;
  final int positionMs;
  final int durationMs;
  final List<QueueItem> queue;
  final bool isShuffleEnabled;
  final PlaybackRepeatMode repeatMode;
  final int? loopPointAMs;
  final int? loopPointBMs;
  final double playbackSpeed;
  final String? errorMessage;

  /// Where the current queue came from, for "Playing from". Null when
  /// unknown, in which case the player shows the album instead.
  final String? queueSource;

  const PlayerState({
    this.status = PlaybackStatus.idle,
    this.currentTrack,
    this.currentIndex = -1,
    this.positionMs = 0,
    this.durationMs = 0,
    this.queue = const [],
    this.isShuffleEnabled = false,
    this.repeatMode = PlaybackRepeatMode.off,
    this.loopPointAMs,
    this.loopPointBMs,
    this.playbackSpeed = 1.0,
    this.errorMessage,
    this.queueSource,
  });

  List<Track> get trackQueue => queue.map((e) => e.track).toList();

  bool get isPlaying => status == PlaybackStatus.playing;
  bool get isPaused => status == PlaybackStatus.paused;
  bool get isLoading => status == PlaybackStatus.loading;
  bool get hasTrack => currentTrack != null;
  bool get isLoopActive => loopPointAMs != null && loopPointBMs != null;

  double get progressRatio {
    if (durationMs <= 0) return 0.0;
    return (positionMs / durationMs).clamp(0.0, 1.0);
  }

  PlayerState copyWith({
    PlaybackStatus? status,
    Track? currentTrack,
    int? currentIndex,
    int? positionMs,
    int? durationMs,
    List<QueueItem>? queue,
    bool? isShuffleEnabled,
    PlaybackRepeatMode? repeatMode,
    int? loopPointAMs,
    int? loopPointBMs,
    bool clearLoop = false,
    double? playbackSpeed,
    String? errorMessage,
    bool clearError = false,
    String? queueSource,
    bool clearQueueSource = false,
  }) {
    return PlayerState(
      status: status ?? this.status,
      currentTrack: currentTrack ?? this.currentTrack,
      currentIndex: currentIndex ?? this.currentIndex,
      positionMs: positionMs ?? this.positionMs,
      durationMs: durationMs ?? this.durationMs,
      queue: queue ?? this.queue,
      isShuffleEnabled: isShuffleEnabled ?? this.isShuffleEnabled,
      repeatMode: repeatMode ?? this.repeatMode,
      loopPointAMs: clearLoop ? null : (loopPointAMs ?? this.loopPointAMs),
      loopPointBMs: clearLoop ? null : (loopPointBMs ?? this.loopPointBMs),
      playbackSpeed: playbackSpeed ?? this.playbackSpeed,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      queueSource: clearQueueSource
          ? null
          : (queueSource ?? this.queueSource),
    );
  }

  @override
  List<Object?> get props => [
        status,
        currentTrack,
        currentIndex,
        positionMs,
        durationMs,
        queue,
        isShuffleEnabled,
        repeatMode,
        loopPointAMs,
        loopPointBMs,
        playbackSpeed,
        errorMessage,
        queueSource,
      ];
}
