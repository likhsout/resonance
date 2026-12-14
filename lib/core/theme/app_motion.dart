import 'package:flutter/widgets.dart';

/// Material 3 Expressive motion curves, springs, and durations.
abstract final class AppMotion {
  // Curves
  static const Curve standard = Cubic(0.4, 0.0, 0.2, 1.0);
  static const Curve emphasized = Cubic(0.2, 0.0, 0.0, 1.0);
  static const Curve emphasizedDecelerate = Cubic(0.05, 0.7, 0.1, 1.0);
  static const Curve emphasizedAccelerate = Cubic(0.3, 0.0, 0.8, 0.15);

  // No-bounce physical spring
  static const SpringDescription spring = SpringDescription(
    mass: 1.0,
    stiffness: 200.0,
    damping: 28.0,
  );

  // Durations
  static const Duration press = Duration(milliseconds: 120);
  static const Duration quick = Duration(milliseconds: 180);
  static const Duration medium = Duration(milliseconds: 280);
  static const Duration chart = Duration(milliseconds: 650);

  // Press scale
  static const double pressScale = 0.985;
}
