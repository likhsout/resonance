import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../core/time_formatter.dart';
import '../../domain/track.dart';
import 'expressive/expressive.dart';

/// Material 3 Expressive bottom sheet for viewing audio file technical details and metadata.
class TrackDetailsSheet extends StatelessWidget {
  final Track track;

  const TrackDetailsSheet({super.key, required this.track});

  static void show(BuildContext context, Track track) {
    showExpressiveModalSheet(
      context: context,
      builder: (ctx) => TrackDetailsSheet(track: track),
    );
  }

  String _getFileExtension(String path) {
    final dotIndex = path.lastIndexOf('.');
    if (dotIndex != -1 && dotIndex < path.length - 1) {
      return path.substring(dotIndex + 1).toUpperCase();
    }
    return 'AUDIO';
  }

  String _getFileSize(String rawPath) {
    try {
      final path = rawPath.startsWith('file://')
          ? rawPath.replaceFirst('file://', '')
          : rawPath;
      final file = File(path);
      if (file.existsSync()) {
        final bytes = file.lengthSync();
        final mb = bytes / (1024 * 1024);
        return '${mb.toStringAsFixed(2)} MB';
      }
    } catch (_) {}
    return 'Unknown';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final extension = _getFileExtension(track.uri);
    final fileSize = _getFileSize(track.uri);

    return ExpressiveSheet(
      header: Row(
        children: [
          ExpressivePolygonBadge(
            icon: Icons.info_outline_rounded,
            size: 40,
            iconSize: 20,
            backgroundColor: colorScheme.primaryContainer,
            foregroundColor: colorScheme.onPrimaryContainer,
          ),
          const SizedBox(width: 12),
          Text('Track Details', style: theme.textTheme.titleLarge),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(AppShapes.badge * 2),
            ),
            child: Text(
              extension,
              style: theme.textTheme.labelMedium?.copyWith(
                color: colorScheme.onPrimaryContainer,
              ),
            ),
          ),
        ],
      ),
      body: ExpressiveGroupedList(
        elevated: false,
        items: [
          _detailItem(
            context,
            icon: Icons.title_rounded,
            label: 'Title',
            value: track.title,
          ),
          _detailItem(
            context,
            icon: Icons.person_rounded,
            label: 'Artist',
            value: track.artist,
          ),
          _detailItem(
            context,
            icon: Icons.album_rounded,
            label: 'Album',
            value: track.album,
          ),
          _detailItem(
            context,
            icon: Icons.timer_outlined,
            label: 'Duration',
            value: TimeFormatter.formatMs(track.durationMs),
          ),
          _detailItem(
            context,
            icon: Icons.sd_card_outlined,
            label: 'File Size',
            value: fileSize,
          ),
          _detailItem(
            context,
            icon: Icons.folder_open_rounded,
            label: 'File Path',
            value: track.uri,
            isPath: true,
          ),
        ],
      ),
    );
  }

  ExpressiveGroupedItem _detailItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    bool isPath = false,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ExpressiveGroupedItem(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: colorScheme.onSurfaceVariant),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: theme.textTheme.bodyMedium,
                  maxLines: isPath ? 3 : 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (isPath)
            IconButton(
              icon: const Icon(Icons.copy_rounded, size: 20),
              tooltip: 'Copy Path',
              onPressed: () {
                Clipboard.setData(ClipboardData(text: value));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('File path copied to clipboard'),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
