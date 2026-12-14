import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:resonance/core/sleep_timer_service.dart';
import 'package:resonance/core/theme/app_theme.dart';
import 'package:resonance/presentation/blocs/player_bloc.dart';
import 'package:resonance/presentation/blocs/player_event.dart';
import 'package:resonance/presentation/blocs/player_state.dart';
import 'package:resonance/presentation/widgets/sleep_timer_sheet.dart';

class _MockPlayerBloc extends Mock implements PlayerBloc {}

class _FakePlayerEvent extends Fake implements PlayerEvent {}

void main() {
  late _MockPlayerBloc mockPlayerBloc;

  setUpAll(() {
    registerFallbackValue(_FakePlayerEvent());
  });

  setUp(() {
    SleepTimerService.instance.cancel();
    mockPlayerBloc = _MockPlayerBloc();
    when(() => mockPlayerBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => mockPlayerBloc.state).thenReturn(const PlayerState());
    when(() => mockPlayerBloc.add(any())).thenReturn(null);
  });

  tearDown(() {
    SleepTimerService.instance.cancel();
  });

  Widget buildSheet() {
    return MaterialApp(
      theme: AppTheme.lightTheme(),
      home: Scaffold(
        body: BlocProvider<PlayerBloc>.value(
          value: mockPlayerBloc,
          child: const SleepTimerSheet(),
        ),
      ),
    );
  }

  testWidgets(
    'custom editor validates range, supports ±5 steppers, and starts timer',
    (tester) async {
      await tester.pumpWidget(buildSheet());

      await tester.tap(find.text('Custom'));
      await tester.pumpAndSettle();

      // Default custom duration is 20 min; +5 -> 25 min, -5 -> 20 min.
      expect(find.text('20 min'), findsOneWidget);
      await tester.ensureVisible(find.byTooltip('5 minutes more'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('5 minutes more'));
      await tester.pumpAndSettle();
      expect(find.text('25 min'), findsOneWidget);

      await tester.tap(find.byTooltip('5 minutes less'));
      await tester.pumpAndSettle();
      expect(find.text('20 min'), findsOneWidget);

      // Reject 0 and 300.
      final field = find.byKey(const ValueKey('sleep_custom_minutes'));
      await tester.ensureVisible(field);
      await tester.pumpAndSettle();
      await tester.enterText(field, '0');
      await tester.tap(find.text('Start'));
      await tester.pump();
      expect(find.text('Enter 1–240 minutes'), findsOneWidget);
      expect(SleepTimerService.instance.isActive, isFalse);

      await tester.enterText(field, '300');
      await tester.tap(find.text('Start'));
      await tester.pump();
      expect(find.text('Enter 1–240 minutes'), findsOneWidget);
      expect(SleepTimerService.instance.isActive, isFalse);

      // Valid 85 min starts the timer.
      await tester.enterText(field, '85');
      await tester.tap(find.text('Start'));
      await tester.pump();

      expect(SleepTimerService.instance.isActive, isTrue);
      expect(
        SleepTimerService.instance.remainingTimeNotifier.value?.inMinutes,
        85,
      );
      SleepTimerService.instance.cancel();
    },
  );

  testWidgets(
    'shows +5 min and +15 min extend chips when duration timer is active',
    (tester) async {
      SleepTimerService.instance.startDurationTimer(
        const Duration(minutes: 10),
        onTrigger: () {},
      );

      await tester.pumpWidget(buildSheet());
      await tester.pump();

      expect(find.text('5 min'), findsOneWidget);
      expect(find.text('15 min'), findsOneWidget);

      await tester.tap(find.text('5 min'));
      await tester.pump();
      expect(
        SleepTimerService.instance.remainingTimeNotifier.value?.inMinutes,
        greaterThanOrEqualTo(14),
      );
      SleepTimerService.instance.cancel();
    },
  );
}
