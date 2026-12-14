import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_shapes.dart';
import 'spring_press.dart';

/// Material 3 Expressive pressable container with ink ripple, spring press scale,
/// single haptic feedback, merged semantics, and optional token-based card depth.
class ExpressivePressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final BorderRadius? borderRadius;
  final Color? color;
  final bool elevated;
  final EdgeInsetsGeometry? padding;
  final List<BoxShadow>? customShadows;
  final bool enableHaptics;
  final String? semanticLabel;

  const ExpressivePressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.borderRadius,
    this.color,
    this.elevated = false,
    this.padding,
    this.customShadows,
    this.enableHaptics = true,
    this.semanticLabel,
  });

  @override
  State<ExpressivePressable> createState() => _ExpressivePressableState();
}

class _ExpressivePressableState extends State<ExpressivePressable>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;

  /// 0 at rest, 1 pressed; rebounds slightly below 0 on release.
  late final AnimationController _press = AnimationController.unbounded(
    vsync: this,
    value: 0,
  );

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  bool get _interactive => widget.onTap != null || widget.onLongPress != null;

  void _setPressed(bool value) {
    if (!_interactive || _pressed == value) return;
    _pressed = value;
    final calm = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final spring = calm
        ? PressSprings.calm
        : (value ? PressSprings.press : PressSprings.release);
    _press.animateWith(
      SpringSimulation(spring, _press.value, value ? 1 : 0, _press.velocity),
    );
  }

  void _handleTap() {
    if (widget.onTap == null) return;
    if (widget.enableHaptics) {
      HapticFeedback.lightImpact();
    }
    widget.onTap!();
  }

  void _handleLongPress() {
    if (widget.onLongPress == null) return;
    if (widget.enableHaptics) {
      HapticFeedback.mediumImpact();
    }
    widget.onLongPress!();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = widget.borderRadius ?? BorderRadius.circular(AppShapes.row);

    final baseDecoration = AppDepth.cardDecoration(
      scheme,
      borderRadius: radius,
      color: widget.color,
      elevated: widget.elevated,
    );

    final decoration = widget.customShadows != null
        ? baseDecoration.copyWith(boxShadow: widget.customShadows)
        : baseDecoration;

    final content = widget.padding != null
        ? Padding(padding: widget.padding!, child: widget.child)
        : widget.child;

    return MergeSemantics(
      child: Semantics(
        label: widget.semanticLabel,
        button: _interactive,
        child: AnimatedBuilder(
          animation: _press,
          builder: (context, child) {
            final p = _press.value.clamp(0.0, 1.0);
            // The card sinks as it is pressed: smaller, with a tighter shadow.
            final shadows = decoration.boxShadow;
            return Transform.scale(
              scale: 1 - 0.035 * _press.value,
              child: DecoratedBox(
                decoration: shadows == null || shadows.isEmpty || p == 0
                    ? decoration
                    : decoration.copyWith(
                        boxShadow: [
                          for (final s in shadows) s.scale(1 - 0.6 * p),
                        ],
                      ),
                child: child,
              ),
            );
          },
          child: ClipRRect(
            borderRadius: radius,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: radius,
                onTap: widget.onTap != null ? _handleTap : null,
                onLongPress: widget.onLongPress != null
                    ? _handleLongPress
                    : null,
                onHighlightChanged: _setPressed,
                child: content,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
