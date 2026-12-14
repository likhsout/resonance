import 'package:flutter/material.dart';

import '../../../core/theme/app_motion.dart';

/// Staggered Material 3 Expressive entrance animation (fade + 12dp upward rise).
///
/// Uses a single [AnimationController] with an [Interval] rather than
/// `Future.delayed`, so widget tests (`pumpAndSettle`) finish cleanly and
/// system reduce-motion (`disableAnimations`) is respected automatically.
class ExpressiveEntrance extends StatefulWidget {
  final Widget child;
  final int index;
  final int maxStaggerIndex;
  final Duration staggerStep;
  final Duration duration;
  final double offsetY;

  const ExpressiveEntrance({
    super.key,
    required this.child,
    this.index = 0,
    this.maxStaggerIndex = 8,
    this.staggerStep = const Duration(milliseconds: 30),
    this.duration = AppMotion.medium,
    this.offsetY = 12.0,
  });

  @override
  State<ExpressiveEntrance> createState() => _ExpressiveEntranceState();
}

class _ExpressiveEntranceState extends State<ExpressiveEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _opacity;
  late Animation<Offset> _slide;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    final clampedIndex = widget.index.clamp(0, widget.maxStaggerIndex);
    final delayMs = clampedIndex * widget.staggerStep.inMilliseconds;
    final totalMs = widget.duration.inMilliseconds + delayMs;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: totalMs),
    );
    final start = totalMs > 0 ? (delayMs / totalMs).clamp(0.0, 0.85) : 0.0;
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Interval(start, 1.0, curve: AppMotion.emphasized),
    );
    _opacity = curved;
    _slide = Tween<Offset>(
      begin: Offset(0, widget.offsetY),
      end: Offset.zero,
    ).animate(curved);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _controller.value = 1.0;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Opacity(
          opacity: _opacity.value,
          child: Transform.translate(offset: _slide.value, child: child),
        );
      },
      child: widget.child,
    );
  }
}
