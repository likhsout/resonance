import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Material 3 Expressive shape and spacing tokens.
abstract final class AppShapes {
  // Radii
  static const double groupedOuter = 24.0;
  static const double groupedInner = 6.0;
  static const double groupedGap = 4.0;
  static const double row = 20.0;
  static const double featureTile = 22.0;
  static const double hero = 24.0;
  static const double chartCard = 28.0;
  static const double sheetTop = 36.0;
  static const double dialog = 28.0;
  static const double fab = 16.0;
  static const double artwork = 14.0;
  static const double fullArtwork = 24.0;
  static const double miniPlayer = 24.0;
  static const double badge = 6.0;
  static const double pill = 999.0;

  // Spacing
  static const double space4 = 4.0;
  static const double space8 = 8.0;
  static const double space12 = 12.0;
  static const double space16 = 16.0;
  static const double space20 = 20.0;
  static const double space24 = 24.0;
  static const double space32 = 32.0;

  // Layout dimensions
  static const double minTouchTarget = 48.0;
  static const double miniPlayerHeight = 62.0;
  static const double miniPlayerMarginHorizontal = 12.0;
  static const double miniPlayerMarginBottom = 10.0;
  static const double miniPlayerArtworkSize = 44.0;
  static const double navDockHeight = 68.0;
  static const double navDockMarginHorizontal = 16.0;
  static const double navDockMarginBottom = 12.0;
  static const double blurFrostedGlass = 24.0;
  static const double blurAmbientBackdrop = 36.0;

  /// Computes the corner radius for item at [index] inside a grouped list of [count] items.
  static BorderRadius groupedItemRadius(int index, int count) {
    if (count <= 1) {
      return BorderRadius.circular(groupedOuter);
    }
    if (index == 0) {
      return const BorderRadius.vertical(
        top: Radius.circular(groupedOuter),
        bottom: Radius.circular(groupedInner),
      );
    }
    if (index == count - 1) {
      return const BorderRadius.vertical(
        top: Radius.circular(groupedInner),
        bottom: Radius.circular(groupedOuter),
      );
    }
    return BorderRadius.circular(groupedInner);
  }
}

/// Depth for the whole app, in two Material 3 Expressive levels:
///
/// 1. [cardShadow]: content cards, a soft close shadow.
/// 2. [dockShadow]: floating pieces (mini player, nav bar, sheets, artwork).
///
/// Light mode uses shadows tinted with the accent colour. Shadows hardly show
/// on dark backgrounds, so dark surfaces also get a faint light hairline
/// ([cardBorderColor]) that separates the layers.
abstract final class AppDepth {
  static const Color _lightShadowInk = Color(0xFF0F172A);

  static Color _ink(Color? tint) =>
      tint == null ? _lightShadowInk : Color.lerp(_lightShadowInk, tint, 0.3)!;

  /// Level 1: soft two-layer shadow for content cards.
  static List<BoxShadow> cardShadow(Brightness brightness, {Color? tint}) {
    if (brightness == Brightness.light) {
      final ink = _ink(tint);
      return [
        BoxShadow(
          color: ink.withValues(alpha: 0.05),
          offset: const Offset(0, 1),
          blurRadius: 3,
        ),
        BoxShadow(
          color: ink.withValues(alpha: 0.11),
          offset: const Offset(0, 8),
          blurRadius: 22,
          spreadRadius: -6,
        ),
      ];
    }
    return [
      BoxShadow(
        color: const Color(0xFF000000).withValues(alpha: 0.38),
        offset: const Offset(0, 6),
        blurRadius: 16,
        spreadRadius: -4,
      ),
    ];
  }

  /// Hairline: none in light mode (shadows do the work), 7% white in dark.
  static Color cardBorderColor(Brightness brightness) {
    return brightness == Brightness.light
        ? _lightShadowInk.withValues(alpha: 0.05)
        : const Color(0xFFFFFFFF).withValues(alpha: 0.07);
  }

  /// Card [BoxDecoration]: tonal fill plus level-1 depth.
  ///
  /// Pass [elevated] `false` inside bottom sheets and dialogs: those cards
  /// already sit on a raised surface, so they stay flat.
  static BoxDecoration cardDecoration(
    ColorScheme scheme, {
    BorderRadius? borderRadius,
    Color? color,
    bool elevated = true,
  }) {
    final radius = borderRadius ?? BorderRadius.circular(AppShapes.row);
    final fill =
        color ??
        (elevated ? AppColors.cardColor(scheme) : scheme.surfaceContainerHigh);
    final dark = scheme.brightness == Brightness.dark;
    final visibleFill = fill.a > 0;
    return BoxDecoration(
      color: fill,
      borderRadius: radius,
      border: dark && visibleFill
          ? Border.all(color: cardBorderColor(scheme.brightness))
          : null,
      boxShadow: elevated && visibleFill
          ? cardShadow(scheme.brightness, tint: scheme.primary)
          : const [],
    );
  }

  /// Tinted glow for hero balance/summary/player cards.
  static List<BoxShadow> heroGlow(Color tint, Brightness brightness) {
    final alpha = brightness == Brightness.light ? 0.22 : 0.28;
    return [
      BoxShadow(
        color: tint.withValues(alpha: alpha),
        offset: const Offset(0, 12),
        blurRadius: 28,
        spreadRadius: -8,
      ),
      ...cardShadow(brightness),
    ];
  }

  /// Stronger floating shadow for the floating nav dock, miniplayer, and FABs.
  static List<BoxShadow> dockShadow(Brightness brightness) {
    if (brightness == Brightness.light) {
      return [
        BoxShadow(
          color: _lightShadowInk.withValues(alpha: 0.08),
          offset: const Offset(0, 4),
          blurRadius: 10,
        ),
        BoxShadow(
          color: _lightShadowInk.withValues(alpha: 0.14),
          offset: const Offset(0, 14),
          blurRadius: 32,
          spreadRadius: -6,
        ),
      ];
    }
    return [
      BoxShadow(
        color: const Color(0xFF000000).withValues(alpha: 0.48),
        offset: const Offset(0, 10),
        blurRadius: 24,
        spreadRadius: -4,
      ),
    ];
  }
}
