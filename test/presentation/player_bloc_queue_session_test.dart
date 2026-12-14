import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mocktail/mocktail.dart';
import 'package:resonance/data/audio_engine_service.dart';
import 'package:resonance/data/media_session_service.dart';
import 'package:resonance/data/settings_repository_impl.dart';
import 'package:resonance/domain/playback_position_repository.dart';
import 'package:resonance/domain/playback_state.dart';
import 'package:resonance/domain/settings_repository.dart';
import 'package:resonance/domain/track.dart';
import 'package:resonance/presentation/blocs/player_bloc.dart';
import 'package:resonance/presentation/blocs/player_event.dart';
import 'package:simple_audio_kit/simple_audio_kit.dart';

class MockAudioEngineService extends Mock implements AudioEngineService {}

class MockPlaybackPositionRepository extends Mock
    implements PlaybackPositionRepository {}

class MockSettingsRepository extends Mock implements SettingsRepository {}

class MockBox extends Mock implements Box<dynamic> {}

class FakeMediaSession implements MediaSessionService {
  final controller = StreamController<MediaSessionCommand>.broadcast();
  Track? lastTrack;
  bool? lastPlaying;

  @override
  Stream<MediaSessionCommand> get commands => controller.stream;

  @override
  Future<void> init() async {}

  @override
  void update({
    required Track? track,
    required bool playing,
    required bool loading,
    required int positionMs,
    required int durationMs,
    required double speed,
  }) {
    lastTrack = track;
    lastPlaying = playing;
  }
}

Track _track(String id) => Track(
  id: id,
  title: 'Title $id',
  artist: 'Artist',
  album: 'Album',
  durationMs: 200000,
  uri: '/music/$id.mp3',
);

Map<String, dynamic> _trackMap(Track t) => {
  'id': t.id,
  'title': t.title,
  'artist': t.artist,
  'album': t.album,
  'durationMs': t.durationMs,
  'uri': t.uri,
  'albumId': null,
};

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  late MockAudioEngineService engine;
  late MockPlaybackPositionRepository positions;
  late MockSettingsRepository settings;
  late MockBox box;
  late FakeMediaSession session;
  late StreamController<AudioPlaybackState> engineState;

  final a = _track('a');
  final b = _track('b');
  final c = _track('c');

  setUpAll(() {
    registerFallbackValue(_track('fallback'));
    registerFallbackValue(Duration.zero);
  });

  setUp(() {
    engine = MockAudioEngineService();
    positions = MockPlaybackPositionRepository();
    settings = MockSettingsRepository();
    box = MockBox();
    session = FakeMediaSession();
    engineState = StreamController<AudioPlaybackState>.broadcast();

    when(() => engine.positionStream).thenAnswer((_) => const Stream.empty());
    when(() => engine.durationStream).thenAnswer((_) => const Stream.empty());
    when(() => engine.playbackStateStream).thenAnswer((_) => engineState.stream);
    when(() => engine.setOnComplete(any())).thenReturn(null);
    when(
      () => engine.play(any(), initialPositionMs: any(named: 'initialPositionMs')),
    ).thenAnswer((_) async {});
    when(() => engine.pause()).thenAnswer((_) async {});
    when(() => engine.resume()).thenAnswer((_) async {});
    when(() => engine.stop()).thenAnswer((_) async {});
    when(() => engine.seek(any())).thenAnswer((_) async {});

    when(() => positions.getPosition(any())).thenAnswer((_) async => null);
    when(() => positions.savePosition(any(), any())).thenAnswer((_) async {});
    when(() => positions.clearPosition(any())).thenAnswer((_) async {});

    when(() => settings.getKeepPositionEnabled()).thenAnswer((_) async => true);

    when(() => box.get('last_session')).thenReturn(null);
    when(() => box.put(any<dynamic>(), any<dynamic>())).thenAnswer((_) async {});
  });

  tearDown(() => engineState.close());

  PlayerBloc build() =>
      PlayerBloc(engine, positions, null, box, settings, session);

  group('session restore', () {
    setUp(() {
      when(() => box.get('last_session')).thenReturn({
        'queue': [
          {'uid': 'u1', 'track': _trackMap(a)},
          {'uid': 'u2', 'track': _trackMap(b)},
          {'uid': 'u3', 'track': _trackMap(c)},
        ],
        'currentIndex': 1,
        'positionMs': 42000,
        'repeatMode': 0,
        'isShuffleEnabled': false,
        'playbackSpeed': 1.0,
      });
    });

    test('shows the saved track paused, at the saved position', () async {
      final bloc = build();
      expect(bloc.state.currentTrack?.id, 'b');
      expect(bloc.state.currentIndex, 1);
      expect(bloc.state.positionMs, 42000);
      expect(bloc.state.status, PlaybackStatus.paused);
      expect(session.lastTrack?.id, 'b');
      await bloc.close();
    });

    test('play loads the saved track at the saved position', () async {
      final bloc = build();
      bloc.add(const ResumeRequested());
      await _settle();

      verify(() => engine.play(b, initialPositionMs: 42000)).called(1);
      verifyNever(() => engine.resume());
      expect(bloc.state.currentIndex, 1);
      expect(bloc.state.status, PlaybackStatus.playing);
      await bloc.close();
    });

    test('engine reporting "stopped" at startup keeps the restored track', () async {
      final bloc = build();
      engineState.add(AudioPlaybackState.stopped);
      await _settle();
      expect(bloc.state.currentTrack?.id, 'b');
      expect(bloc.state.status, PlaybackStatus.paused);
      await bloc.close();
    });
  });

  group('playing from', () {
    test('a new queue keeps its source while moving through it', () async {
      final bloc = build();
      bloc.add(PlayTrackRequested(a, queue: [a, b, c], source: 'Recently added'));
      await _settle();
      expect(bloc.state.queueSource, 'Recently added');

      bloc.add(const SkipNextRequested());
      await _settle();
      expect(bloc.state.currentTrack?.id, 'b');
      expect(bloc.state.queueSource, 'Recently added');
      await bloc.close();
    });

    test('a new queue without a source clears the old one', () async {
      final bloc = build();
      bloc.add(PlayTrackRequested(a, queue: [a, b], source: 'Liked songs'));
      await _settle();
      bloc.add(PlayTrackRequested(c, queue: [c]));
      await _settle();
      expect(bloc.state.queueSource, isNull);
      await bloc.close();
    });

    test('the source is saved with the session and restored', () async {
      when(() => box.get('last_session')).thenReturn({
        'queue': [
          {'uid': 'u1', 'track': _trackMap(a)},
        ],
        'currentIndex': 0,
        'positionMs': 0,
        'queueSource': 'Mir Afsar Ali',
      });
      final bloc = build();
      expect(bloc.state.queueSource, 'Mir Afsar Ali');

      bloc.add(PlayTrackRequested(b, queue: [b], source: 'Search'));
      await _settle();
      bloc.add(const PauseRequested());
      await _settle();
      final saved = verify(() => box.put('last_session', captureAny<dynamic>()))
          .captured
          .last as Map;
      expect(saved['queueSource'], 'Search');
      await bloc.close();
    });
  });

  group('duplicate tracks in the queue', () {
    test('advancing past the second copy reaches the following track', () async {
      final bloc = build();
      bloc.add(PlayTrackRequested(a, queue: [a, b, a, c]));
      await _settle();
      expect(bloc.state.currentIndex, 0);

      for (final expected in [1, 2, 3]) {
        bloc.add(const SkipNextRequested());
        await _settle();
        expect(bloc.state.currentIndex, expected);
      }
      expect(bloc.state.currentTrack?.id, 'c');
      await bloc.close();
    });

    test('an explicit queue index selects the second copy', () async {
      final bloc = build();
      bloc.add(PlayTrackRequested(a, queue: [a, b, a, c]));
      await _settle();
      bloc.add(PlayTrackRequested(a, queueIndex: 2));
      await _settle();
      expect(bloc.state.currentIndex, 2);
      await bloc.close();
    });
  });

  group('end of queue', () {
    test('play after the queue finished restarts from the first track', () async {
      final bloc = build();
      bloc.add(PlayTrackRequested(a, queue: [a, b]));
      await _settle();
      bloc.add(const InternalTrackCompleted());
      await _settle();
      bloc.add(const InternalTrackCompleted());
      await _settle();
      expect(bloc.state.status, PlaybackStatus.completed);
      verify(() => engine.stop()).called(1);

      // The engine going quiet must not overwrite "completed".
      engineState.add(AudioPlaybackState.stopped);
      await _settle();
      expect(bloc.state.status, PlaybackStatus.completed);

      clearInteractions(engine);
      bloc.add(const TogglePlayPauseRequested());
      await _settle();
      verify(() => engine.play(a, initialPositionMs: 0)).called(1);
      expect(bloc.state.currentIndex, 0);
      expect(bloc.state.status, PlaybackStatus.playing);
      await bloc.close();
    });
  });

  group('remember playback position setting', () {
    test('saved position is used when enabled', () async {
      when(() => positions.getPosition('a')).thenAnswer((_) async => 60000);
      final bloc = build();
      bloc.add(PlayTrackRequested(a, queue: [a]));
      await _settle();
      verify(() => engine.play(a, initialPositionMs: 60000)).called(1);
      await bloc.close();
    });

    test('saved position is ignored when disabled', () async {
      when(() => positions.getPosition('a')).thenAnswer((_) async => 60000);
      when(() => settings.getKeepPositionEnabled()).thenAnswer((_) async => false);
      final bloc = build();
      bloc.add(PlayTrackRequested(a, queue: [a]));
      await _settle();
      verify(() => engine.play(a, initialPositionMs: 0)).called(1);
      await bloc.close();
    });
  });

  group('system media controls', () {
    test('next / previous / pause from the notification drive the queue', () async {
      final bloc = build();
      bloc.add(PlayTrackRequested(a, queue: [a, b, c]));
      await _settle();

      session.controller.add(
        const MediaSessionCommand(MediaSessionCommandType.next),
      );
      await _settle();
      expect(bloc.state.currentTrack?.id, 'b');
      expect(session.lastTrack?.id, 'b');
      expect(session.lastPlaying, isTrue);

      session.controller.add(
        const MediaSessionCommand(MediaSessionCommandType.previous),
      );
      await _settle();
      expect(bloc.state.currentTrack?.id, 'a');

      session.controller.add(
        const MediaSessionCommand(MediaSessionCommandType.pause),
      );
      await _settle();
      verify(() => engine.pause()).called(1);
      expect(session.lastPlaying, isFalse);
      await bloc.close();
    });
  });

  group('theme mode persistence', () {
    test('"system" survives a save / load round trip', () async {
      final store = <dynamic, dynamic>{};
      final settingsBox = MockBox();
      when(() => settingsBox.put(any<dynamic>(), any<dynamic>())).thenAnswer((i) async {
        store[i.positionalArguments[0]] = i.positionalArguments[1];
      });
      when(
        () => settingsBox.get(any<dynamic>(), defaultValue: any<dynamic>(named: 'defaultValue')),
      ).thenAnswer(
        (i) => store[i.positionalArguments[0]] ?? i.namedArguments[#defaultValue],
      );

      final repo = SettingsRepositoryImpl(settingsBox);
      expect(await repo.getThemeMode(), DomainThemeMode.dark);
      await repo.saveThemeMode(DomainThemeMode.system);
      expect(await repo.getThemeMode(), DomainThemeMode.system);
    });
  });
}
