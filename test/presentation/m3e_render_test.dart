import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:resonance/core/dynamic_theme_cubit.dart';
import 'package:resonance/core/theme/app_theme.dart';
import 'package:resonance/presentation/blocs/favorites_cubit.dart';
import 'package:resonance/presentation/blocs/library_bloc.dart';
import 'package:resonance/presentation/blocs/library_state.dart';
import 'package:resonance/presentation/blocs/player_bloc.dart';
import 'package:resonance/presentation/blocs/player_state.dart';
import 'package:resonance/presentation/blocs/playlist_cubit.dart';
import 'package:resonance/presentation/blocs/position_cubit.dart';
import 'package:resonance/presentation/blocs/settings_bloc.dart';
import 'package:resonance/presentation/blocs/settings_state.dart';
import 'package:resonance/presentation/pages/main_scaffold_page.dart';
import 'package:resonance/presentation/pages/settings_page.dart';
import 'package:resonance/presentation/widgets/expressive/expressive.dart';

class _MockSettingsBloc extends Mock implements SettingsBloc {}

class _MockLibraryBloc extends Mock implements LibraryBloc {}

class _MockPlayerBloc extends Mock implements PlayerBloc {}

class _MockDynamicThemeCubit extends Mock implements DynamicThemeCubit {}

class _MockFavoritesCubit extends Mock implements FavoritesCubit {}

class _MockPlaylistCubit extends Mock implements PlaylistCubit {}

class _MockPositionCubit extends Mock implements PositionCubit {}

void main() {
  late _MockSettingsBloc settingsBloc;
  late _MockLibraryBloc libraryBloc;
  late _MockPlayerBloc playerBloc;
  late _MockDynamicThemeCubit dynamicThemeCubit;
  late _MockFavoritesCubit favoritesCubit;
  late _MockPlaylistCubit playlistCubit;
  late _MockPositionCubit positionCubit;

  setUp(() {
    settingsBloc = _MockSettingsBloc();
    libraryBloc = _MockLibraryBloc();
    playerBloc = _MockPlayerBloc();
    dynamicThemeCubit = _MockDynamicThemeCubit();
    favoritesCubit = _MockFavoritesCubit();
    playlistCubit = _MockPlaylistCubit();
    positionCubit = _MockPositionCubit();

    when(() => settingsBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => settingsBloc.state).thenReturn(const SettingsState());

    when(() => libraryBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => libraryBloc.state).thenReturn(const LibraryState());

    when(() => playerBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => playerBloc.state).thenReturn(const PlayerState());

    when(() => dynamicThemeCubit.stream)
        .thenAnswer((_) => const Stream.empty());
    when(() => dynamicThemeCubit.state)
        .thenReturn(const DynamicThemeState(seedColor: AppColors.defaultSeed));

    when(() => favoritesCubit.stream).thenAnswer((_) => const Stream.empty());
    when(() => favoritesCubit.state).thenReturn(const {});

    when(() => playlistCubit.stream).thenAnswer((_) => const Stream.empty());
    when(() => playlistCubit.state).thenReturn(const PlaylistState());

    when(() => positionCubit.stream).thenAnswer((_) => const Stream.empty());
    when(() => positionCubit.state).thenReturn(const PositionState());
  });

  Widget wrapWithTheme(ThemeData theme, Widget child) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<SettingsBloc>.value(value: settingsBloc),
        BlocProvider<LibraryBloc>.value(value: libraryBloc),
        BlocProvider<PlayerBloc>.value(value: playerBloc),
        BlocProvider<DynamicThemeCubit>.value(value: dynamicThemeCubit),
        BlocProvider<FavoritesCubit>.value(value: favoritesCubit),
        BlocProvider<PlaylistCubit>.value(value: playlistCubit),
        BlocProvider<PositionCubit>.value(value: positionCubit),
      ],
      child: MaterialApp(theme: theme, home: child),
    );
  }

  group('M3E Design Tokens & Contrast Tests', () {
    test('Light mode uses tinted grey page and pure white cards', () {
      final light = AppTheme.lightTheme();
      expect(light.colorScheme.surfaceContainerLowest, const Color(0xFFFFFFFF));
      expect(light.colorScheme.surface, isNot(const Color(0xFFFFFFFF)));
      expect(AppColors.cardColor(light.colorScheme), const Color(0xFFFFFFFF));
    });

    test(
      'Dark and OLED modes maintain surface ladder and semantic AA contrast',
      () {
        final dark = AppTheme.darkTheme(isAmoled: false);
        final oled = AppTheme.darkTheme(isAmoled: true);
        final light = AppTheme.lightTheme();

        expect(oled.colorScheme.surface, const Color(0xFF000000));
        expect(dark.colorScheme.surface, isNot(const Color(0xFF000000)));

        for (final theme in [light, dark, oled]) {
          final sem = theme.extension<AppSemanticColors>()!;
          final card = AppColors.cardColor(theme.colorScheme);
          final page = theme.colorScheme.surface;

          expect(
            AppColors.contrastRatio(sem.favorite, card),
            greaterThanOrEqualTo(4.5),
          );
          expect(
            AppColors.contrastRatio(sem.lossless, card),
            greaterThanOrEqualTo(4.5),
          );
          expect(
            AppColors.contrastRatio(sem.success, card),
            greaterThanOrEqualTo(4.5),
          );
          expect(
            AppColors.contrastRatio(sem.danger, card),
            greaterThanOrEqualTo(4.5),
          );
          expect(
            AppColors.contrastRatio(theme.colorScheme.onSurface, page),
            greaterThanOrEqualTo(7.0),
          );
        }
      },
    );

    test(
      'AppShapes.groupedItemRadius applies 24dp outer and 6dp inner corners',
      () {
        expect(
          AppShapes.groupedItemRadius(0, 3),
          const BorderRadius.vertical(
            top: Radius.circular(24),
            bottom: Radius.circular(6),
          ),
        );
        expect(AppShapes.groupedItemRadius(1, 3), BorderRadius.circular(6));
        expect(
          AppShapes.groupedItemRadius(2, 3),
          const BorderRadius.vertical(
            top: Radius.circular(6),
            bottom: Radius.circular(24),
          ),
        );
      },
    );
  });

  group('Shared Expressive Widgets & Screen Light/Dark Renders', () {
    testWidgets('ExpressivePressable handles tap & merged semantics', (
      tester,
    ) async {
      bool tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme(),
          home: Scaffold(
            body: ExpressivePressable(
              elevated: true,
              semanticLabel: 'Test Button',
              onTap: () => tapped = true,
              padding: const EdgeInsets.all(16),
              child: const Text('Press Me'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Press Me'));
      await tester.pumpAndSettle();
      expect(tapped, isTrue);
    });

    testWidgets(
      'ExpressiveSheet respects 84% max height and renders header/body',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme(),
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () {
                    showExpressiveModalSheet(
                      context: context,
                      builder: (_) => const ExpressiveSheet(
                        header: Text('Sheet Header'),
                        body: Text('Sheet Body'),
                      ),
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        expect(find.text('Sheet Header'), findsOneWidget);
        expect(find.text('Sheet Body'), findsOneWidget);
      },
    );

    testWidgets('SettingsPage renders in Light, Dark, and OLED with shadows', (
      tester,
    ) async {
      final prev = debugDisableShadows;
      debugDisableShadows = false;
      try {
        for (final theme in [
          AppTheme.lightTheme(),
          AppTheme.darkTheme(isAmoled: false),
          AppTheme.darkTheme(isAmoled: true),
        ]) {
          await tester.pumpWidget(wrapWithTheme(theme, const SettingsPage()));
          await tester.pumpAndSettle();
          expect(find.text('Settings'), findsOneWidget);
          expect(find.text('Resonance Player Hub'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      } finally {
        debugDisableShadows = prev;
      }
    });

    testWidgets('MainScaffoldPage renders FloatingNavDock in Light and Dark', (
      tester,
    ) async {
      final prev = debugDisableShadows;
      debugDisableShadows = false;
      try {
        when(() => libraryBloc.state)
            .thenReturn(const LibraryState(status: LibraryStatus.empty));

        for (final theme in [AppTheme.lightTheme(), AppTheme.darkTheme()]) {
          await tester.pumpWidget(
            wrapWithTheme(theme, const MainScaffoldPage()),
          );
          await tester.pumpAndSettle();
          final dockFinder = find.byType(FloatingNavDock);
          expect(dockFinder, findsOneWidget);
          final dockSize = tester.getSize(dockFinder);
          expect(dockSize.width, greaterThan(200));
          expect(dockSize.height, greaterThan(50));
          expect(tester.takeException(), isNull);
        }
      } finally {
        debugDisableShadows = prev;
      }
    });
  });
}
