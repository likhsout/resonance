import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/track.dart';
import 'stats_for_nerds_sheet.dart';

/// Clickable audio quality and format badge displayed beneath the seekbar.
class AudioQualityBadge extends StatelessWidget {
  final Track track;

  const AudioQualityBadge({super.key, required this.track});

  String _getQualityLabel(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.flac')) return 'LOSSLESS • FLAC';
    if (lower.endsWith('.wav')) return 'LOSSLESS • WAV';
    if (lower.endsWith('.alac')) return 'LOSSLESS • ALAC';
    if (lower.endsWith('.aiff') || lower.endsWith('.aif')) {
      return 'LOSSLESS • AIFF';
    }
    if (lower.endsWith('.mp3')) return 'MP3';
    if (lower.endsWith('.m4a') || lower.endsWith('.aac')) return 'AAC';
    if (lower.endsWith('.opus')) return 'OPUS';
    if (lower.endsWith('.ogg')) return 'OGG';
    return 'AUDIO';
  }

  bool _isLossless(String path) {
    final lower = path.toLowerCase();
    return lower.endsWith('.flac') ||
        lower.endsWith('.wav') ||
        lower.endsWith('.alac') ||
        lower.endsWith('.aiff') ||
        lower.endsWith('.aif');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);
    final path = track.uri;
    final isLossless = _isLossless(path);
    final label = _getQualityLabel(path);

    return Semantics(
      button: true,
      label: 'Audio quality $label, tap for technical stats',
      child: InkWell(
        onTap: () => StatsForNerdsSheet.show(context, track),
        borderRadius: BorderRadius.circular(AppShapes.pill),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: isLossless
                  ? semantic.lossless.withValues(alpha: 0.16)
                  : colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppShapes.badge),
              border: Border.all(
                color: isLossless
                    ? semantic.lossless.withValues(alpha: 0.4)
                    : AppDepth.cardBorderColor(colorScheme.brightness),
                width: 0.8,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isLossless) ...[
                  Icon(Icons.album_rounded, size: 11, color: semantic.lossless),
                  const SizedBox(width: 4),
                ],
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    letterSpacing: 0.8,
                    color: isLossless
                        ? semantic.lossless
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
