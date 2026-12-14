import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/dynamic_theme_cubit.dart';
import '../../../core/theme/app_theme.dart';
import '../../blocs/settings_bloc.dart';
import '../../blocs/settings_event.dart';
import '../../blocs/settings_state.dart';
import '../../widgets/expressive/expressive.dart';

/// Appearance settings: a live preview, theme, pure black and accent colour.
class AppearanceSettingsPage extends StatelessWidget {
  const AppearanceSettingsPage({super.key});

  void _setThemeMode(BuildContext context, ThemeMode mode) {
    context.read<SettingsBloc>().add(ChangeThemeModeEvent(mode));
    context.read<DynamicThemeCubit>().setThemeMode(mode);
  }

  void _setAccent(BuildContext context, String key) {
    context.read<SettingsBloc>().add(ChangeAccentColorEvent(key));
    context.read<DynamicThemeCubit>().setAccentKey(key);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Appearance'), centerTitle: false),
      body: BlocBuilder<SettingsBloc, SettingsState>(
        builder: (context, state) {
          final pureBlackAvailable = state.themeMode != ThemeMode.light;
          final pureBlackHint = switch (state.themeMode) {
            ThemeMode.light => 'Only used with the dark theme',
            ThemeMode.dark => 'Black background, easier on OLED screens',
            ThemeMode.system => 'Used when your phone is in dark mode',
          };
          final accent = AppAccents.fromKey(state.accentColorKey);

          return ListView(
            padding: const EdgeInsets.symmetric(
              vertical: AppShapes.space12,
              horizontal: AppShapes.space16,
            ),
            children: [
              const _ThemePreview(),
              const SizedBox(height: AppShapes.space16),
              ExpressiveGroupedList(
                items: [
                  ExpressiveGroupedItem(
                    padding: const EdgeInsets.all(AppShapes.space16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Theme', style: theme.textTheme.titleSmall),
                        const SizedBox(height: AppShapes.space12),
                        SegmentedButton<ThemeMode>(
                          showSelectedIcon: false,
                          expandedInsets: EdgeInsets.zero,
                          segments: const [
                            ButtonSegment(
                              value: ThemeMode.system,
                              icon: Icon(Icons.brightness_auto_rounded),
                              label: _SegmentLabel('System'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.light,
                              icon: Icon(Icons.light_mode_rounded),
                              label: _SegmentLabel('Light'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.dark,
                              icon: Icon(Icons.dark_mode_rounded),
                              label: _SegmentLabel('Dark'),
                            ),
                          ],
                          selected: {state.themeMode},
                          onSelectionChanged: (selection) =>
                              _setThemeMode(context, selection.first),
                        ),
                      ],
                    ),
                  ),
                  ExpressiveGroupedItem(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppShapes.space16,
                      vertical: 4,
                    ),
                    child: AnimatedOpacity(
                      duration: AppMotion.medium,
                      curve: AppMotion.emphasized,
                      opacity: pureBlackAvailable ? 1 : 0.5,
                      child: SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Pure black',
                          style: theme.textTheme.titleSmall,
                        ),
                        subtitle: AnimatedSwitcher(
                          duration: AppMotion.quick,
                          layoutBuilder: (current, previous) => Stack(
                            alignment: Alignment.centerLeft,
                            children: [...previous, ?current],
                          ),
                          child: Text(
                            pureBlackHint,
                            key: ValueKey(pureBlackHint),
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                        value: state.amoledDark,
                        onChanged: pureBlackAvailable
                            ? (value) => context.read<SettingsBloc>().add(
                                ToggleAmoledDarkEvent(value),
                              )
                            : null,
                      ),
                    ),
                  ),
                  ExpressiveGroupedItem(
                    padding: const EdgeInsets.all(AppShapes.space16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Accent colour',
                                style: theme.textTheme.titleSmall,
                              ),
                            ),
                            AnimatedSwitcher(
                              duration: AppMotion.quick,
                              transitionBuilder: (child, animation) =>
                                  FadeTransition(
                                    opacity: animation,
                                    child: ScaleTransition(
                                      scale: animation,
                                      child: child,
                                    ),
                                  ),
                              child: Container(
                                key: ValueKey(accent.key),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.secondaryContainer,
                                  borderRadius: BorderRadius.circular(
                                    AppShapes.pill,
                                  ),
                                ),
                                child: Text(
                                  accent.label,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: colorScheme.onSecondaryContainer,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppShapes.space16),
                        _DynamicAccentTile(
                          selected: accent.isDynamic,
                          onTap: () =>
                              _setAccent(context, AppAccents.dynamicKey),
                        ),
                        const SizedBox(height: AppShapes.space16),
                        _AccentSwatchRow(
                          selectedKey: state.accentColorKey,
                          onSelect: (key) => _setAccent(context, key),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppShapes.space32),
            ],
          );
        },
      ),
    );
  }
}

/// Segment label that never wraps; it shrinks a little on narrow screens.
class _SegmentLabel extends StatelessWidget {
  final String text;

  const _SegmentLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(text, maxLines: 1, softWrap: false),
    );
  }
}

/// A miniature screen drawn with the live colour scheme, so theme, pure black
/// and accent changes show up here the moment they are picked.
class _ThemePreview extends StatelessWidget {
  const _ThemePreview();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    const duration = AppMotion.medium;
    const curve = AppMotion.emphasized;

    Widget bar(double width, Color color, {double height = 8}) {
      return AnimatedContainer(
        duration: duration,
        curve: curve,
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(height / 2),
        ),
      );
    }

    Widget bubble({
      required bool outgoing,
      required double width,
      required Color color,
      required Color ink,
    }) {
      const r = Radius.circular(16);
      const tail = Radius.circular(4);
      return Align(
        alignment: outgoing ? Alignment.centerRight : Alignment.centerLeft,
        child: AnimatedContainer(
          duration: duration,
          curve: curve,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.only(
              topLeft: r,
              topRight: r,
              bottomLeft: outgoing ? r : tail,
              bottomRight: outgoing ? tail : r,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              bar(width, ink.withValues(alpha: 0.75), height: 6),
              const SizedBox(height: 5),
              bar(width * 0.6, ink.withValues(alpha: 0.45), height: 6),
            ],
          ),
        ),
      );
    }

    return ExcludeSemantics(
      child: AnimatedContainer(
        duration: duration,
        curve: curve,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.cardColor(scheme),
          borderRadius: BorderRadius.circular(AppShapes.hero),
        ),
        child: AnimatedContainer(
          duration: duration,
          curve: curve,
          height: 196,
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(18),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Column(
                children: [
                  // Mini app bar.
                  AnimatedContainer(
                    duration: duration,
                    curve: curve,
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    color: scheme.surfaceContainer,
                    child: Row(
                      children: [
                        AnimatedContainer(
                          duration: duration,
                          curve: curve,
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: scheme.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        bar(72, scheme.onSurface.withValues(alpha: 0.8)),
                        const Spacer(),
                        Icon(
                          Icons.more_vert_rounded,
                          size: 18,
                          color: scheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                      child: Column(
                        children: [
                          bubble(
                            outgoing: false,
                            width: 96,
                            color: scheme.surfaceContainerHighest,
                            ink: scheme.onSurface,
                          ),
                          const SizedBox(height: 8),
                          bubble(
                            outgoing: true,
                            width: 80,
                            color: scheme.primary,
                            ink: scheme.onPrimary,
                          ),
                          const Spacer(),
                          Row(
                            children: [
                              const _PreviewChip(selected: true),
                              const SizedBox(width: 6),
                              const _PreviewChip(selected: false),
                              const Spacer(),
                              // Mini FAB.
                              AnimatedContainer(
                                duration: duration,
                                curve: curve,
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: scheme.tertiaryContainer,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.music_note_rounded,
                                  size: 18,
                                  color: scheme.onTertiaryContainer,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PreviewChip extends StatelessWidget {
  final bool selected;

  const _PreviewChip({required this.selected});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: AppMotion.medium,
      curve: AppMotion.emphasized,
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: selected ? scheme.secondaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: selected ? Colors.transparent : scheme.outlineVariant,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (selected) ...[
            Icon(
              Icons.check_rounded,
              size: 14,
              color: scheme.onSecondaryContainer,
            ),
            const SizedBox(width: 4),
          ],
          Container(
            width: selected ? 30 : 38,
            height: 6,
            decoration: BoxDecoration(
              color: (selected
                      ? scheme.onSecondaryContainer
                      : scheme.onSurfaceVariant)
                  .withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ],
      ),
    );
  }
}

/// The three key tones (primary, secondary, tertiary) of a seed colour, in
/// the brightness currently on screen.
List<Color> _tonesFor(Color seed, Brightness brightness) {
  final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
  return [scheme.primary, scheme.secondary, scheme.tertiary];
}

/// Featured option for wallpaper / album-art colours.
class _DynamicAccentTile extends StatelessWidget {
  final bool selected;
  final VoidCallback onTap;

  const _DynamicAccentTile({required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final wallpaper = context.read<DynamicThemeCubit>().wallpaperSeed;
    // When dynamic is active the live scheme already is the dynamic one.
    final tones = selected
        ? [scheme.primary, scheme.secondary, scheme.tertiary]
        : _tonesFor(wallpaper ?? AppTheme.defaultSeed, scheme.brightness);

    return SpringPress(
      onTap: onTap,
      haptic: PressHaptic.selection,
      semanticLabel: 'Dynamic accent, from wallpaper and album art',
      selected: selected,
      builder: (context, press) {
        return Transform.scale(
          scale: 1 - 0.03 * press,
          child: AnimatedContainer(
            duration: AppMotion.medium,
            curve: AppMotion.emphasized,
            padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
            decoration: BoxDecoration(
              color: selected
                  ? scheme.primaryContainer
                  : scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(
                selected ? AppShapes.space16 : AppShapes.pill,
              ),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 44,
                  height: 44,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      _TriToneSwatch(tones: tones, size: 44, morph: 0),
                      Icon(
                        Icons.auto_awesome_rounded,
                        size: 20,
                        color: Colors.white,
                        shadows: const [
                          Shadow(color: Color(0x66000000), blurRadius: 6),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dynamic',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: selected
                              ? scheme.onPrimaryContainer
                              : scheme.onSurface,
                        ),
                      ),
                      Text(
                        'From your wallpaper and album art',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: selected
                              ? scheme.onPrimaryContainer.withValues(
                                  alpha: 0.8,
                                )
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                AnimatedSwitcher(
                  duration: AppMotion.quick,
                  transitionBuilder: (child, animation) =>
                      ScaleTransition(scale: animation, child: child),
                  child: selected
                      ? Icon(
                          Icons.check_circle_rounded,
                          key: const ValueKey('on'),
                          color: scheme.primary,
                        )
                      : const SizedBox(key: ValueKey('off'), width: 24),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// One row of fixed accent swatches, sized to fit the card width.
class _AccentSwatchRow extends StatelessWidget {
  final String selectedKey;
  final ValueChanged<String> onSelect;

  const _AccentSwatchRow({required this.selectedKey, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).colorScheme.brightness;
    final fixed = AppAccents.options.where((o) => !o.isDynamic).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 8.0;
        final size = ((constraints.maxWidth - gap * (fixed.length - 1)) /
                fixed.length)
            .clamp(34.0, 52.0);
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final option in fixed)
              _AccentSwatch(
                label: option.label,
                tones: _tonesFor(option.color!, brightness),
                size: size,
                selected: option.key == selectedKey,
                onTap: () => onSelect(option.key),
              ),
          ],
        );
      },
    );
  }
}

/// A three-tone swatch. When selected it morphs into a scalloped cookie with
/// an outline and a check mark.
class _AccentSwatch extends StatelessWidget {
  final String label;
  final List<Color> tones;
  final double size;
  final bool selected;
  final VoidCallback onTap;

  const _AccentSwatch({
    required this.label,
    required this.tones,
    required this.size,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SpringPress(
      onTap: onTap,
      haptic: PressHaptic.selection,
      semanticLabel: '$label accent',
      tooltip: label,
      selected: selected,
      builder: (context, press) {
        return Transform.scale(
          scale: 1 - 0.12 * press,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: selected ? 1 : 0),
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutBack,
            builder: (context, morph, _) {
              final m = morph.clamp(0.0, 1.2);
              return SizedBox(
                width: size,
                height: size,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Outline ring, grown in as the swatch is selected.
                    Opacity(
                      opacity: morph.clamp(0.0, 1.0),
                      child: DecoratedBox(
                        decoration: ShapeDecoration(
                          shape: ScallopBorder(
                            lobes: 8,
                            depth: 0.10 * m,
                            rotation: m * math.pi / 8,
                            side: BorderSide(
                              color: scheme.onSurface,
                              width: 2.5,
                            ),
                          ),
                        ),
                        child: SizedBox.square(dimension: size),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.all(5 * morph.clamp(0.0, 1.0)),
                      child: _TriToneSwatch(
                        tones: tones,
                        size: size,
                        morph: m,
                      ),
                    ),
                    Transform.scale(
                      scale: morph.clamp(0.0, 1.2),
                      child: Icon(
                        Icons.check_rounded,
                        size: size * 0.42,
                        color: Colors.white,
                        shadows: const [
                          Shadow(color: Color(0x66000000), blurRadius: 6),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

/// Circle split into primary (top half), secondary (bottom left) and
/// tertiary (bottom right). [morph] turns the circle into a cookie.
class _TriToneSwatch extends StatelessWidget {
  final List<Color> tones;
  final double size;
  final double morph;

  const _TriToneSwatch({
    required this.tones,
    required this.size,
    required this.morph,
  });

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: ShapeBorderClipper(
        shape: ScallopBorder(
          lobes: 8,
          depth: 0.10 * morph,
          rotation: morph * math.pi / 8,
        ),
      ),
      child: CustomPaint(
        size: Size.square(size),
        painter: _TriTonePainter(tones),
      ),
    );
  }
}

class _TriTonePainter extends CustomPainter {
  final List<Color> tones;

  const _TriTonePainter(this.tones);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint();
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h / 2), paint..color = tones[0]);
    canvas.drawRect(
      Rect.fromLTWH(0, h / 2, w / 2, h / 2),
      paint..color = tones[1],
    );
    canvas.drawRect(
      Rect.fromLTWH(w / 2, h / 2, w / 2, h / 2),
      paint..color = tones[2],
    );
  }

  @override
  bool shouldRepaint(_TriTonePainter oldDelegate) =>
      !listEquals(oldDelegate.tones, tones);
}
