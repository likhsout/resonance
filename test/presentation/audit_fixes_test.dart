import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:resonance/core/theme/app_theme.dart';
import 'package:resonance/data/audio_engine_service.dart';
import 'package:resonance/domain/playback_position_repository.dart';
import 'package:resonance/domain/playback_state.dart';
import 'package:resonance/domain/track.dart';
import 'package:resonance/presentation/blocs/player_bloc.dart';
import 'package:resonance/presentation/blocs/player_event.dart';
import 'package:resonance/presentation/widgets/adaptive_artwork_card.dart';

class _MockAudioEngine extends Mock implements AudioEngineService {}

class _MockPositionRepo extends Mock implements PlaybackPositionRepository {}

class _FakeTrack extends Fake implements Track {}

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeTrack());
  });

  test(
    'PlayerBloc emits error instead of stuck loading on broken last track',
    () async {
      final engine = _MockAudioEngine();
      final posRepo = _MockPositionRepo();

      when(() => engine.positionStream).thenAnswer((_) => const Stream.empty());
      when(() => engine.durationStream).thenAnswer((_) => const Stream.empty());
      when(() => engine.playbackStateStream)
          .thenAnswer((_) => const Stream.empty());
      when(() => engine.setOnComplete(any())).thenReturn(null);
      when(() => posRepo.getPosition(any())).thenAnswer((_) async => null);
      when(() => posRepo.savePosition(any(), any())).thenAnswer((_) async {});
      when(
        () => engine.play(
          any(),
          initialPositionMs: any(named: 'initialPositionMs'),
        ),
      ).thenThrow(Exception('Corrupt audio file'));

      const t1 = Track(
        id: '1',
        title: 'Track 1',
        artist: 'Artist',
        album: 'Album',
        durationMs: 180000,
        uri: '/storage/a.mp3',
      );
      const t2 = Track(
        id: '2',
        title: 'Broken Last Track',
        artist: 'Artist',
        album: 'Album',
        durationMs: 180000,
        uri: '/storage/b.mp3',
      );

      final bloc = PlayerBloc(engine, posRepo);
      bloc.add(const PlayTrackRequested(t2, queue: [t1, t2], queueIndex: 1));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(bloc.state.status, PlaybackStatus.error);
      expect(bloc.state.errorMessage, contains('Corrupt audio file'));
      await bloc.close();
    },
  );

  testWidgets(
    'AdaptiveArtworkCard notifies onArtworkLoaded when promoted to active page',
    (tester) async {
      // Minimal valid 1x1 PNG bytes.
      final pngBytes = Uint8List.fromList(const [
        0x89,
        0x50,
        0x4E,
        0x47,
        0x0D,
        0x0A,
        0x1A,
        0x0A,
        0x00,
        0x00,
        0x00,
        0x0D,
        0x49,
        0x48,
        0x44,
        0x52,
        0x00,
        0x00,
        0x00,
        0x01,
        0x00,
        0x00,
        0x00,
        0x01,
        0x08,
        0x06,
        0x00,
        0x00,
        0x00,
        0x1F,
        0x15,
        0xC4,
        0x89,
        0x00,
        0x00,
        0x00,
        0x0A,
        0x49,
        0x44,
        0x41,
        0x54,
        0x78,
        0x9C,
        0x63,
        0x00,
        0x01,
        0x00,
        0x00,
        0x05,
        0x00,
        0x01,
        0x0D,
        0x0A,
        0x2D,
        0xB4,
        0x00,
        0x00,
        0x00,
        0x00,
        0x49,
        0x45,
        0x4E,
        0x44,
        0xAE,
        0x42,
        0x60,
        0x82,
      ]);

      Uint8List? reported;

      // Mount initially as carousel neighbor (onArtworkLoaded == null).
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme(),
          home: Scaffold(
            body: AdaptiveArtworkCard(
              trackId: 777,
              isPlaying: false,
              glowColor: Colors.blue,
              maxWidth: 200,
              maxHeight: 200,
              initialBytes: pngBytes,
              onArtworkLoaded: null,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(reported, isNull);

      // Promote to active page (onArtworkLoaded becomes non-null).
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme(),
          home: Scaffold(
            body: AdaptiveArtworkCard(
              trackId: 777,
              isPlaying: true,
              glowColor: Colors.blue,
              maxWidth: 200,
              maxHeight: 200,
              initialBytes: pngBytes,
              onArtworkLoaded: (bytes) => reported = bytes,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(reported, isNotNull);
    },
  );
}
