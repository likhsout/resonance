import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/time_formatter.dart';
import '../../../domain/folder_filter.dart';
import '../../../domain/track.dart';
import '../../blocs/library_bloc.dart';
import '../../blocs/library_event.dart';
import '../../blocs/library_state.dart';
import '../../blocs/player_bloc.dart';
import '../../blocs/player_event.dart';
import '../../widgets/expressive/expressive.dart';

/// Everything about one folder: where it is, what is in it, and whether it
/// is shown in the library.
class FolderDetailPage extends StatelessWidget {
  final String folderPath;

  const FolderDetailPage({super.key, required this.folderPath});

  String get _name {
    final segments = folderPath.split('/').where((s) => s.isNotEmpty);
    return segments.isEmpty ? folderPath : segments.last;
  }

  static String _formatSize(int bytes) {
    if (bytes <= 0) return '—';
    const units = ['B', 'KB', 'MB', 'GB'];
    var value = bytes.toDouble();
    var unit = 0;
    while (value >= 1024 && unit < units.length - 1) {
      value /= 1024;
      unit++;
    }
    return '${value.toStringAsFixed(value >= 100 || unit == 0 ? 0 : 1)} ${units[unit]}';
  }

  static String _formatTotal(int ms) {
    final minutes = (ms / 60000).round();
    if (minutes < 60) return '$minutes min';
    return '${minutes ~/ 60} h ${minutes % 60} min';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(_name), centerTitle: false),
      body: BlocBuilder<LibraryBloc, LibraryState>(
        builder: (context, state) {
          final filter = state.folderFilter;
          final tracks =
              state.allTracks
                  .where(
                    (t) => FolderFilter.isWithin(
                      FolderFilter.parentOf(t.uri),
                      folderPath,
                    ),
                  )
                  .toList()
                ..sort(
                  (a, b) =>
                      a.title.trim().toLowerCase().compareTo(
                        b.title.trim().toLowerCase(),
                      ),
                );

          final self = FolderFilter.normalize(folderPath);
          final subfolders = tracks
              .map((t) => FolderFilter.normalize(FolderFilter.parentOf(t.uri)))
              .where((dir) => dir != self)
              .toSet()
              .length;
          final totalMs = tracks.fold<int>(0, (sum, t) => sum + t.durationMs);
          final totalBytes = tracks.fold<int>(
            0,
            (sum, t) => sum + (t.sizeBytes ?? 0),
          );

          final visible = filter.isFolderVisible(folderPath);
          final inherited = filter.inheritedRuleFor(folderPath);
          final isCustom = filter.customPaths.any(
            (p) => FolderFilter.normalize(p) == self,
          );

          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppShapes.space16,
                  AppShapes.space12,
                  AppShapes.space16,
                  0,
                ),
                sliver: SliverList.list(
                  children: [
                    ExpressiveGroupedList(
                      elevated: true,
                      items: [
                        ExpressiveGroupedItem(
                          padding: const EdgeInsets.fromLTRB(
                            AppShapes.space16,
                            AppShapes.space12,
                            4,
                            AppShapes.space12,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Location',
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                    ),
                                    const SizedBox(height: 4),
                                    SelectableText(
                                      folderPath,
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Copy path',
                                icon: const Icon(Icons.copy_rounded),
                                onPressed: () async {
                                  final messenger = ScaffoldMessenger.of(
                                    context,
                                  );
                                  await Clipboard.setData(
                                    ClipboardData(text: folderPath),
                                  );
                                  messenger
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(
                                      const SnackBar(
                                        behavior: SnackBarBehavior.floating,
                                        content: Text('Path copied'),
                                      ),
                                    );
                                },
                              ),
                            ],
                          ),
                        ),
                        ExpressiveGroupedItem(
                          padding: const EdgeInsets.all(AppShapes.space16),
                          child: Row(
                            children: [
                              _Stat(
                                label: tracks.length == 1 ? 'Track' : 'Tracks',
                                value: '${tracks.length}',
                              ),
                              _Stat(
                                label: 'Length',
                                value: _formatTotal(totalMs),
                              ),
                              _Stat(
                                label: 'Size',
                                value: _formatSize(totalBytes),
                              ),
                              if (subfolders > 0)
                                _Stat(
                                  label: subfolders == 1
                                      ? 'Subfolder'
                                      : 'Subfolders',
                                  value: '$subfolders',
                                ),
                            ],
                          ),
                        ),
                        ExpressiveGroupedItem(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppShapes.space16,
                            vertical: 4,
                          ),
                          child: SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              'Show in library',
                              style: theme.textTheme.titleSmall,
                            ),
                            subtitle: Text(
                              inherited != null
                                  ? 'Set by the folder $inherited'
                                  : visible
                                  ? 'Tracks here appear across the app'
                                  : 'Hidden from Home, Library and Search',
                              style: theme.textTheme.bodySmall,
                            ),
                            value: visible,
                            onChanged: inherited != null
                                ? null
                                : (value) => context.read<LibraryBloc>().add(
                                    UpdateFolderFilterEvent(
                                      filter.withFolderVisibility(
                                        folderPath,
                                        value,
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                    if (isCustom)
                      Padding(
                        padding: const EdgeInsets.only(top: AppShapes.space12),
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.delete_outline_rounded),
                          label: const Text('Remove custom location'),
                          onPressed: () {
                            bool keep(String p) =>
                                FolderFilter.normalize(p) != self;
                            // Drop the location and any rule set on it.
                            final cleared = filter.copyWith(
                              customPaths: filter.customPaths
                                  .where(keep)
                                  .toSet(),
                              excludedPaths: filter.excludedPaths
                                  .where(keep)
                                  .toSet(),
                              includedPaths: filter.includedPaths
                                  .where(keep)
                                  .toSet(),
                            );
                            context.read<LibraryBloc>().add(
                              UpdateFolderFilterEvent(cleared),
                            );
                            Navigator.pop(context);
                          },
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        4,
                        AppShapes.space24,
                        4,
                        AppShapes.space8,
                      ),
                      child: Text(
                        tracks.isEmpty ? 'No scanned music here' : 'Tracks',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
              ),
              SliverList.builder(
                itemCount: tracks.length,
                itemBuilder: (context, index) {
                  final track = tracks[index];
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppShapes.space16 + 4,
                    ),
                    leading: Icon(
                      Icons.music_note_rounded,
                      color: colorScheme.primary,
                    ),
                    title: Text(
                      track.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      track.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Text(
                      TimeFormatter.formatMs(track.durationMs),
                      style: theme.textTheme.labelMedium,
                    ),
                    onTap: () => _play(context, track, tracks),
                  );
                },
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 120 + MediaQuery.paddingOf(context).bottom,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _play(BuildContext context, Track track, List<Track> queue) {
    final name = folderPath.split('/').where((s) => s.isNotEmpty).lastOrNull;
    context.read<PlayerBloc>().add(
      PlayTrackRequested(track, queue: queue, source: name ?? 'Folder'),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;

  const _Stat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
