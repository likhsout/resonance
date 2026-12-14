import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:resonance/core/theme/app_theme.dart';
import 'package:resonance/presentation/blocs/player_bloc.dart';
import 'package:resonance/presentation/blocs/player_event.dart';
import 'package:resonance/presentation/blocs/player_state.dart';
import 'package:resonance/presentation/widgets/playback_speed_sheet.dart';

class _MockPlayerBloc extends Mock implements PlayerBloc {}

class _FakePlayerEvent extends Fake implements PlayerEvent {}

void main() {
  late _MockPlayerBloc mockPlayerBloc;

  setUpAll(() {
    registerFallbackValue(_FakePlayerEvent());
  });

  setUp(() {
    mockPlayerBloc = _MockPlayerBloc();
    when(() => mockPlayerBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => mockPlayerBloc.add(any())).thenReturn(null);
  });

  Widget buildSheet({double initialSpeed = 1.0}) {
    when(() => mockPlayerBloc.state)
        .thenReturn(PlayerState(playbackSpeed: initialSpeed));
    return MaterialApp(
      theme: AppTheme.lightTheme(),
      home: Scaffold(
        body: BlocProvider<PlayerBloc>.value(
          value: mockPlayerBloc,
          child: const PlaybackSpeedSheet(),
        ),
      ),
    );
  }

  testWidgets('fine stepper buttons adjust speed by ±0.05x', (tester) async {
    await tester.pumpWidget(buildSheet(initialSpeed: 1.0));

    await tester.tap(find.byTooltip('Faster (+0.05x)'));
    await tester.pump();
    verify(() => mockPlayerBloc.add(const SetPlaybackSpeedRequested(1.05)))
        .called(1);

    await tester.tap(find.byTooltip('Slower (-0.05x)'));
    await tester.pump();
    verify(() => mockPlayerBloc.add(const SetPlaybackSpeedRequested(0.95)))
        .called(1);
  });

  testWidgets('custom editor validates range and applies custom speed', (
    tester,
  ) async {
    await tester.pumpWidget(buildSheet(initialSpeed: 1.0));

    // Open custom input via the Custom chip.
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);

    // Out-of-range low value shows error and does not dispatch.
    await tester.enterText(find.byType(TextField), '0.1');
    await tester.tap(find.text('Apply'));
    await tester.pump();
    expect(find.text('Enter a speed between 0.25x and 4.0x'), findsOneWidget);
    verifyNever(() => mockPlayerBloc.add(any()));

    // Out-of-range high value shows error and does not dispatch.
    await tester.enterText(find.byType(TextField), '5.0');
    await tester.tap(find.text('Apply'));
    await tester.pump();
    expect(find.text('Enter a speed between 0.25x and 4.0x'), findsOneWidget);
    verifyNever(() => mockPlayerBloc.add(any()));

    // Valid custom value (with comma decimal separator) dispatches and closes editor.
    await tester.enterText(find.byType(TextField), '2,75');
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    verify(() => mockPlayerBloc.add(const SetPlaybackSpeedRequested(2.75)))
        .called(1);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('tapping current speed pill toggles custom editor', (
    tester,
  ) async {
    await tester.pumpWidget(buildSheet(initialSpeed: 1.35));

    expect(find.text('Custom (1.35x)'), findsOneWidget);
    await tester.tap(find.text('1.35x'));
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsOneWidget);
  });
}
