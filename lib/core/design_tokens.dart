import 'package:flutter/material.dart';

import 'theme/app_motion.dart';
import 'theme/app_shapes.dart';

/// Compatibility wrapper delegating to [AppShapes] and [AppMotion].
abstract final class DesignTokens {
  // Spacing
  static const double space4 = AppShapes.space4;
  static const double space8 = AppShapes.space8;
  static const double space12 = AppShapes.space12;
  static const double space16 = AppShapes.space16;
  static const double space24 = AppShapes.space24;
  static const double space32 = AppShapes.space32;

  // Radii
  static const double radiusListArtwork = AppShapes.artwork;
  static const double radiusCard = AppShapes.hero;
  static const double radiusGroupedOuter = AppShapes.groupedOuter;
  static const double radiusGroupedInner = AppShapes.groupedInner;
  static const double radiusSheetTop = AppShapes.sheetTop;
  static const double radiusFullArtwork = AppShapes.fullArtwork;
  static const double radiusMiniPlayer = AppShapes.miniPlayer;
  static const double radiusPill = AppShapes.pill;
  static const double radiusBadge = AppShapes.badge;

  // Mini Player Dimensions
  static const double miniPlayerHeight = AppShapes.miniPlayerHeight;
  static const double miniPlayerMarginHorizontal =
      AppShapes.miniPlayerMarginHorizontal;
  static const double miniPlayerMarginBottom = AppShapes.miniPlayerMarginBottom;
  static const double miniPlayerArtworkSize = AppShapes.miniPlayerArtworkSize;

  // Frosted Glass Blur Strengths
  static const double blurFrostedGlass = AppShapes.blurFrostedGlass;
  static const double blurAmbientBackdrop = AppShapes.blurAmbientBackdrop;

  // Touch Target
  static const double minTouchTarget = AppShapes.minTouchTarget;

  // Durations
  static const Duration durationQuick = AppMotion.quick;
  static const Duration durationStandard = AppMotion.medium;
  static const Duration durationEmphasized = AppMotion.chart;

  // Motion physics
  static const SpringDescription spring = AppMotion.spring;
  static const Curve curveEmphasized = AppMotion.emphasized;
  static const Curve curveStandard = AppMotion.standard;
}
