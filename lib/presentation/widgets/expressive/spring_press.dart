import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

enum PressHaptic { none, selection, light, medium }

/// Shared spring physics for every pressable control in the app, so a tap
/// feels the same on the player, the mini player and in lists.
abstract final class PressSprings {
  /// Fast, lightly damped: the control gives way under the finger.
  static const SpringDescription press = SpringDescription(
    mass: 1,
    stiffness: 900,
    damping: 42,
  );

  /// Softer and under-damped: the control bounces back past rest once.
  static const SpringDescription release = SpringDescription(
    mass: 1,
    stiffness: 420,
    damping: 15,
  );

  /// Critically damped variant used when the system asks for reduced motion.
  static const SpringDescription calm = SpringDescription(
    mass: 1,
    stiffness: 700,
    damping: 53,
  );
}

/// Drives a spring "press amount" for its child: 0 at rest, 1 fully pressed,
/// briefly below 0 while it rebounds after release.
///
/// The builder decides what the press amount means (scale, corner radius,
/// colour), so each control can morph in its own way on shared physics.
class SpringPress extends StatefulWidget {
  final Widget Function(BuildContext context, double press) builder;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final PressHaptic haptic;
  final String? semanticLabel;
  final String? tooltip;
  final bool? selected;

  /// Mirrors the press amount so neighbouring controls can react to it.
  final ValueNotifier<double>? pressNotifier;

  const SpringPress({
    super.key,
    required this.builder,
    this.onTap,
    this.onLongPress,
    this.haptic = PressHaptic.light,
    this.semanticLabel,
    this.tooltip,
    this.selected,
    this.pressNotifier,
  });

  @override
  State<SpringPress> createState() => _SpringPressState();
}

class _SpringPressState extends State<SpringPress>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController.unbounded(
    vsync: this,
    value: 0,
  )..addListener(_mirror);

  bool get _enabled => widget.onTap != null || widget.onLongPress != null;

  bool get _reduceMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  void _mirror() => widget.pressNotifier?.value = _controller.value;

  void _down() {
    if (!_enabled) return;
    switch (widget.haptic) {
      case PressHaptic.none:
        break;
      case PressHaptic.selection:
        HapticFeedback.selectionClick();
      case PressHaptic.light:
        HapticFeedback.lightImpact();
      case PressHaptic.medium:
        HapticFeedback.mediumImpact();
    }
    _controller.animateWith(
      SpringSimulation(
        _reduceMotion ? PressSprings.calm : PressSprings.press,
        _controller.value,
        1,
        _controller.velocity,
      ),
    );
  }

  void _up() {
    if (!_enabled) return;
    // A quick tap lifts before the press has travelled far. Carry it a little
    // further inward first, so even the shortest tap visibly gives way.
    final shallow = _controller.value < 0.6;
    final velocity = shallow ? 9.0 : _controller.velocity;
    _controller.animateWith(
      SpringSimulation(
        _reduceMotion ? PressSprings.calm : PressSprings.release,
        _controller.value,
        0,
        _reduceMotion ? 0 : velocity,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget child = AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => widget.builder(context, _controller.value),
    );

    if (widget.tooltip != null) {
      child = Tooltip(message: widget.tooltip!, child: child);
    }

    return Semantics(
      button: true,
      enabled: _enabled,
      selected: widget.selected,
      label: widget.semanticLabel ?? widget.tooltip,
      excludeSemantics: widget.semanticLabel != null || widget.tooltip != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _down(),
        onTapUp: (_) => _up(),
        onTapCancel: _up,
        onTap: widget.onTap,
        onLongPress: widget.onLongPress == null
            ? null
            : () {
                HapticFeedback.mediumImpact();
                widget.onLongPress!();
              },
        child: child,
      ),
    );
  }
}
