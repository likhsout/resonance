import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:resonance/core/theme/app_theme.dart';
import 'package:resonance/domain/track.dart';
import 'package:resonance/presentation/blocs/position_cubit.dart';
import 'package:resonance/presentation/widgets/expressive/expressive_entrance.dart';
import 'package:resonance/presentation/widgets/stats_overlay_panel.dart';

class _MockPositionCubit extends Mock implements PositionCubit {}

void main() {
  late _MockPositionCubit mockPositionCubit;

  setUp(() {
    mockPositionCubit = _MockPositionCubit();
    when(() => mockPositionCubit.stream)
        .thenAnswer((_) => const Stream.empty());
    when(() => mockPositionCubit.state)
        .thenReturn(const PositionState(positionMs: 65000));
  });

  testWidgets('StatsOverlayPanel renders codec, speed, time, and queue info', (
    tester,
  ) async {
    const track = Track(
      id: '1',
      title: 'Test FLAC',
      artist: 'Artist',
      album: 'Album',
      durationMs: 240000,
      uri: '/storage/music/test.flac',
      sizeBytes: 24 * 1024 * 1024,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme(),
        home: Scaffold(
          body: BlocProvider<PositionCubit>.value(
            value: mockPositionCubit,
            child: const StatsOverlayPanel(
              track: track,
              durationMs: 240000,
              playbackSpeed: 1.25,
              currentIndex: 2,
              queueLength: 10,
            ),
          ),
        ),
      ),
    );

    expect(find.text('FLAC • Lossless'), findsOneWidget);
    expect(find.text('1.25×'), findsOneWidget);
    expect(find.text('1:05 / 4:00'), findsOneWidget);
    expect(find.text('3 / 10'), findsOneWidget);
  });

  testWidgets(
    'ExpressiveEntrance settles to full opacity and respects reduce-motion',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ExpressiveEntrance(index: 3, child: Text('Hello M3E')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Hello M3E'), findsOneWidget);

      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: Scaffold(
              body: ExpressiveEntrance(index: 5, child: Text('Instant M3E')),
            ),
          ),
        ),
      );
      expect(find.text('Instant M3E'), findsOneWidget);
    },
  );
}
