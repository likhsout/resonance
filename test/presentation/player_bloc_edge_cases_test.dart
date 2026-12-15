import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:resonance/data/audio_engine_service.dart';
import 'package:resonance/domain/playback_position_repository.dart';
import 'package:resonance/domain/playback_state.dart';
import 'package:resonance/domain/track.dart';
import 'package:resonance/presentation/blocs/player_bloc.dart';
import 'package:resonance/presentation/blocs/player_event.dart';

class _MockAudioEngine extends Mock implements AudioEngineService {}

class _MockPositionRepo extends Mock implements PlaybackPositionRepository {}

class _FakeTrack extends Fake implements Track {}

void main() {
  late _MockAudioEngine engine;
  late _MockPositionRepo posRepo;

  const t1 = Track(
    id: '1',
    title: 'One',
    artist: 'Artist',
    album: 'Album',
    durationMs: 180000,
    uri: '/storage/1.mp3',
  );
  const t2 = Track(
    id: '2',
    title: 'Two',
    artist: 'Artist',
    album: 'Album',
    durationMs: 180000,
    uri: '/storage/2.mp3',
  );
  const t3 = Track(
    id: '3',
    title: 'Three',
    artist: 'Artist',
    album: 'Album',
    durationMs: 180000,
    uri: '/storage/3.mp3',
  );

  setUpAll(() {
    registerFallbackValue(_FakeTrack());
  });

  setUp(() {
    engine = _MockAudioEngine();
    posRepo = _MockPositionRepo();

    when(() => engine.positionStream).thenAnswer((_) => const Stream.empty());
    when(() => engine.durationStream).thenAnswer((_) => const Stream.empty());
    when(() => engine.playbackStateStream)
        .thenAnswer((_) => const Stream.empty());
    when(() => engine.setOnComplete(any())).thenReturn(null);
    when(
      () => engine.play(
        any(),
        initialPositionMs: any(named: 'initialPositionMs'),
      ),
    ).thenAnswer((_) async {});
    when(() => engine.stop()).thenAnswer((_) async {});
    when(() => posRepo.getPosition(any())).thenAnswer((_) async => null);
    when(() => posRepo.savePosition(any(), any())).thenAnswer((_) async {});
    when(() => posRepo.clearPosition(any())).thenAnswer((_) async {});
  });

  test(
    'removing active track from queue plays replacement without skipping',
    () async {
      final bloc = PlayerBloc(engine, posRepo);
      bloc.add(
        const PlayTrackRequested(t1, queue: [t1, t2, t3], queueIndex: 0),
      );
      await Future<void>.delayed(const Duration(milliseconds: 40));

      expect(bloc.state.currentTrack?.id, '1');

      bloc.add(const RemoveFromQueueRequested(0));
      await Future<void>.delayed(const Duration(milliseconds: 40));

      expect(bloc.state.queue.map((q) => q.track.id).toList(), ['2', '3']);
      expect(bloc.state.currentIndex, 0);
      expect(bloc.state.currentTrack?.id, '2');
      await bloc.close();
    },
  );

  test('shuffle with repeat off stops after all tracks have played once', () async {
    final bloc = PlayerBloc(engine, posRepo);
    bloc.add(const PlayTrackRequested(t1, queue: [t1, t2], queueIndex: 0));
    await Future<void>.delayed(const Duration(milliseconds: 40));

    bloc.add(const ToggleShuffleRequested());
    await Future<void>.delayed(const Duration(milliseconds: 20));

    // Skip to the only remaining unplayed track (t2).
    bloc.add(const SkipNextRequested());
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(bloc.state.currentTrack?.id, '2');

    // All tracks have now played once with repeat off: next skip stops cleanly.
    bloc.add(const SkipNextRequested());
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(bloc.state.status, PlaybackStatus.completed);
    verify(() => engine.stop()).called(1);
    await bloc.close();
  });

  test(
    'PlayNextRequested plays immediately next even when shuffle is enabled',
    () async {
      final bloc = PlayerBloc(engine, posRepo);
      bloc.add(const PlayTrackRequested(t1, queue: [t1, t2], queueIndex: 0));
      await Future<void>.delayed(const Duration(milliseconds: 40));

      bloc.add(const ToggleShuffleRequested());
      bloc.add(const PlayNextRequested(t3));
      await Future<void>.delayed(const Duration(milliseconds: 20));

      bloc.add(const SkipNextRequested());
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(bloc.state.currentTrack?.id, '3');
      await bloc.close();
    },
  );

  test(
    'natural track completion clears position and does not re-save it',
    () async {
      void Function()? onComplete;
      when(() => engine.setOnComplete(any())).thenAnswer((inv) {
        onComplete = inv.positionalArguments.first as void Function();
      });

      final bloc = PlayerBloc(engine, posRepo);
      bloc.add(const PlayTrackRequested(t1, queue: [t1, t2], queueIndex: 0));
      await Future<void>.delayed(const Duration(milliseconds: 40));

      clearInteractions(posRepo);
      onComplete?.call();
      await Future<void>.delayed(const Duration(milliseconds: 50));

      verify(() => posRepo.clearPosition('1')).called(1);
      verifyNever(() => posRepo.savePosition('1', any()));
      expect(bloc.state.currentTrack?.id, '2');
      await bloc.close();
    },
  );
}
