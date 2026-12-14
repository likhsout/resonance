import 'package:flutter/material.dart';

import '../../../core/theme/app_shapes.dart';
import 'expressive_polygon_badge.dart';

/// Standardized empty/error/permission state view with expressive icon badge.
class ExpressiveEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final Color? accentColor;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  const ExpressiveEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.accentColor,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tint = accentColor ?? scheme.primary;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppShapes.space32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExpressivePolygonBadge(
              icon: icon,
              size: 72,
              iconSize: 34,
              backgroundColor: tint.withValues(alpha: 0.14),
              foregroundColor: tint,
            ),
            const SizedBox(height: AppShapes.space20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            if (message != null) ...[
              const SizedBox(height: AppShapes.space8),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppShapes.space24),
              if (actionIcon != null)
                FilledButton.icon(
                  onPressed: onAction,
                  icon: Icon(actionIcon),
                  label: Text(actionLabel!),
                )
              else
                FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
