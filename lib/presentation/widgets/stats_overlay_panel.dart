import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/app_theme.dart';
import '../../core/time_formatter.dart';
import '../../domain/track.dart';
import '../blocs/position_cubit.dart';
import 'stats_for_nerds_sheet.dart';

/// Compact live "Stats for Nerds" overlay card displayed over the Now Playing
/// artwork area when enabled in Track Options.
class StatsOverlayPanel extends StatelessWidget {
  final Track track;
  final int durationMs;
  final double playbackSpeed;
  final int currentIndex;
  final int queueLength;

  const StatsOverlayPanel({
    super.key,
    required this.track,
    required this.durationMs,
    required this.playbackSpeed,
    required this.currentIndex,
    required this.queueLength,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);

    final isLossless = TrackAudioStats.isLossless(track.uri);
    final codec = TrackAudioStats.shortCodec(track.uri);
    final sizeBytes = TrackAudioStats.resolveFileSize(track);
    final effectiveDuration = durationMs > 0 ? durationMs : track.durationMs;
    final bitrate = TrackAudioStats.estimateBitrateKbps(
      sizeBytes,
      effectiveDuration,
    );

    final labelStyle = theme.textTheme.labelSmall?.copyWith(
      color: colorScheme.onSurfaceVariant,
      fontSize: 10,
      letterSpacing: 0.4,
    );
    final valueStyle = theme.textTheme.labelMedium?.copyWith(
      color: colorScheme.onSurface,
      fontSize: 11,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => StatsForNerdsSheet.show(context, track),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 230),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHigh.withValues(alpha: 0.88),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(alpha: 0.35),
              width: 0.8,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.analytics_outlined,
                    size: 13,
                    color: isLossless ? semantic.lossless : colorScheme.primary,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '$codec • ${isLossless ? 'Lossless' : 'Lossy'}',
                    style: valueStyle?.copyWith(
                      color: isLossless
                          ? semantic.lossless
                          : colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              _statRow(
                'Bitrate',
                bitrate != null ? '~$bitrate kbps' : '—',
                labelStyle,
                valueStyle,
              ),
              _statRow(
                'Size',
                TrackAudioStats.formatBytes(sizeBytes),
                labelStyle,
                valueStyle,
              ),
              _statRow(
                'Speed',
                '${playbackSpeed.toStringAsFixed(2)}×',
                labelStyle,
                valueStyle,
              ),
              BlocBuilder<PositionCubit, PositionState>(
                builder: (context, pos) {
                  return _statRow(
                    'Time',
                    '${TimeFormatter.formatMs(pos.positionMs)} / ${TimeFormatter.formatMs(effectiveDuration)}',
                    labelStyle,
                    valueStyle,
                  );
                },
              ),
              if (queueLength > 0)
                _statRow(
                  'Queue',
                  '${currentIndex + 1} / $queueLength',
                  labelStyle,
                  valueStyle,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statRow(
    String label,
    String value,
    TextStyle? labelStyle,
    TextStyle? valueStyle,
  ) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(width: 48, child: Text(label, style: labelStyle)),
          Flexible(
            child: Text(
              value,
              style: valueStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
