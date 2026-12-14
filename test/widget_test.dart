import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resonance/presentation/widgets/expressive_play_pause_button.dart';
import 'package:resonance/presentation/widgets/fluid_seek_bar.dart';
import 'package:resonance/presentation/widgets/vinyl_turntable_widget.dart';

void main() {
  group('Expressive Widgets Tests', () {
    testWidgets('FluidSeekBar shows times and seeks where it is tapped',
        (WidgetTester tester) async {
      Duration? soughtDuration;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 320,
                child: FluidSeekBar(
                  positionMs: 65000,
                  durationMs: 180000,
                  isPlaying: false,
                  onSeek: (dur) => soughtDuration = dur,
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('1:05'), findsOneWidget);
      expect(find.text('3:00'), findsOneWidget);

      // Tap three quarters of the way along the track.
      final bar = find.byType(FluidSeekBar);
      final rect = tester.getRect(bar);
      await tester.tapAt(Offset(rect.left + rect.width * 0.75, rect.top + 22));
      await tester.pumpAndSettle();

      expect(soughtDuration, isNotNull);
      expect(soughtDuration!.inMilliseconds, closeTo(135000, 2000));
    });

    testWidgets('FluidSeekBar handle glides between position updates',
        (WidgetTester tester) async {
      Widget bar(int pos) => MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 300,
                child: FluidSeekBar(
                  positionMs: pos,
                  durationMs: 100000,
                  isPlaying: true,
                  onSeek: (_) {},
                ),
              ),
            ),
          );

      await tester.pumpWidget(bar(10000));
      // While playing the bar keeps repainting on its own (no new position
      // reports): it must not throw or need a rebuild to move.
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpWidget(bar(11000));
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.takeException(), isNull);
    });

    testWidgets('ExpressivePlayPauseButton responds to tap callback',
        (WidgetTester tester) async {
      bool tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: ExpressivePlayPauseButton(
                isPlaying: false,
                onTap: () {
                  tapped = true;
                },
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byType(ExpressivePlayPauseButton));
      await tester.pumpAndSettle();

      expect(tapped, isTrue);
    });

    testWidgets('VinylTurntableWidget triggers onTogglePlayPause on tap',
        (WidgetTester tester) async {
      bool playPauseToggled = false;
      bool favoriteTriggered = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: VinylTurntableWidget(
                trackId: 1,
                isPlaying: false,
                size: 200,
                onTogglePlayPause: () {
                  playPauseToggled = true;
                },
                onSkipNext: () {},
                onSkipPrevious: () {},
                onOpenQueue: () {},
                onDoubleTapFavorite: () {
                  favoriteTriggered = true;
                },
              ),
            ),
          ),
        ),
      );

      expect(find.byType(VinylTurntableWidget), findsOneWidget);

      await tester.tap(find.byType(VinylTurntableWidget));
      await tester.pump(const Duration(milliseconds: 350));
      expect(playPauseToggled, isTrue);

      // Trigger double tap
      await tester.tap(find.byType(VinylTurntableWidget));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.byType(VinylTurntableWidget));
      await tester.pump(const Duration(milliseconds: 700));
      expect(favoriteTriggered, isTrue);
    });
  });
}
