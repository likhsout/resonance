import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// Material 3 Expressive "cookie" shape: a circle whose edge waves in and out
/// [lobes] times.
///
/// [depth] is how far each dip cuts in, as a fraction of the radius: 0 is a
/// plain circle. Because it lerps, an [AnimatedContainer] or
/// [TweenAnimationBuilder] can morph smoothly between a circle and a cookie.
class ScallopBorder extends OutlinedBorder {
  final int lobes;
  final double depth;

  /// Rotation of the lobes, in radians.
  final double rotation;

  const ScallopBorder({
    this.lobes = 8,
    this.depth = 0.10,
    this.rotation = 0,
    super.side,
  });

  Path _path(Rect rect) {
    final center = rect.center;
    final radius = rect.shortestSide / 2;
    final path = Path();
    const samples = 144;
    for (var i = 0; i <= samples; i++) {
      final theta = (i / samples) * 2 * math.pi;
      // Wave between the full radius and radius * (1 - depth).
      final wave = 0.5 - 0.5 * math.cos(lobes * (theta + rotation));
      final r = radius * (1 - depth * wave);
      final point = Offset(
        center.dx + r * math.cos(theta),
        center.dy + r * math.sin(theta),
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _path(rect.deflate(side.strokeInset));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none || side.width == 0) return;
    canvas.drawPath(
      _path(rect.deflate(side.strokeInset / 2)),
      side.toPaint(),
    );
  }

  @override
  ScallopBorder copyWith({
    BorderSide? side,
    int? lobes,
    double? depth,
    double? rotation,
  }) {
    return ScallopBorder(
      lobes: lobes ?? this.lobes,
      depth: depth ?? this.depth,
      rotation: rotation ?? this.rotation,
      side: side ?? this.side,
    );
  }

  @override
  ShapeBorder scale(double t) => copyWith(side: side.scale(t));

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) {
    if (a is ScallopBorder && a.lobes == lobes) {
      return ScallopBorder(
        lobes: lobes,
        depth: lerpDouble(a.depth, depth, t)!,
        rotation: lerpDouble(a.rotation, rotation, t)!,
        side: BorderSide.lerp(a.side, side, t),
      );
    }
    return super.lerpFrom(a, t);
  }

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) {
    if (b is ScallopBorder && b.lobes == lobes) {
      return ScallopBorder(
        lobes: lobes,
        depth: lerpDouble(depth, b.depth, t)!,
        rotation: lerpDouble(rotation, b.rotation, t)!,
        side: BorderSide.lerp(side, b.side, t),
      );
    }
    return super.lerpTo(b, t);
  }

  @override
  bool operator ==(Object other) =>
      other is ScallopBorder &&
      other.lobes == lobes &&
      other.depth == depth &&
      other.rotation == rotation &&
      other.side == side;

  @override
  int get hashCode => Object.hash(lobes, depth, rotation, side);
}
