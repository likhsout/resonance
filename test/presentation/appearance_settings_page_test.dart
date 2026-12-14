import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:resonance/core/dynamic_theme_cubit.dart';
import 'package:resonance/presentation/blocs/settings_bloc.dart';
import 'package:resonance/presentation/blocs/settings_state.dart';
import 'package:resonance/presentation/pages/settings/appearance_settings_page.dart';
import 'package:resonance/presentation/widgets/expressive/scallop_border.dart';

class MockSettingsBloc extends Mock implements SettingsBloc {}

class MockDynamicThemeCubit extends Mock implements DynamicThemeCubit {}

void main() {
  late MockSettingsBloc settings;
  late MockDynamicThemeCubit themeCubit;

  setUp(() {
    settings = MockSettingsBloc();
    themeCubit = MockDynamicThemeCubit();
    when(() => settings.stream).thenAnswer((_) => const Stream.empty());
    when(() => themeCubit.stream).thenAnswer((_) => const Stream.empty());
    when(() => themeCubit.state)
        .thenReturn(const DynamicThemeState(seedColor: Colors.deepPurple));
  });

  Future<void> pumpPage(WidgetTester tester, SettingsState state) async {
    when(() => settings.state).thenReturn(state);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<SettingsBloc>.value(value: settings),
          BlocProvider<DynamicThemeCubit>.value(value: themeCubit),
        ],
        child: const MaterialApp(home: AppearanceSettingsPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Switch pureBlackSwitch(WidgetTester tester) => tester.widget<Switch>(
    find.descendant(
      of: find.widgetWithText(SwitchListTile, 'Pure black'),
      matching: find.byType(Switch),
    ),
  );

  testWidgets('Pure black is off-limits while the light theme is chosen', (
    tester,
  ) async {
    await pumpPage(tester, const SettingsState(themeMode: ThemeMode.light));

    expect(pureBlackSwitch(tester).onChanged, isNull);
    expect(find.text('Only used with the dark theme'), findsOneWidget);
  });

  testWidgets('Pure black can be switched with the dark or system theme', (
    tester,
  ) async {
    await pumpPage(tester, const SettingsState(themeMode: ThemeMode.dark));
    expect(pureBlackSwitch(tester).onChanged, isNotNull);

    await pumpPage(tester, const SettingsState(themeMode: ThemeMode.system));
    expect(pureBlackSwitch(tester).onChanged, isNotNull);
  });

  testWidgets('shows the dynamic option, every accent and the active name', (
    tester,
  ) async {
    await pumpPage(tester, const SettingsState(accentColorKey: 'blue'));

    expect(find.text('Dynamic'), findsOneWidget);
    expect(find.text('Ocean'), findsOneWidget); // badge with the active name
    for (final label in ['Violet', 'Teal', 'Forest', 'Amber', 'Crimson', 'Sakura']) {
      expect(find.byTooltip(label), findsOneWidget);
    }
  });

  test('ScallopBorder morphs smoothly from a circle', () {
    const circle = ScallopBorder(depth: 0);
    const cookie = ScallopBorder(depth: 0.2, rotation: 1);
    final mid = cookie.lerpFrom(circle, 0.5)! as ScallopBorder;
    expect(mid.depth, closeTo(0.1, 1e-9));
    expect(mid.rotation, closeTo(0.5, 1e-9));

    // A circle reaches the full radius; a cookie dips inside it.
    const rect = Rect.fromLTWH(0, 0, 100, 100);
    expect(circle.getOuterPath(rect).getBounds().width, closeTo(100, 0.5));
    expect(cookie.getOuterPath(rect).contains(const Offset(50, 50)), isTrue);
  });
}
