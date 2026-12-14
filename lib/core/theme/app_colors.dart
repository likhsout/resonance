import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Representation of a selectable user accent color option.
class AccentOption {
  final String key;
  final String label;
  final Color? color;

  const AccentOption({required this.key, required this.label, this.color});

  bool get isDynamic => color == null;
}

/// Curated Material 3 Expressive accent color presets.
/// Keys are persisted in Hive (`accentColorKey`); do not rename keys.
class AppAccents {
  static const String dynamicKey = 'dynamic';

  static const List<AccentOption> options = [
    AccentOption(key: 'dynamic', label: 'Dynamic'),
    AccentOption(key: 'violet', label: 'Violet', color: Color(0xFF6750A4)),
    AccentOption(key: 'blue', label: 'Ocean', color: Color(0xFF0061A4)),
    AccentOption(key: 'teal', label: 'Teal', color: Color(0xFF006A6A)),
    AccentOption(key: 'green', label: 'Forest', color: Color(0xFF2E6C38)),
    AccentOption(key: 'amber', label: 'Amber', color: Color(0xFF8C5000)),
    AccentOption(key: 'coral', label: 'Crimson', color: Color(0xFFB3261E)),
    AccentOption(key: 'pink', label: 'Sakura', color: Color(0xFF9B4062)),
  ];

  static AccentOption fromKey(String key) {
    return options.firstWhere(
      (opt) => opt.key == key,
      orElse: () => options.first,
    );
  }
}

/// Color utilities, WCAG contrast helpers, and 6-step tonal surface ladder.
abstract final class AppColors {
  static const Color defaultSeed = Color(0xFF6750A4);

  // Light base tones: soft tinted grey page + pure white cards.
  static const Color lightPageBase = Color(0xFFF0F2F6);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightInk = Color(0xFF0F172A);
  static const Color lightInkMuted = Color(0xFF475569);

  // Dark base tones: slate-tinted dark page + elevated tinted cards.
  static const Color darkPageBase = Color(0xFF171A21);
  static const Color darkCardBase = Color(0xFF323846);
  static const Color darkInk = Color(0xFFF1F5F9);
  static const Color darkInkMuted = Color(0xFFCBD5E1);

  // OLED base tones: true black page + deep navy-slate cards.
  static const Color oledPageBase = Color(0xFF000000);
  static const Color oledCardBase = Color(0xFF141824);

  /// Tints [base] toward [primary] by [amount] (0.0 - 1.0).
  static Color tint(Color base, Color primary, double amount) {
    return Color.lerp(base, primary, amount.clamp(0.0, 1.0))!;
  }

  /// Returns an accessible foreground color (dark or light ink) on [background]
  /// by comparing WCAG 2.1 contrast ratios.
  static Color onColorFor(
    Color background, {
    Color dark = lightInk,
    Color light = const Color(0xFFFFFFFF),
  }) {
    return contrastRatio(dark, background) >= contrastRatio(light, background)
        ? dark
        : light;
  }

  /// Computes WCAG 2.1 contrast ratio between [a] and [b] (1.0 - 21.0).
  static double contrastRatio(Color a, Color b) {
    final lumA = a.computeLuminance();
    final lumB = b.computeLuminance();
    final brightest = math.max(lumA, lumB);
    final darkest = math.min(lumA, lumB);
    return (brightest + 0.05) / (darkest + 0.05);
  }

  /// Builds a 6-step tonal surface ladder tinted 3-10% with [base.primary].
  static ColorScheme buildLightScheme(ColorScheme base) {
    final primary = base.primary;
    return base.copyWith(
      surface: tint(lightPageBase, primary, 0.05),
      surfaceContainerLowest: lightCard,
      surfaceContainerLow: tint(const Color(0xFFF8F9FC), primary, 0.03),
      surfaceContainer: tint(const Color(0xFFE9ECF2), primary, 0.06),
      surfaceContainerHigh: tint(const Color(0xFFE0E4EC), primary, 0.08),
      surfaceContainerHighest: tint(const Color(0xFFD6DBE6), primary, 0.10),
      onSurface: lightInk,
      onSurfaceVariant: lightInkMuted,
      outline: tint(const Color(0xFF64748B), primary, 0.08),
      outlineVariant: tint(const Color(0xFFCBD5E1), primary, 0.10),
    );
  }

  /// Builds a 6-step dark or OLED tonal surface ladder tinted 3-10% with [base.primary].
  static ColorScheme buildDarkScheme(
    ColorScheme base, {
    bool isAmoled = false,
  }) {
    final primary = base.primary;
    if (isAmoled) {
      return base.copyWith(
        surface: oledPageBase,
        surfaceContainerLowest: oledPageBase,
        surfaceContainerLow: tint(const Color(0xFF0D1018), primary, 0.04),
        surfaceContainer: tint(oledCardBase, primary, 0.05),
        surfaceContainerHigh: tint(const Color(0xFF1D2333), primary, 0.07),
        surfaceContainerHighest: tint(const Color(0xFF262E42), primary, 0.09),
        onSurface: darkInk,
        onSurfaceVariant: darkInkMuted,
        outline: tint(const Color(0xFF64748B), primary, 0.10),
        outlineVariant: tint(const Color(0xFF334155), primary, 0.10),
      );
    }

    return base.copyWith(
      surface: tint(darkPageBase, primary, 0.03),
      surfaceContainerLowest: tint(const Color(0xFF101319), primary, 0.03),
      surfaceContainerLow: tint(const Color(0xFF222733), primary, 0.05),
      surfaceContainer: tint(darkCardBase, primary, 0.07),
      surfaceContainerHigh: tint(const Color(0xFF3B4252), primary, 0.08),
      surfaceContainerHighest: tint(const Color(0xFF454D5F), primary, 0.10),
      onSurface: darkInk,
      onSurfaceVariant: darkInkMuted,
      outline: tint(const Color(0xFF94A3B8), primary, 0.08),
      outlineVariant: tint(const Color(0xFF475569), primary, 0.10),
    );
  }

  /// Tonal fill for flat cards on the page surface: white in light mode,
  /// a tinted container tone in dark and OLED, so cards read without shadows.
  static Color cardColor(ColorScheme scheme) {
    return scheme.brightness == Brightness.light
        ? scheme.surfaceContainerLowest
        : scheme.surfaceContainer;
  }
}

/// Semantic colors guaranteed to pass WCAG AA contrast in Light, Dark, and OLED.
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  final Color favorite;
  final Color lossless;
  final Color warning;
  final Color success;
  final Color danger;
  final Color scrim;
  final Color hairline;

  // Skeuomorphic vinyl turntable tokens (consistent across themes)
  final Color vinylBase;
  final Color vinylLabel;
  final Color vinylTonearm;
  final Color vinylHighlight;

  const AppSemanticColors({
    required this.favorite,
    required this.lossless,
    required this.warning,
    required this.success,
    required this.danger,
    required this.scrim,
    required this.hairline,
    required this.vinylBase,
    required this.vinylLabel,
    required this.vinylTonearm,
    required this.vinylHighlight,
  });

  static const light = AppSemanticColors(
    favorite: Color(0xFFC81E3A), // >= 4.5:1 on white & #F0F2F6
    lossless: Color(0xFF92400E), // >= 4.5:1 on white & #F0F2F6
    warning: Color(0xFFB45309), // >= 4.5:1 on white
    success: Color(0xFF15803D), // >= 4.5:1 on white & #F0F2F6
    danger: Color(0xFFB91C1C), // >= 4.5:1 on white & #F0F2F6
    scrim: Color(0x8C0F172A),
    hairline: Color(0x0D0F172A), // 5% ink
    vinylBase: Color(0xFF141316),
    vinylLabel: Color(0xFFFFC93C),
    vinylTonearm: Color(0xFF424242),
    vinylHighlight: Color(0xFFC0C0C0),
  );

  static const dark = AppSemanticColors(
    favorite: Color(0xFFFF8FA3), // >= 4.5:1 on #323846, #171A21, and #000000
    lossless: Color(0xFFFCD34D), // >= 4.5:1 on #323846, #171A21, and #000000
    warning: Color(0xFFFBBF24), // >= 4.5:1 on #323846, #171A21, and #000000
    success: Color(0xFF4ADE80), // >= 4.5:1 on #323846, #171A21, and #000000
    danger: Color(0xFFFCA5A5), // >= 4.5:1 on #323846, #171A21, and #000000
    scrim: Color(0xB3000000),
    hairline: Color(0x12FFFFFF), // 7% white
    vinylBase: Color(0xFF141316),
    vinylLabel: Color(0xFFFFC93C),
    vinylTonearm: Color(0xFF424242),
    vinylHighlight: Color(0xFFC0C0C0),
  );

  static AppSemanticColors of(BuildContext context) {
    return Theme.of(context).extension<AppSemanticColors>() ??
        (Theme.of(context).brightness == Brightness.dark ? dark : light);
  }

  @override
  AppSemanticColors copyWith({
    Color? favorite,
    Color? lossless,
    Color? warning,
    Color? success,
    Color? danger,
    Color? scrim,
    Color? hairline,
    Color? vinylBase,
    Color? vinylLabel,
    Color? vinylTonearm,
    Color? vinylHighlight,
  }) {
    return AppSemanticColors(
      favorite: favorite ?? this.favorite,
      lossless: lossless ?? this.lossless,
      warning: warning ?? this.warning,
      success: success ?? this.success,
      danger: danger ?? this.danger,
      scrim: scrim ?? this.scrim,
      hairline: hairline ?? this.hairline,
      vinylBase: vinylBase ?? this.vinylBase,
      vinylLabel: vinylLabel ?? this.vinylLabel,
      vinylTonearm: vinylTonearm ?? this.vinylTonearm,
      vinylHighlight: vinylHighlight ?? this.vinylHighlight,
    );
  }

  @override
  AppSemanticColors lerp(ThemeExtension<AppSemanticColors>? other, double t) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      favorite: Color.lerp(favorite, other.favorite, t)!,
      lossless: Color.lerp(lossless, other.lossless, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      success: Color.lerp(success, other.success, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      vinylBase: Color.lerp(vinylBase, other.vinylBase, t)!,
      vinylLabel: Color.lerp(vinylLabel, other.vinylLabel, t)!,
      vinylTonearm: Color.lerp(vinylTonearm, other.vinylTonearm, t)!,
      vinylHighlight: Color.lerp(vinylHighlight, other.vinylHighlight, t)!,
    );
  }
}
