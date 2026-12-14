import 'dart:ui';
import 'package:equatable/equatable.dart';
import 'package:simple_audio_kit/simple_audio_kit.dart';
import '../../domain/track.dart';

abstract class PlayerEvent extends Equatable {
  const PlayerEvent();

  @override
  List<Object?> get props => [];
}

class PlayTrackRequested extends PlayerEvent {
  final Track track;
  final List<Track>? queue;

  /// Exact slot in the queue to play. Needed when the same track appears
  /// more than once, where looking it up by id would be ambiguous.
  final int? queueIndex;

  /// Start position overriding the saved-position heuristic (session restore).
  final int? startPositionMs;

  /// Where a new [queue] came from ("Recently added", an artist, a folder),
  /// shown as "Playing from". Ignored when [queue] is null.
  final String? source;

  const PlayTrackRequested(
    this.track, {
    this.queue,
    this.queueIndex,
    this.startPositionMs,
    this.source,
  });

  @override
  List<Object?> get props => [track, queue, queueIndex, startPositionMs, source];
}

class TogglePlayPauseRequested extends PlayerEvent {
  const TogglePlayPauseRequested();
}

class PauseRequested extends PlayerEvent {
  const PauseRequested();
}

class ResumeRequested extends PlayerEvent {
  const ResumeRequested();
}

class SeekRequested extends PlayerEvent {
  final Duration position;
  const SeekRequested(this.position);

  @override
  List<Object?> get props => [position];
}

class QuickJumpRequested extends PlayerEvent {
  final int seconds;
  const QuickJumpRequested(this.seconds);

  @override
  List<Object?> get props => [seconds];
}

class SkipNextRequested extends PlayerEvent {
  const SkipNextRequested();
}

class SkipPreviousRequested extends PlayerEvent {
  const SkipPreviousRequested();
}

class ToggleShuffleRequested extends PlayerEvent {
  const ToggleShuffleRequested();
}

class ToggleRepeatRequested extends PlayerEvent {
  const ToggleRepeatRequested();
}

class SetLoopPointARequested extends PlayerEvent {
  final int? pointAMs;
  const SetLoopPointARequested(this.pointAMs);

  @override
  List<Object?> get props => [pointAMs];
}

class SetLoopPointBRequested extends PlayerEvent {
  final int? pointBMs;
  const SetLoopPointBRequested(this.pointBMs);

  @override
  List<Object?> get props => [pointBMs];
}

class ClearLoopRequested extends PlayerEvent {
  const ClearLoopRequested();
}

class SetPlaybackSpeedRequested extends PlayerEvent {
  final double speed;
  const SetPlaybackSpeedRequested(this.speed);

  @override
  List<Object?> get props => [speed];
}

class PlayNextRequested extends PlayerEvent {
  final Track track;
  const PlayNextRequested(this.track);

  @override
  List<Object?> get props => [track];
}

class AddToQueueRequested extends PlayerEvent {
  final Track track;
  const AddToQueueRequested(this.track);

  @override
  List<Object?> get props => [track];
}

class ReorderQueueRequested extends PlayerEvent {
  final int oldIndex;
  final int newIndex;
  const ReorderQueueRequested(this.oldIndex, this.newIndex);

  @override
  List<Object?> get props => [oldIndex, newIndex];
}

class RemoveFromQueueRequested extends PlayerEvent {
  final int index;
  const RemoveFromQueueRequested(this.index);

  @override
  List<Object?> get props => [index];
}

class ClearQueueRequested extends PlayerEvent {
  const ClearQueueRequested();
}

class InternalPositionChanged extends PlayerEvent {
  final Duration position;
  const InternalPositionChanged(this.position);

  @override
  List<Object?> get props => [position];
}

class InternalDurationChanged extends PlayerEvent {
  final Duration? duration;
  const InternalDurationChanged(this.duration);

  @override
  List<Object?> get props => [duration];
}

class InternalStateChanged extends PlayerEvent {
  final AudioPlaybackState state;
  const InternalStateChanged(this.state);

  @override
  List<Object?> get props => [state];
}

class InternalTrackCompleted extends PlayerEvent {
  const InternalTrackCompleted();
}

class AppLifecycleStateChanged extends PlayerEvent {
  final AppLifecycleState state;
  const AppLifecycleStateChanged(this.state);

  @override
  List<Object?> get props => [state];
}

class ToggleFavoriteCurrentTrack extends PlayerEvent {
  const ToggleFavoriteCurrentTrack();
}
