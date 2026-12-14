import 'package:flutter/animation.dart';

import 'theme/app_motion.dart' as theme_motion;

/// Compatibility wrapper delegating to [theme_motion.AppMotion].
class AppMotion {
  const AppMotion._();

  static const Duration quick = theme_motion.AppMotion.quick;
  static const Duration medium = theme_motion.AppMotion.medium;
  static const Duration emphasized = theme_motion.AppMotion.chart;

  static const Curve expressiveSpring = theme_motion.AppMotion.emphasized;
  static const Curve emphasizedDecelerate =
      theme_motion.AppMotion.emphasizedDecelerate;
  static const Curve emphasizedAccelerate =
      theme_motion.AppMotion.emphasizedAccelerate;
}
