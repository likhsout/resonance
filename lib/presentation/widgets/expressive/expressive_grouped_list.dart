import 'package:flutter/material.dart';

import '../../../core/theme/app_shapes.dart';
import 'expressive_pressable.dart';

/// Descriptor for a single item in an [ExpressiveGroupedList].
class ExpressiveGroupedItem {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Color? color;
  final EdgeInsetsGeometry? padding;
  final String? semanticLabel;

  const ExpressiveGroupedItem({
    required this.child,
    this.onTap,
    this.onLongPress,
    this.color,
    this.padding,
    this.semanticLabel,
  });
}

/// Renders a Material 3 Expressive grouped list with 24dp outer corners,
/// 6dp inner corners, and a 4dp gap between items.
/// Set [elevated] to `false` inside bottom sheets and dialogs so cards stay flat.
class ExpressiveGroupedList extends StatelessWidget {
  final List<ExpressiveGroupedItem> items;
  final bool elevated;

  const ExpressiveGroupedList({
    super.key,
    required this.items,
    this.elevated = true,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      mainAxisSize: MainAxisSize.min,
      // Every item spans the full width, whatever its content.
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: List.generate(items.length, (index) {
        final item = items[index];
        final radius = AppShapes.groupedItemRadius(index, items.length);

        return Padding(
          padding: EdgeInsets.only(
            bottom: index < items.length - 1 ? AppShapes.groupedGap : 0,
          ),
          child: ExpressivePressable(
            borderRadius: radius,
            color: item.color,
            elevated: elevated,
            padding: item.padding,
            onTap: item.onTap,
            onLongPress: item.onLongPress,
            semanticLabel: item.semanticLabel,
            child: item.child,
          ),
        );
      }),
    );
  }
}
