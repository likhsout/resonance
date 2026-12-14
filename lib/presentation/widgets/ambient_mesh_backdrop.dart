import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/dynamic_theme_cubit.dart';
import '../../core/theme/app_theme.dart';

/// Dynamic ambient artwork mesh backdrop.
///
/// Draws a multi-stop radial aurora/mesh gradient derived from the active
/// track's album art palette, overlaid with a scrim vignette to maintain
/// crystalline contrast for typography and playback controls without expensive
/// full-screen BackdropFilter blur passes.
class AmbientMeshBackdrop extends StatelessWidget {
  final Widget child;

  const AmbientMeshBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return BlocBuilder<DynamicThemeCubit, DynamicThemeState>(
      buildWhen: (prev, curr) =>
          prev.artworkColor != curr.artworkColor ||
          prev.artworkSecondaryColor != curr.artworkSecondaryColor ||
          prev.seedColor != curr.seedColor ||
          prev.secondaryColor != curr.secondaryColor,
      builder: (context, themeState) {
        // The cover's own colours, whatever accent is chosen.
        final primaryColor = themeState.artworkColor ?? themeState.seedColor;
        final secondaryColor =
            themeState.artworkSecondaryColor ??
            themeState.secondaryColor ??
            HSLColor.fromColor(primaryColor)
                .withHue((HSLColor.fromColor(primaryColor).hue + 45) % 360)
                .toColor();

        final baseBgColor = scheme.surface;
        final scrimBase = scheme.surface;

        return Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(color: baseBgColor),
                    TweenAnimationBuilder<Color?>(
                      tween: ColorTween(begin: primaryColor, end: primaryColor),
                      duration: AppMotion.chart,
                      curve: AppMotion.emphasized,
                      builder: (context, animatedPrimary, _) {
                        return TweenAnimationBuilder<Color?>(
                          tween: ColorTween(
                            begin: secondaryColor,
                            end: secondaryColor,
                          ),
                          duration: AppMotion.chart,
                          curve: AppMotion.emphasized,
                          builder: (context, animatedSecondary, _) {
                            final c1 = (animatedPrimary ?? primaryColor)
                                .withValues(alpha: isDark ? 0.42 : 0.30);
                            final c2 = (animatedSecondary ?? secondaryColor)
                                .withValues(alpha: isDark ? 0.34 : 0.22);

                            return CustomPaint(
                              painter: _MeshBackdropPainter(
                                color1: c1,
                                color2: c2,
                                isDark: isDark,
                              ),
                            );
                          },
                        );
                      },
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            scrimBase.withValues(alpha: isDark ? 0.35 : 0.40),
                            scrimBase.withValues(alpha: isDark ? 0.15 : 0.10),
                            scrimBase.withValues(alpha: isDark ? 0.55 : 0.45),
                            scrimBase.withValues(alpha: isDark ? 0.88 : 0.82),
                          ],
                          stops: const [0.0, 0.30, 0.70, 1.0],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            child,
          ],
        );
      },
    );
  }
}

class _MeshBackdropPainter extends CustomPainter {
  final Color color1;
  final Color color2;
  final bool isDark;

  const _MeshBackdropPainter({
    required this.color1,
    required this.color2,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final rect = Rect.fromLTWH(0, 0, size.width, size.height);

    final paint1 = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.6, -0.5),
        radius: 1.05,
        colors: [color1, color1.withValues(alpha: 0.0)],
      ).createShader(rect);
    canvas.drawRect(rect, paint1);

    final paint2 = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.7, 0.4),
        radius: 0.95,
        colors: [color2, color2.withValues(alpha: 0.0)],
      ).createShader(rect);
    canvas.drawRect(rect, paint2);

    final paint3 = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.0, -0.1),
        radius: 0.75,
        colors: [
          color1.withValues(alpha: color1.a * 0.6),
          color1.withValues(alpha: 0.0),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, paint3);

    // Low, wide glow under the controls so the lower half has depth too.
    final paint4 = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.3, 0.95),
        radius: 1.0,
        colors: [
          color2.withValues(alpha: color2.a * 0.7),
          color2.withValues(alpha: 0.0),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, paint4);
  }

  @override
  bool shouldRepaint(covariant _MeshBackdropPainter oldDelegate) {
    return oldDelegate.color1 != color1 ||
        oldDelegate.color2 != color2 ||
        oldDelegate.isDark != isDark;
  }
}
