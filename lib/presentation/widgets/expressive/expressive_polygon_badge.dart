import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Expressive rounded-polygon / squircle badge for hero icons and status markers.
class ExpressivePolygonBadge extends StatelessWidget {
  final IconData icon;
  final double size;
  final double iconSize;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final int sides;

  const ExpressivePolygonBadge({
    super.key,
    required this.icon,
    this.size = 48,
    this.iconSize = 24,
    this.backgroundColor,
    this.foregroundColor,
    this.sides = 8,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = backgroundColor ?? scheme.primaryContainer;
    final fg =
        foregroundColor ??
        (backgroundColor != null
            ? AppColors.onColorFor(bg)
            : scheme.onPrimaryContainer);

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RoundedPolygonPainter(color: bg, sides: sides),
        child: Center(
          child: Icon(icon, size: iconSize, color: fg),
        ),
      ),
    );
  }
}

class _RoundedPolygonPainter extends CustomPainter {
  final Color color;
  final int sides;

  const _RoundedPolygonPainter({required this.color, required this.sides});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;
    final path = Path();

    final count = math.max(5, sides);
    final points = <Offset>[];
    for (int i = 0; i < count; i++) {
      final angle = (2 * math.pi * i / count) - math.pi / 2;
      points.add(
        Offset(
          center.dx + radius * math.cos(angle),
          center.dy + radius * math.sin(angle),
        ),
      );
    }

    // Smooth quadratic bezier corners between midpoints
    final startMid = Offset(
      (points.last.dx + points.first.dx) / 2,
      (points.last.dy + points.first.dy) / 2,
    );
    path.moveTo(startMid.dx, startMid.dy);
    for (int i = 0; i < count; i++) {
      final p0 = points[i];
      final p1 = points[(i + 1) % count];
      final mid = Offset((p0.dx + p1.dx) / 2, (p0.dy + p1.dy) / 2);
      path.quadraticBezierTo(p0.dx, p0.dy, mid.dx, mid.dy);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _RoundedPolygonPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.sides != sides;
  }
}
