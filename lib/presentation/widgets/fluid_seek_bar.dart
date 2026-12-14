import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../core/time_formatter.dart';
import 'expressive/spring_press.dart';

/// Material 3 Expressive seek bar: a rounded track split by a slim handle.
///
/// The handle glides continuously between position updates instead of
/// stepping, and the track thickens on a spring while it is held.
class FluidSeekBar extends StatefulWidget {
  final int positionMs;
  final int durationMs;
  final bool isPlaying;
  final double playbackSpeed;
  final ValueChanged<Duration> onSeek;
  final int? loopPointAMs;
  final int? loopPointBMs;
  final Widget? centerLabel;
  final bool showNegativeRemaining;

  const FluidSeekBar({
    super.key,
    required this.positionMs,
    required this.durationMs,
    required this.isPlaying,
    required this.onSeek,
    this.playbackSpeed = 1.0,
    this.loopPointAMs,
    this.loopPointBMs,
    this.centerLabel,
    this.showNegativeRemaining = false,
  });

  @override
  State<FluidSeekBar> createState() => _FluidSeekBarState();
}

class _FluidSeekBarState extends State<FluidSeekBar>
    with TickerProviderStateMixin {
  static const double _barHeight = 44;

  /// 0 at rest, 1 while held.
  late final AnimationController _grab = AnimationController.unbounded(
    vsync: this,
    value: 0,
  );

  /// Position shown by the handle, in milliseconds.
  late final ValueNotifier<double> _shownMs = ValueNotifier(
    widget.positionMs.toDouble(),
  );

  late final Ticker _ticker = createTicker(_onTick);
  Duration _elapsed = Duration.zero;
  double _anchorMs = 0;
  Duration _anchorAt = Duration.zero;

  bool _isDragging = false;
  double _dragRatio = 0;

  /// Target of a seek that the engine has not confirmed yet.
  int? _pendingSeekMs;
  DateTime? _pendingSeekSetAt;

  @override
  void initState() {
    super.initState();
    _anchorMs = widget.positionMs.toDouble();
    _syncTicker();
  }

  @override
  void didUpdateWidget(covariant FluidSeekBar oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.durationMs != oldWidget.durationMs) {
      _pendingSeekMs = null;
      _pendingSeekSetAt = null;
    }

    if (widget.positionMs != oldWidget.positionMs) {
      final pending = _pendingSeekMs;
      if (pending != null) {
        final expired =
            _pendingSeekSetAt != null &&
            DateTime.now().difference(_pendingSeekSetAt!) >
                const Duration(seconds: 2);
        final nearEnd =
            widget.durationMs > 0 && pending >= widget.durationMs - 1000;
        // Ignore stale ticks from before the seek landed, unless expired or near track end.
        if (!expired &&
            !nearEnd &&
            (widget.positionMs - pending).abs() > 1500) {
          return;
        }
        _pendingSeekMs = null;
        _pendingSeekSetAt = null;
      }
      final drift = widget.positionMs - _shownMs.value;
      // Small drift: ease toward the reported position so the handle never
      // visibly hops. Large drift is a real jump (seek, track change).
      _anchorMs = drift.abs() < 400
          ? _shownMs.value + drift * 0.35
          : widget.positionMs.toDouble();
      _anchorAt = _elapsed;
      if (!_ticker.isActive) _shownMs.value = _anchorMs;
    }

    if (widget.isPlaying != oldWidget.isPlaying ||
        widget.playbackSpeed != oldWidget.playbackSpeed) {
      _anchorMs = _shownMs.value;
      _anchorAt = _elapsed;
      _syncTicker();
    }
  }

  void _syncTicker() {
    final shouldRun = widget.isPlaying && !_isDragging;
    if (shouldRun && !_ticker.isActive) {
      _elapsed = Duration.zero;
      _anchorAt = Duration.zero;
      _anchorMs = _shownMs.value;
      _ticker.start();
    } else if (!shouldRun && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _onTick(Duration elapsed) {
    _elapsed = elapsed;
    final sinceAnchorMs = (elapsed - _anchorAt).inMicroseconds / 1000.0;
    // Predict at most a short way past the last report, in case updates stop.
    final predicted =
        _anchorMs + math.min(sinceAnchorMs, 1500) * widget.playbackSpeed;
    final max = widget.durationMs > 0
        ? widget.durationMs.toDouble()
        : predicted;
    _shownMs.value = predicted.clamp(0.0, max);
  }

  void _setGrab(bool held) {
    final calm = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final spring = calm
        ? PressSprings.calm
        : (held ? PressSprings.press : PressSprings.release);
    _grab.animateWith(
      SpringSimulation(spring, _grab.value, held ? 1 : 0, _grab.velocity),
    );
  }

  double _ratioAt(double dx, double width) =>
      width <= 0 ? 0 : (dx / width).clamp(0.0, 1.0);

  void _startDrag(double dx, double width) {
    if (!_isDragging) HapticFeedback.selectionClick();
    setState(() {
      _isDragging = true;
      _dragRatio = _ratioAt(dx, width);
    });
    _setGrab(true);
    _syncTicker();
  }

  void _commit() {
    if (!_isDragging) return;
    final target = (_dragRatio * widget.durationMs).round();
    HapticFeedback.selectionClick();
    _pendingSeekMs = target;
    _pendingSeekSetAt = DateTime.now();
    _shownMs.value = target.toDouble();
    _anchorMs = target.toDouble();
    setState(() => _isDragging = false);
    _setGrab(false);
    _syncTicker();
    widget.onSeek(Duration(milliseconds: target));
  }

  void _cancel() {
    if (!_isDragging) return;
    setState(() => _isDragging = false);
    _setGrab(false);
    _syncTicker();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _grab.dispose();
    _shownMs.dispose();
    super.dispose();
  }

  double? _loopRatio(int? ms) => (ms != null && widget.durationMs > 0)
      ? (ms / widget.durationMs).clamp(0.0, 1.0)
      : null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final labelMs = _isDragging
        ? (_dragRatio * widget.durationMs).round()
        : widget.positionMs;
    final timeStyle = theme.textTheme.bodySmall?.copyWith(
      color: colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w600,
      fontSize: 12,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          slider: true,
          label: 'Playback position',
          value: TimeFormatter.formatMs(labelMs),
          increasedValue: TimeFormatter.formatMs(
            (labelMs + 10000).clamp(0, widget.durationMs),
          ),
          decreasedValue: TimeFormatter.formatMs(
            (labelMs - 10000).clamp(0, widget.durationMs),
          ),
          onIncrease: widget.durationMs > 0
              ? () => widget.onSeek(
                  Duration(
                    milliseconds: (labelMs + 10000).clamp(0, widget.durationMs),
                  ),
                )
              : null,
          onDecrease: widget.durationMs > 0
              ? () => widget.onSeek(
                  Duration(
                    milliseconds: (labelMs - 10000).clamp(0, widget.durationMs),
                  ),
                )
              : null,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: (d) =>
                    _startDrag(d.localPosition.dx, width),
                onHorizontalDragUpdate: (d) => setState(
                  () => _dragRatio = _ratioAt(d.localPosition.dx, width),
                ),
                onHorizontalDragEnd: (_) => _commit(),
                onHorizontalDragCancel: _cancel,
                onTapDown: (d) => _startDrag(d.localPosition.dx, width),
                onTapUp: (_) => _commit(),
                // A tap that turns into a drag is cancelled first; the drag
                // start that follows picks the handle up again.
                onTapCancel: _cancel,
                child: SizedBox(
                  height: _barHeight,
                  width: width,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: RepaintBoundary(
                          child: CustomPaint(
                            painter: _FluidSeekPainter(
                              shownMs: _shownMs,
                              grab: _grab,
                              durationMs: widget.durationMs,
                              dragRatio: _isDragging ? _dragRatio : null,
                              ratioA: _loopRatio(widget.loopPointAMs),
                              ratioB: _loopRatio(widget.loopPointBMs),
                              active: colorScheme.primary,
                              inactive: colorScheme.primary.withValues(
                                alpha: 0.18,
                              ),
                              marker: colorScheme.tertiary,
                            ),
                          ),
                        ),
                      ),
                      if (_isDragging)
                        Positioned(
                          left: (width * _dragRatio - 30).clamp(
                            0.0,
                            math.max(0.0, width - 60),
                          ),
                          top: -30,
                          child: Container(
                            width: 60,
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            decoration: BoxDecoration(
                              color: colorScheme.inverseSurface,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              TimeFormatter.formatMs(labelMs),
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: colorScheme.onInverseSurface,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(TimeFormatter.formatMs(labelMs), style: timeStyle),
              if (widget.loopPointAMs != null || widget.loopPointBMs != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.tertiaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Loop ${widget.loopPointAMs != null ? TimeFormatter.formatMs(widget.loopPointAMs!) : '0:00'} – ${widget.loopPointBMs != null ? TimeFormatter.formatMs(widget.loopPointBMs!) : 'end'}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onTertiaryContainer,
                    ),
                  ),
                )
              else if (widget.centerLabel != null)
                widget.centerLabel!,
              Text(
                widget.showNegativeRemaining
                    ? '-${TimeFormatter.formatMs(math.max(0, widget.durationMs - labelMs))}'
                    : TimeFormatter.formatMs(widget.durationMs),
                style: timeStyle,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FluidSeekPainter extends CustomPainter {
  final ValueNotifier<double> shownMs;
  final Animation<double> grab;
  final int durationMs;
  final double? dragRatio;
  final double? ratioA;
  final double? ratioB;
  final Color active;
  final Color inactive;
  final Color marker;

  _FluidSeekPainter({
    required this.shownMs,
    required this.grab,
    required this.durationMs,
    required this.dragRatio,
    required this.ratioA,
    required this.ratioB,
    required this.active,
    required this.inactive,
    required this.marker,
  }) : super(repaint: Listenable.merge([shownMs, grab]));

  @override
  void paint(Canvas canvas, Size size) {
    final g = grab.value;
    final held = g.clamp(0.0, 1.0);
    final ratio =
        dragRatio ??
        (durationMs > 0 ? (shownMs.value / durationMs).clamp(0.0, 1.0) : 0.0);

    final cy = size.height / 2;
    final trackH = lerpDouble(8, 16, g)!.clamp(6.0, 20.0);
    final handleW = lerpDouble(4, 3, held)!;
    final handleH = lerpDouble(24, 36, g)!.clamp(20.0, 40.0);
    const gap = 5.0;

    final x = (size.width * ratio).clamp(handleW / 2, size.width - handleW / 2);
    final outer = Radius.circular(trackH / 2);
    const inner = Radius.circular(2);

    final activeEnd = x - handleW / 2 - gap;
    if (activeEnd > 0) {
      canvas.drawRRect(
        RRect.fromLTRBAndCorners(
          0,
          cy - trackH / 2,
          activeEnd,
          cy + trackH / 2,
          topLeft: outer,
          bottomLeft: outer,
          topRight: inner,
          bottomRight: inner,
        ),
        Paint()..color = active,
      );
    }

    final inactiveStart = x + handleW / 2 + gap;
    if (inactiveStart < size.width) {
      canvas.drawRRect(
        RRect.fromLTRBAndCorners(
          inactiveStart,
          cy - trackH / 2,
          size.width,
          cy + trackH / 2,
          topLeft: inner,
          bottomLeft: inner,
          topRight: outer,
          bottomRight: outer,
        ),
        Paint()..color = inactive,
      );
      // End stop.
      if (size.width - inactiveStart > trackH) {
        canvas.drawCircle(
          Offset(size.width - trackH / 2, cy),
          2,
          Paint()..color = active,
        );
      }
    }

    for (final r in [ratioA, ratioB]) {
      if (r == null) continue;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(size.width * r, cy),
            width: 3,
            height: trackH + 10,
          ),
          const Radius.circular(1.5),
        ),
        Paint()..color = marker,
      );
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(x, cy), width: handleW, height: handleH),
        Radius.circular(handleW / 2),
      ),
      Paint()..color = active,
    );
  }

  @override
  bool shouldRepaint(covariant _FluidSeekPainter old) =>
      old.durationMs != durationMs ||
      old.dragRatio != dragRatio ||
      old.ratioA != ratioA ||
      old.ratioB != ratioB ||
      old.active != active ||
      old.inactive != inactive ||
      old.marker != marker;
}
