import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_motion.dart';
import 'expressive/spring_press.dart';

/// Material 3 Expressive icon control.
///
/// On press it gives way on a spring, its corners tighten from a full pill
/// towards a squircle, and it rebounds on release. It can also be squeezed by
/// a neighbouring control ([neighborPress]) so a group moves together.
class BouncyControlPill extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final double? width;
  final double? height;
  final Color? color;
  final Color? iconColor;
  final String? tooltip;
  final bool isSelected;
  final bool isStadium;
  final bool showIndicatorDot;

  /// Subtle rotation in radians at full press.
  final double tiltAngle;

  /// Short text shown under the icon (e.g. the current playback speed).
  final String? badgeLabel;

  /// Press amount of an adjacent control; this one narrows as it grows.
  final ValueListenable<double>? neighborPress;

  /// Side that stays fixed while squeezed by [neighborPress].
  final Alignment squeezeAlignment;

  const BouncyControlPill({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 48.0,
    this.width,
    this.height,
    this.color,
    this.iconColor,
    this.tooltip,
    this.isSelected = false,
    this.isStadium = false,
    this.showIndicatorDot = false,
    this.tiltAngle = 0.0,
    this.badgeLabel,
    this.neighborPress,
    this.squeezeAlignment = Alignment.center,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final effectiveWidth = width ?? (isStadium ? size * 1.25 : size);
    final effectiveHeight = height ?? size;

    final restBg =
        color ??
        (isSelected
            ? colorScheme.secondaryContainer
            : colorScheme.surfaceContainerHigh);
    final pressedBg = isSelected
        ? colorScheme.primaryContainer
        : colorScheme.surfaceContainerHighest;
    final effectiveIconColor =
        iconColor ??
        (isSelected
            ? colorScheme.onSecondaryContainer
            : colorScheme.onSurfaceVariant);

    Widget pill = SpringPress(
      onTap: onTap,
      tooltip: tooltip,
      selected: isSelected ? true : null,
      builder: (context, press) {
        final p = press.clamp(0.0, 1.0);
        final radius = lerpDouble(
          effectiveHeight / 2,
          effectiveHeight * 0.30,
          p,
        )!;
        return Transform.rotate(
          angle: tiltAngle * press,
          child: Transform.scale(
            scale: 1 - 0.10 * press,
            child: Container(
              width: effectiveWidth,
              height: effectiveHeight,
              decoration: BoxDecoration(
                color: color ?? Color.lerp(restBg, pressedBg, p),
                borderRadius: BorderRadius.circular(radius),
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedSwitcher(
                      duration: AppMotion.quick,
                      switchInCurve: Curves.easeOutBack,
                      transitionBuilder: (child, animation) => ScaleTransition(
                        scale: animation,
                        child: FadeTransition(opacity: animation, child: child),
                      ),
                      child: Icon(
                        icon,
                        key: ValueKey('${icon.codePoint}_$isSelected'),
                        size: (effectiveHeight * 0.48).clamp(20.0, 32.0),
                        color: effectiveIconColor,
                      ),
                    ),
                    if (!showIndicatorDot)
                      AnimatedSize(
                        duration: AppMotion.quick,
                        curve: AppMotion.emphasized,
                        child: AnimatedSwitcher(
                          duration: AppMotion.quick,
                          switchInCurve: AppMotion.emphasized,
                          switchOutCurve: AppMotion.standard,
                          transitionBuilder: (child, anim) => FadeTransition(
                            opacity: anim,
                            child: ScaleTransition(
                              scale: Tween(begin: 0.85, end: 1.0).animate(anim),
                              child: child,
                            ),
                          ),
                          child: badgeLabel != null
                              ? Text(
                                  badgeLabel!,
                                  key: ValueKey(badgeLabel),
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(
                                        fontSize: 9,
                                        height: 1.1,
                                        color: effectiveIconColor,
                                      ),
                                )
                              : const SizedBox.shrink(),
                        ),
                      )
                    else if (showIndicatorDot)
                      AnimatedContainer(
                        duration: AppMotion.quick,
                        curve: AppMotion.emphasized,
                        margin: EdgeInsets.only(top: isSelected ? 2 : 0),
                        width: isSelected ? 4 : 0,
                        height: isSelected ? 4 : 0,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: colorScheme.primary,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );

    final neighbor = neighborPress;
    if (neighbor != null) {
      pill = ValueListenableBuilder<double>(
        valueListenable: neighbor,
        builder: (context, n, child) => Transform(
          alignment: squeezeAlignment,
          transform: Matrix4.diagonal3Values(1 - 0.12 * n, 1, 1),
          child: child,
        ),
        child: pill,
      );
    }

    return pill;
  }
}
