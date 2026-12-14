import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/theme/app_theme.dart';
import 'core/dynamic_theme_cubit.dart';
import 'core/injection.dart';
import 'core/permission_helper.dart';
import 'presentation/blocs/favorites_cubit.dart';
import 'presentation/blocs/library_bloc.dart';
import 'presentation/blocs/library_event.dart';
import 'presentation/blocs/player_bloc.dart';
import 'presentation/blocs/player_event.dart';
import 'presentation/blocs/player_state.dart';
import 'presentation/blocs/playlist_cubit.dart';
import 'presentation/blocs/position_cubit.dart';
import 'presentation/blocs/settings_bloc.dart';
import 'presentation/blocs/settings_event.dart';
import 'presentation/blocs/settings_state.dart';
import 'presentation/pages/main_scaffold_page.dart';

class ResonanceApp extends StatefulWidget {
  const ResonanceApp({super.key});

  @override
  State<ResonanceApp> createState() => _ResonanceAppState();
}

class _ResonanceAppState extends State<ResonanceApp>
    with WidgetsBindingObserver {
  late final PlayerBloc _playerBloc;
  late final PositionCubit _positionCubit;
  late final FavoritesCubit _favoritesCubit;
  late final PlaylistCubit _playlistCubit;
  late final LibraryBloc _libraryBloc;
  late final SettingsBloc _settingsBloc;
  late final DynamicThemeCubit _dynamicThemeCubit;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _playerBloc = sl<PlayerBloc>();
    _positionCubit = sl<PositionCubit>();
    _favoritesCubit = sl<FavoritesCubit>();
    _playlistCubit = sl<PlaylistCubit>();
    _libraryBloc = sl<LibraryBloc>();
    _settingsBloc = sl<SettingsBloc>();
    _dynamicThemeCubit = sl<DynamicThemeCubit>();

    // Defer initial data queries to post-first-frame so the first complete UI frame
    // is painted unconditionally before heavy async disk/media operations.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _settingsBloc.add(const LoadSettingsEvent());
        _libraryBloc.add(const LoadLibraryEvent());
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Directives compliance: Save playback position on app backgrounding (paused/detached)
    _playerBloc.add(AppLifecycleStateChanged(state));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // Keep get_it singleton BLoCs alive when MainActivity is swiped from
    // Recents: AudioServiceFragmentActivity keeps the FlutterEngine running so
    // background playback, queue advance, and notification controls continue.
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _playerBloc),
        BlocProvider.value(value: _positionCubit),
        BlocProvider.value(value: _favoritesCubit),
        BlocProvider.value(value: _playlistCubit),
        BlocProvider.value(value: _libraryBloc),
        BlocProvider.value(value: _settingsBloc),
        BlocProvider.value(value: _dynamicThemeCubit),
      ],
      child: BlocListener<PlayerBloc, PlayerState>(
        listenWhen: (prev, curr) => !prev.isPlaying && curr.isPlaying,
        listener: (_, _) => PermissionHelper.ensureNotificationPermission(),
        child: BlocListener<SettingsBloc, SettingsState>(
          listenWhen: (prev, curr) =>
              prev.themeMode != curr.themeMode ||
              prev.accentColorKey != curr.accentColorKey,
          listener: (context, settingsState) {
            _dynamicThemeCubit.setThemeMode(settingsState.themeMode);
            _dynamicThemeCubit.setAccentKey(settingsState.accentColorKey);
          },
          child: BlocBuilder<SettingsBloc, SettingsState>(
            builder: (context, settingsState) {
              return BlocBuilder<DynamicThemeCubit, DynamicThemeState>(
                builder: (context, themeState) {
                  return DynamicColorBuilder(
                    builder:
                        (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
                          if (lightDynamic != null) {
                            _dynamicThemeCubit.cacheWallpaperSeed(
                              lightDynamic.primary,
                            );
                          }

                          final useDynamicPalette =
                              themeState.isDynamic &&
                              !themeState.isArtworkDominant;

                          final lightTheme = AppTheme.lightTheme(
                            colorScheme: useDynamicPalette
                                ? lightDynamic
                                : null,
                            seedColor: themeState.seedColor,
                          );

                          final darkTheme = AppTheme.darkTheme(
                            colorScheme: useDynamicPalette ? darkDynamic : null,
                            seedColor: themeState.seedColor,
                            isAmoled: settingsState.amoledDark,
                          );

                          final effectiveThemeMode = settingsState.isLoaded
                              ? themeState.themeMode
                              : ThemeMode.dark;

                          return MaterialApp(
                            title: 'Resonance',
                            debugShowCheckedModeBanner: false,
                            themeMode: effectiveThemeMode,
                            theme: lightTheme,
                            darkTheme: darkTheme,
                            themeAnimationDuration: AppMotion.medium,
                            themeAnimationCurve: AppMotion.standard,
                            builder: (context, child) {
                              final isDark =
                                  Theme.of(context).brightness ==
                                  Brightness.dark;
                              final overlay = SystemUiOverlayStyle(
                                statusBarColor: Colors.transparent,
                                systemNavigationBarColor: Colors.transparent,
                                systemNavigationBarDividerColor:
                                    Colors.transparent,
                                statusBarIconBrightness: isDark
                                    ? Brightness.light
                                    : Brightness.dark,
                                statusBarBrightness: isDark
                                    ? Brightness.dark
                                    : Brightness.light,
                                systemNavigationBarIconBrightness: isDark
                                    ? Brightness.light
                                    : Brightness.dark,
                              );
                              return AnnotatedRegion<SystemUiOverlayStyle>(
                                value: overlay,
                                child: child ?? const SizedBox.shrink(),
                              );
                            },
                            home: const MainScaffoldPage(),
                          );
                        },
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
