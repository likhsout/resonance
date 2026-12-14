import 'package:flutter/material.dart';

import '../../../core/theme/app_shapes.dart';

/// Opens a Material 3 Expressive modal bottom sheet with 36dp top corners,
/// [ColorScheme.surfaceContainerLow], keyboard-safe padding, and 84% max height.
Future<T?> showExpressiveModalSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  bool useSafeArea = true,
  bool isDismissible = true,
  bool enableDrag = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useSafeArea: useSafeArea,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    backgroundColor: Colors.transparent,
    elevation: 0,
    sheetAnimationStyle: const AnimationStyle(
      duration: Duration(milliseconds: 420),
      reverseDuration: Duration(milliseconds: 240),
    ),
    builder: builder,
  );
}

/// Standardized Material 3 Expressive modal sheet frame:
/// - 36dp top corners, surfaceContainerLow background
/// - Drag handle + fixed header + scrollable body + optional fixed footer
/// - Keyboard-safe & max 84% screen height
class ExpressiveSheet extends StatelessWidget {
  final Widget? header;
  final Widget body;
  final Widget? footer;
  final EdgeInsetsGeometry bodyPadding;
  final bool scrollable;
  final double maxHeightFactor;

  const ExpressiveSheet({
    super.key,
    this.header,
    required this.body,
    this.footer,
    this.bodyPadding = const EdgeInsets.fromLTRB(20, 0, 20, 16),
    this.scrollable = true,
    this.maxHeightFactor = 0.84,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final media = MediaQuery.of(context);
    final maxHeight = media.size.height * maxHeightFactor;
    final keyboardInset = media.viewInsets.bottom;
    final safeBottom = media.padding.bottom;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppShapes.sheetTop),
        ),
        border: Border(
          top: BorderSide(
            color: AppDepth.cardBorderColor(scheme.brightness),
            width: 1,
          ),
        ),
        // Floating level: the sheet casts a soft shadow up onto the page.
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF000000).withValues(
              alpha: scheme.brightness == Brightness.dark ? 0.45 : 0.16,
            ),
            blurRadius: 32,
            spreadRadius: -4,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: keyboardInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Drag handle
            Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 8),
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.38),
                    borderRadius: BorderRadius.circular(AppShapes.pill),
                  ),
                ),
              ),
            ),

            if (header != null) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: header!,
              ),
            ],

            if (scrollable)
              Flexible(
                fit: FlexFit.loose,
                child: SingleChildScrollView(padding: bodyPadding, child: body),
              )
            else
              Flexible(
                fit: FlexFit.loose,
                child: Padding(padding: bodyPadding, child: body),
              ),

            if (footer != null)
              Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  8,
                  20,
                  (safeBottom > 0 ? safeBottom : 16),
                ),
                child: footer!,
              )
            else if (safeBottom > 0 && keyboardInset == 0)
              SizedBox(height: safeBottom),
          ],
        ),
      ),
    );
  }
}
