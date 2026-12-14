import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resonance/core/app_theme.dart';
import 'package:resonance/core/dynamic_theme_cubit.dart';

void main() {
  group('DynamicThemeCubit', () {
    test('initial state defaults to dark theme mode and default seed', () {
      final cubit = DynamicThemeCubit();
      expect(cubit.state.themeMode, ThemeMode.dark);
      expect(cubit.state.seedColor, AppTheme.defaultSeed);
      expect(cubit.state.isDynamic, isTrue);
      expect(cubit.state.accentColorKey, AppAccents.dynamicKey);
    });

    test('setThemeMode updates themeMode', () {
      final cubit = DynamicThemeCubit();
      cubit.setThemeMode(ThemeMode.dark);
      expect(cubit.state.themeMode, ThemeMode.dark);

      cubit.setThemeMode(ThemeMode.light);
      expect(cubit.state.themeMode, ThemeMode.light);
    });

    test('setAccentKey changes seed color for preset accents', () {
      final cubit = DynamicThemeCubit();
      cubit.setAccentKey('blue');

      expect(cubit.state.accentColorKey, 'blue');
      expect(cubit.state.isDynamic, isFalse);
      expect(cubit.state.seedColor, const Color(0xFF0061A4));
    });

    test('setWallpaperSeed updates seed if in dynamic mode without artwork dominant', () {
      final cubit = DynamicThemeCubit();
      const wallpaperColor = Color(0xFF2E6C38);
      cubit.setWallpaperSeed(wallpaperColor);

      expect(cubit.state.seedColor, wallpaperColor);
    });

    test('setWallpaperSeed does NOT override preset accent color', () {
      final cubit = DynamicThemeCubit();
      cubit.setAccentKey('amber');
      const wallpaperColor = Color(0xFF2E6C38);
      cubit.setWallpaperSeed(wallpaperColor);

      expect(cubit.state.accentColorKey, 'amber');
      expect(cubit.state.seedColor, const Color(0xFF8C5000));
    });

    test('switching back to dynamic restores wallpaper or default seed', () {
      final cubit = DynamicThemeCubit();
      const wallpaperColor = Color(0xFF2E6C38);
      cubit.setWallpaperSeed(wallpaperColor);

      cubit.setAccentKey('pink');
      expect(cubit.state.seedColor, const Color(0xFF9B4062));

      cubit.setAccentKey(AppAccents.dynamicKey);
      expect(cubit.state.isDynamic, isTrue);
      expect(cubit.state.seedColor, wallpaperColor);
    });

    test('cacheWallpaperSeed stores wallpaper color without immediately emitting', () {
      final cubit = DynamicThemeCubit();
      const wallpaperColor = Color(0xFF123456);
      cubit.cacheWallpaperSeed(wallpaperColor);

      // State is unchanged (still defaultSeed)
      expect(cubit.state.seedColor, AppTheme.defaultSeed);

      // But when resetToDefaultOrWallpaper is called, it uses the cached seed
      cubit.resetToDefaultOrWallpaper();
      expect(cubit.state.seedColor, wallpaperColor);
    });

    test('a missing cover clears its colours and keeps a chosen accent', () async {
      final cubit = DynamicThemeCubit();
      cubit.setAccentKey('blue');
      await cubit.updateFromArtworkBytes(null);
      expect(cubit.state.artworkColor, isNull);
      expect(cubit.state.accentColorKey, 'blue');
      expect(cubit.state.seedColor, const Color(0xFF0061A4));
    });

    test('copyWith keeps cover colours unless told to clear them', () {
      const base = DynamicThemeState(
        seedColor: Colors.red,
        artworkColor: Colors.green,
        artworkSecondaryColor: Colors.blue,
      );
      expect(base.copyWith(themeMode: ThemeMode.light).artworkColor,
          Colors.green);
      final cleared = base.copyWith(clearArtworkColors: true);
      expect(cleared.artworkColor, isNull);
      expect(cleared.artworkSecondaryColor, isNull);
    });
  });
}
