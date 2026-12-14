import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../core/theme/app_motion.dart';
import 'expressive/spring_press.dart';

/// Material 3 Expressive play / pause button.
///
/// A circle while paused and a wider squircle while playing; the shape change
/// and the press both run on springs, and the glyph swaps with a small turn.
class ExpressivePlayPauseButton extends StatelessWidget {
  final bool isPlaying;
  final VoidCallback onTap;
  final double size;
  final Color? backgroundColor;
  final Color? iconColor;

  /// Mirrors the press amount so neighbouring controls can make room.
  final ValueNotifier<double>? pressNotifier;

  const ExpressivePlayPauseButton({
    super.key,
    required this.isPlaying,
    required this.onTap,
    this.size = 72.0,
    this.backgroundColor,
    this.iconColor,
    this.pressNotifier,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg = backgroundColor ?? theme.colorScheme.primary;
    final fg = iconColor ?? theme.colorScheme.onPrimary;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return TweenAnimationBuilder<double>(
      tween: Tween(end: isPlaying ? 1.0 : 0.0),
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 420),
      curve: Curves.easeOutBack,
      builder: (context, morph, _) {
        return SpringPress(
          onTap: onTap,
          haptic: PressHaptic.medium,
          pressNotifier: pressNotifier,
          semanticLabel: isPlaying ? 'Pause' : 'Play',
          builder: (context, press) {
            final p = press.clamp(0.0, 1.0);
            final width = size * (1 + 0.12 * morph) * (1 + 0.06 * press);
            final height = size * (1 - 0.08 * press);
            final restRadius = lerpDouble(size / 2, size * 0.30, morph)!;
            final radius = lerpDouble(restRadius, size * 0.24, p)!;

            return SizedBox(
              // Fixed footprint: the button stretches inside it, so the row
              // around it never reflows while it morphs.
              width: size * 1.20,
              height: size,
              child: Center(
                child: Container(
                  width: width,
                  height: height,
                  decoration: BoxDecoration(
                    color: Color.lerp(
                      bg,
                      Color.alphaBlend(fg.withValues(alpha: 0.08), bg),
                      p,
                    ),
                    borderRadius: BorderRadius.circular(radius),
                  ),
                  child: AnimatedSwitcher(
                    duration: reduceMotion ? Duration.zero : AppMotion.medium,
                    switchInCurve: Curves.easeOutBack,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, animation) => RotationTransition(
                      turns: Tween(begin: 0.75, end: 1.0).animate(animation),
                      child: ScaleTransition(
                        scale: animation,
                        child: FadeTransition(opacity: animation, child: child),
                      ),
                    ),
                    child: Icon(
                      isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      key: ValueKey(isPlaying),
                      color: fg,
                      size: size * 0.52,
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
