import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/track.dart';
import 'expressive/expressive.dart';

/// Shared audio-file inspection helpers used by both [StatsForNerdsSheet]
/// and [StatsOverlayPanel].
abstract final class TrackAudioStats {
  static String formatBytes(int? bytes) {
    if (bytes == null || bytes <= 0) return 'Unknown';
    if (bytes >= 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
    }
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    if (bytes >= 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '$bytes B';
  }

  static String shortCodec(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.flac')) return 'FLAC';
    if (lower.endsWith('.wav')) return 'WAV';
    if (lower.endsWith('.alac')) return 'ALAC';
    if (lower.endsWith('.m4a') || lower.endsWith('.aac')) return 'AAC';
    if (lower.endsWith('.mp3')) return 'MP3';
    if (lower.endsWith('.ogg')) return 'OGG';
    if (lower.endsWith('.opus')) return 'OPUS';
    return 'AUDIO';
  }

  static String detectCodec(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.flac')) return 'FLAC (Free Lossless Audio Codec)';
    if (lower.endsWith('.wav')) return 'WAV (Linear PCM)';
    if (lower.endsWith('.alac') || lower.endsWith('.m4a')) {
      return 'ALAC / AAC (MPEG-4)';
    }
    if (lower.endsWith('.mp3')) return 'MPEG Audio Layer III (MP3)';
    if (lower.endsWith('.ogg')) return 'Ogg Vorbis';
    if (lower.endsWith('.opus')) return 'Opus Audio';
    return 'Audio Stream';
  }

  static bool isLossless(String path) {
    final lower = path.toLowerCase();
    return lower.endsWith('.flac') ||
        lower.endsWith('.wav') ||
        lower.endsWith('.alac') ||
        lower.endsWith('.aif') ||
        lower.endsWith('.aiff');
  }

  static int? resolveFileSize(Track track) {
    int? sizeBytes = track.sizeBytes;
    if (sizeBytes == null || sizeBytes <= 0) {
      try {
        final f = File(track.uri);
        if (f.existsSync()) {
          sizeBytes = f.lengthSync();
        }
      } catch (_) {}
    }
    return sizeBytes;
  }

  static int? estimateBitrateKbps(int? bytes, int durationMs) {
    if (bytes == null || bytes <= 0 || durationMs <= 0) return null;
    final totalBits = bytes * 8;
    final durationSec = durationMs / 1000.0;
    return (totalBits / durationSec / 1000.0).round();
  }
}

/// Modal bottom sheet displaying detailed technical audio specifications ("Stats for Nerds")
/// for the current offline local track.
class StatsForNerdsSheet extends StatelessWidget {
  final Track track;

  const StatsForNerdsSheet({super.key, required this.track});

  static Future<void> show(BuildContext context, Track track) {
    return showExpressiveModalSheet(
      context: context,
      builder: (_) => StatsForNerdsSheet(track: track),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);
    final path = track.uri;
    final isLossless = TrackAudioStats.isLossless(path);
    final codec = TrackAudioStats.detectCodec(path);
    final sizeBytes = TrackAudioStats.resolveFileSize(track);
    final bitrate = TrackAudioStats.estimateBitrateKbps(
      sizeBytes,
      track.durationMs,
    );

    return ExpressiveSheet(
      header: Row(
        children: [
          ExpressivePolygonBadge(
            icon: isLossless
                ? Icons.high_quality_rounded
                : Icons.info_outline_rounded,
            size: 42,
            iconSize: 22,
            backgroundColor: isLossless
                ? semantic.lossless.withValues(alpha: 0.16)
                : colorScheme.primaryContainer,
            foregroundColor: isLossless
                ? semantic.lossless
                : colorScheme.onPrimaryContainer,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Stats for Nerds', style: theme.textTheme.titleMedium),
                Text(
                  isLossless ? 'Lossless audio' : 'Standard Offline Media',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isLossless
                  ? semantic.lossless.withValues(alpha: 0.18)
                  : colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(AppShapes.badge),
            ),
            child: Text(
              isLossless ? 'LOSSLESS' : 'OFFLINE',
              style: theme.textTheme.labelSmall?.copyWith(
                letterSpacing: 1.0,
                color: isLossless
                    ? semantic.lossless
                    : colorScheme.onSecondaryContainer,
              ),
            ),
          ),
        ],
      ),
      body: ExpressiveGroupedList(
        elevated: false,
        items: [
          _specItem(context, 'Codec', codec),
          _specItem(
            context,
            'Bitrate',
            bitrate != null
                ? '$bitrate kbps (Variable / Mean)'
                : 'Standard Bitrate',
          ),
          _specItem(
            context,
            'Encoding Profile',
            isLossless ? 'Lossless compression' : 'Perceptual Transform Coding',
          ),
          _specItem(
            context,
            'File Size',
            TrackAudioStats.formatBytes(sizeBytes),
          ),
          _specItem(context, 'Playback Mode', 'Local file'),
          _specItem(context, 'Device File Path', path, isPath: true),
        ],
      ),
    );
  }

  ExpressiveGroupedItem _specItem(
    BuildContext context,
    String label,
    String value, {
    bool isPath = false,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ExpressiveGroupedItem(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: isPath
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: isPath ? FontWeight.w400 : FontWeight.w600,
                fontSize: isPath ? 12 : 13,
                color: colorScheme.onSurface,
              ),
              maxLines: isPath ? 2 : 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
