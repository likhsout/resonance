import 'dart:async';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:palette_generator/palette_generator.dart';

import 'app_theme.dart';

class DynamicThemeState extends Equatable {
  final Color seedColor;
  final Color? secondaryColor;
  final ThemeMode themeMode;
  final bool isArtworkDominant;
  final String accentColorKey;

  /// Main and secondary colours of the current cover. Kept whatever the
  /// accent, so the player background can always follow the artwork.
  final Color? artworkColor;
  final Color? artworkSecondaryColor;

  const DynamicThemeState({
    required this.seedColor,
    this.secondaryColor,
    this.themeMode = ThemeMode.dark,
    this.isArtworkDominant = false,
    this.accentColorKey = AppAccents.dynamicKey,
    this.artworkColor,
    this.artworkSecondaryColor,
  });

  bool get isDynamic => accentColorKey == AppAccents.dynamicKey;

  DynamicThemeState copyWith({
    Color? seedColor,
    Color? secondaryColor,
    ThemeMode? themeMode,
    bool? isArtworkDominant,
    String? accentColorKey,
    Color? artworkColor,
    Color? artworkSecondaryColor,
    bool clearArtworkColors = false,
  }) {
    return DynamicThemeState(
      seedColor: seedColor ?? this.seedColor,
      secondaryColor: secondaryColor ?? this.secondaryColor,
      themeMode: themeMode ?? this.themeMode,
      isArtworkDominant: isArtworkDominant ?? this.isArtworkDominant,
      accentColorKey: accentColorKey ?? this.accentColorKey,
      artworkColor: clearArtworkColors
          ? null
          : artworkColor ?? this.artworkColor,
      artworkSecondaryColor: clearArtworkColors
          ? null
          : artworkSecondaryColor ?? this.artworkSecondaryColor,
    );
  }

  @override
  List<Object?> get props => [
    seedColor,
    secondaryColor,
    themeMode,
    isArtworkDominant,
    accentColorKey,
    artworkColor,
    artworkSecondaryColor,
  ];
}

class DynamicThemeCubit extends Cubit<DynamicThemeState> {
  Color? _wallpaperSeed;
  Uint8List? _lastArtworkBytes;
  Timer? _artworkDebounce;

  @override
  Future<void> close() {
    _artworkDebounce?.cancel();
    return super.close();
  }

  DynamicThemeCubit({Color? initialSeed})
    : super(DynamicThemeState(seedColor: initialSeed ?? AppTheme.defaultSeed));

  /// Selects an accent preset or returns to dynamic extraction.
  void setAccentKey(String key) {
    final option = AppAccents.fromKey(key);
    if (option.isDynamic) {
      emit(
        state.copyWith(
          accentColorKey: AppAccents.dynamicKey,
          isArtworkDominant: false,
        ),
      );
      // Re-evaluate from active artwork if available, otherwise wallpaper
      if (_lastArtworkBytes != null) {
        updateFromArtworkBytes(_lastArtworkBytes);
      } else {
        resetToDefaultOrWallpaper();
      }
    } else {
      emit(
        state.copyWith(
          seedColor: option.color!,
          accentColorKey: key,
          isArtworkDominant: false,
        ),
      );
    }
  }

  /// Wallpaper colour from the system, if the device reports one.
  Color? get wallpaperSeed => _wallpaperSeed;

  /// Caches the system wallpaper seed without triggering a state emission.
  /// Safe to call during widget build cycles (e.g. inside DynamicColorBuilder).
  void cacheWallpaperSeed(Color? color) {
    _wallpaperSeed = color;
  }

  /// Registers the system wallpaper seed (from dynamic_color) if detected.
  void setWallpaperSeed(Color? color) {
    _wallpaperSeed = color;
    if (state.isDynamic && !state.isArtworkDominant && color != null) {
      emit(state.copyWith(seedColor: color));
    }
  }

  /// Sets the active theme mode (light, dark, system).
  void setThemeMode(ThemeMode mode) {
    emit(state.copyWith(themeMode: mode));
  }

  /// Reads the cover's colours. They always drive the player background;
  /// they become the app accent only when the accent is set to dynamic.
  ///
  /// Debounced slightly so rapid carousel swipes settle at 60/120fps before
  /// extracting palette colours from a downscaled 48×48 thumbnail.
  Future<void> updateFromArtworkBytes(
    Uint8List? bytes, {
    Duration debounce = const Duration(milliseconds: 260),
  }) async {
    _lastArtworkBytes = bytes;
    _artworkDebounce?.cancel();

    if (bytes == null || bytes.isEmpty) {
      emit(state.copyWith(clearArtworkColors: true));
      if (state.isDynamic) resetToDefaultOrWallpaper();
      return;
    }

    if (debounce > Duration.zero) {
      final completer = Completer<void>();
      _artworkDebounce = Timer(debounce, () async {
        await _extractArtworkPalette(bytes);
        if (!completer.isCompleted) completer.complete();
      });
      return completer.future;
    }

    await _extractArtworkPalette(bytes);
  }

  Future<void> _extractArtworkPalette(Uint8List bytes) async {
    if (!identical(bytes, _lastArtworkBytes) || isClosed) return;

    try {
      final palette = await PaletteGenerator.fromImageProvider(
        ResizeImage(MemoryImage(bytes), width: 48, height: 48),
        maximumColorCount: 8,
      );
      // A newer cover arrived while this one was being read.
      if (!identical(bytes, _lastArtworkBytes) || isClosed) return;

      final dominantColor =
          palette.vibrantColor?.color ??
          palette.dominantColor?.color ??
          palette.mutedColor?.color;

      final secondary =
          palette.darkVibrantColor?.color ??
          palette.mutedColor?.color ??
          palette.lightVibrantColor?.color;

      if (dominantColor == null) {
        emit(state.copyWith(clearArtworkColors: true));
        if (state.isDynamic) resetToDefaultOrWallpaper();
        return;
      }

      if (state.isDynamic) {
        emit(
          state.copyWith(
            seedColor: dominantColor,
            secondaryColor: secondary ?? dominantColor,
            isArtworkDominant: true,
            artworkColor: dominantColor,
            artworkSecondaryColor: secondary ?? dominantColor,
          ),
        );
      } else {
        // Respect the chosen accent; only remember the cover colours.
        emit(
          state.copyWith(
            artworkColor: dominantColor,
            artworkSecondaryColor: secondary ?? dominantColor,
          ),
        );
      }
    } catch (_) {
      emit(state.copyWith(clearArtworkColors: true));
      if (state.isDynamic) resetToDefaultOrWallpaper();
    }
  }

  /// Resets the theme to the wallpaper seed or default theme seed.
  void resetToDefaultOrWallpaper() {
    if (!state.isDynamic) {
      final option = AppAccents.fromKey(state.accentColorKey);
      if (option.color != null) {
        emit(state.copyWith(seedColor: option.color, isArtworkDominant: false));
        return;
      }
    }

    emit(
      state.copyWith(
        seedColor: _wallpaperSeed ?? AppTheme.defaultSeed,
        isArtworkDominant: false,
      ),
    );
  }
}
