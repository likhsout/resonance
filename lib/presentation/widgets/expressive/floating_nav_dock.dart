import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_shapes.dart';

/// Destination descriptor for [FloatingNavDock].
class FloatingNavDestination {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  const FloatingNavDestination({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });
}

/// Floating Material 3 Expressive pill navigation dock with stronger dock shadow,
/// a single sliding active indicator pill, and single haptic per selection.
class FloatingNavDock extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<FloatingNavDestination> destinations;

  const FloatingNavDock({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.destinations,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final count = destinations.length;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppShapes.navDockMarginHorizontal,
        0,
        AppShapes.navDockMarginHorizontal,
        AppShapes.navDockMarginBottom + bottomPadding,
      ),
      child: Container(
        height: AppShapes.navDockHeight,
        decoration: BoxDecoration(
          color: AppColors.cardColor(scheme),
          borderRadius: BorderRadius.circular(AppShapes.pill),
          border: Border.all(
            color: AppDepth.cardBorderColor(scheme.brightness),
            width: 1,
          ),
          boxShadow: AppDepth.dockShadow(scheme.brightness),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Material(
          type: MaterialType.transparency,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final itemWidth = count > 0 ? constraints.maxWidth / count : 0.0;
              final alignX = count > 1
                  ? -1.0 + (2.0 * selectedIndex / (count - 1))
                  : 0.0;

              return Stack(
                children: [
                  // Single sliding active pill indicator
                  if (count > 0)
                    AnimatedAlign(
                      duration: AppMotion.medium,
                      curve: AppMotion.emphasized,
                      alignment: Alignment(alignX, 0),
                      child: Container(
                        width: itemWidth,
                        height: constraints.maxHeight,
                        decoration: BoxDecoration(
                          color: scheme.secondaryContainer,
                          borderRadius: BorderRadius.circular(AppShapes.pill),
                        ),
                      ),
                    ),

                  Row(
                    children: List.generate(count, (index) {
                      final dest = destinations[index];
                      final selected = index == selectedIndex;

                      return Expanded(
                        child: Semantics(
                          selected: selected,
                          button: true,
                          label: dest.label,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(AppShapes.pill),
                            onTap: () {
                              if (index == selectedIndex) return;
                              HapticFeedback.selectionClick();
                              onDestinationSelected(index);
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  AnimatedScale(
                                    scale: selected ? 1.0 : 0.92,
                                    duration: AppMotion.medium,
                                    curve: Curves.easeOutBack,
                                    child: Icon(
                                      selected ? dest.selectedIcon : dest.icon,
                                      size: 22,
                                      color: selected
                                          ? scheme.onSecondaryContainer
                                          : scheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  AnimatedDefaultTextStyle(
                                    duration: AppMotion.quick,
                                    curve: AppMotion.emphasized,
                                    style:
                                        (theme.textTheme.labelSmall ??
                                                const TextStyle(fontSize: 11))
                                            .copyWith(
                                              color: selected
                                                  ? scheme.onSecondaryContainer
                                                  : scheme.onSurfaceVariant,
                                              fontWeight: selected
                                                  ? FontWeight.w700
                                                  : FontWeight.w600,
                                            ),
                                    child: Text(
                                      dest.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
