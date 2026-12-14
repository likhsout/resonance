import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/folder_filter.dart';
import '../../../domain/navigation_enums.dart';
import '../../../domain/track.dart';
import '../../blocs/library_bloc.dart';
import '../../blocs/library_event.dart';
import '../../blocs/library_state.dart';
import '../../widgets/expressive/expressive.dart';
import 'folder_detail_page.dart';

class _FolderEntry {
  final String path;
  final int trackCount;
  final bool isCustom;

  const _FolderEntry(this.path, this.trackCount, this.isCustom);

  String get name {
    final segments = path.split('/').where((s) => s.isNotEmpty);
    return segments.isEmpty ? path : segments.last;
  }

  String get parent {
    final slash = path.lastIndexOf('/');
    return slash > 0 ? path.substring(0, slash) : '/';
  }

  /// Short, distinguishing description of where the folder lives:
  /// "Internal storage › Download › YTDLnis". Long chains keep their ends.
  String get location {
    const root = '/storage/emulated/0';
    final p = parent;
    final String base;
    final String rest;
    if (p == root || p.startsWith('$root/')) {
      base = 'Internal storage';
      rest = p.substring(root.length);
    } else if (p.startsWith('/storage/')) {
      // Removable storage: /storage/<volume-id>/...
      final parts = p.split('/').where((s) => s.isNotEmpty).toList();
      base = 'SD card';
      rest = '/${parts.skip(2).join('/')}';
    } else {
      base = '';
      rest = p;
    }
    var segments = rest.split('/').where((s) => s.isNotEmpty).toList();
    if (segments.length > 2) {
      segments = [segments.first, '…', segments.last];
    }
    return [if (base.isNotEmpty) base, ...segments].join(' › ');
  }
}

/// Lists every folder that holds music, lets each one be shown or hidden,
/// and opens a folder's detail screen on tap.
class FolderManagerPage extends StatelessWidget {
  const FolderManagerPage({super.key});

  static List<_FolderEntry> _entries(List<Track> tracks, FolderFilter filter) {
    final direct = <String, int>{};
    for (final track in tracks) {
      final dir = FolderFilter.parentOf(track.uri);
      direct[dir] = (direct[dir] ?? 0) + 1;
    }

    final entries = <_FolderEntry>[
      for (final e in direct.entries) _FolderEntry(e.key, e.value, false),
    ];

    final known = direct.keys.map(FolderFilter.normalize).toSet();
    for (final custom in filter.customPaths) {
      if (known.contains(FolderFilter.normalize(custom))) continue;
      final count = tracks
          .where(
            (t) => FolderFilter.isWithin(FolderFilter.parentOf(t.uri), custom),
          )
          .length;
      entries.add(_FolderEntry(custom, count, true));
    }

    entries.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    return entries;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Music folders'), centerTitle: false),
      body: BlocBuilder<LibraryBloc, LibraryState>(
        builder: (context, state) {
          final filter = state.folderFilter;
          final entries = _entries(state.allTracks, filter);
          final onlySelected = filter.mode == FolderFilterMode.onlySelected;

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppShapes.space16,
              AppShapes.space12,
              AppShapes.space16,
              AppShapes.space32,
            ),
            children: [
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<FolderFilterMode>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: FolderFilterMode.allExceptHidden,
                      label: Text('Show all'),
                    ),
                    ButtonSegment(
                      value: FolderFilterMode.onlySelected,
                      label: Text('Only selected'),
                    ),
                  ],
                  selected: {filter.mode},
                  onSelectionChanged: (modes) {
                    context.read<LibraryBloc>().add(
                      UpdateFolderFilterEvent(
                        filter.copyWith(mode: modes.first),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 10, 4, 16),
                child: Text(
                  onlySelected
                      ? 'Only folders switched on appear in your library.'
                      : 'Every folder appears in your library unless you switch it off.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (entries.isEmpty)
                const ExpressiveEmptyState(
                  icon: Icons.folder_open_rounded,
                  title: 'No folders yet',
                  message:
                      'Folders appear here once music is found on this device.',
                )
              else
                ExpressiveGroupedList(
                  elevated: true,
                  items: [
                    for (final entry in entries)
                      _buildRow(context, entry, filter),
                  ],
                ),
              const SizedBox(height: AppShapes.space16),
              FilledButton.tonalIcon(
                icon: const Icon(Icons.create_new_folder_rounded),
                label: const Text('Add custom location'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: () =>
                    _showAddLocationSheet(context, state.allTracks, filter),
              ),
            ],
          );
        },
      ),
    );
  }

  ExpressiveGroupedItem _buildRow(
    BuildContext context,
    _FolderEntry entry,
    FolderFilter filter,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final visible = filter.isFolderVisible(entry.path);
    final inherited = filter.inheritedRuleFor(entry.path);
    final trackLabel = entry.trackCount == 1
        ? '1 track'
        : '${entry.trackCount} tracks';

    return ExpressiveGroupedItem(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => FolderDetailPage(folderPath: entry.path),
          ),
        );
      },
      padding: const EdgeInsets.fromLTRB(AppShapes.space16, 6, 8, 6),
      child: Row(
        children: [
          Icon(
            visible ? Icons.folder_rounded : Icons.folder_off_rounded,
            color: visible ? colorScheme.primary : colorScheme.outline,
          ),
          const SizedBox(width: AppShapes.space16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: visible ? null : colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  inherited != null
                      ? '$trackLabel • follows ${_FolderEntry(inherited, 0, false).name}'
                      : '$trackLabel • ${entry.location}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Semantics(
            label: 'Show ${entry.name} in library',
            child: Switch(
              value: visible,
              // A parent folder's rule decides this one; change it there.
              onChanged: inherited != null
                  ? null
                  : (value) => context.read<LibraryBloc>().add(
                      UpdateFolderFilterEvent(
                        filter.withFolderVisibility(entry.path, value),
                      ),
                    ),
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: colorScheme.outline),
        ],
      ),
    );
  }

  static void _showAddLocationSheet(
    BuildContext context,
    List<Track> tracks,
    FolderFilter filter,
  ) {
    showExpressiveModalSheet(
      context: context,
      builder: (_) => _AddLocationSheet(tracks: tracks, filter: filter),
    );
  }
}

class _AddLocationSheet extends StatefulWidget {
  final List<Track> tracks;
  final FolderFilter filter;

  const _AddLocationSheet({required this.tracks, required this.filter});

  @override
  State<_AddLocationSheet> createState() => _AddLocationSheetState();
}

class _AddLocationSheetState extends State<_AddLocationSheet> {
  late final TextEditingController _controller = TextEditingController(
    text: '/storage/emulated/0/',
  );
  String? _error;

  /// Parent folders of the scanned music that are not listed on their own,
  /// e.g. `/Music` when tracks live in `/Music/Album`.
  late final List<MapEntry<String, int>> _suggestions = () {
    final direct = <String>{};
    final counts = <String, int>{};
    for (final track in widget.tracks) {
      var dir = FolderFilter.parentOf(track.uri);
      direct.add(dir);
      while (true) {
        final slash = dir.lastIndexOf('/');
        if (slash <= 0) break;
        dir = dir.substring(0, slash);
        if (dir.split('/').where((s) => s.isNotEmpty).length < 3) break;
        counts[dir] = (counts[dir] ?? 0) + 1;
      }
    }
    final taken = {
      ...direct.map(FolderFilter.normalize),
      ...widget.filter.customPaths.map(FolderFilter.normalize),
    };
    final list =
        counts.entries
            .where((e) => !taken.contains(FolderFilter.normalize(e.key)))
            .toList()
          ..sort((a, b) => a.key.toLowerCase().compareTo(b.key.toLowerCase()));
    return list;
  }();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _add(String raw) {
    var path = raw.trim();
    while (path.length > 1 && path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }
    if (!path.startsWith('/') || path.length < 2) {
      setState(() => _error = 'Enter a full folder path, starting with /');
      return;
    }

    final count = widget.tracks
        .where((t) => FolderFilter.isWithin(FolderFilter.parentOf(t.uri), path))
        .length;
    final bloc = context.read<LibraryBloc>();
    final messenger = ScaffoldMessenger.of(context);

    bloc.add(
      UpdateFolderFilterEvent(
        widget.filter.copyWith(
          customPaths: {...widget.filter.customPaths, path},
        ),
      ),
    );
    Navigator.pop(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            count == 0
                ? 'Added. No scanned music is in this location yet.'
                : 'Added. $count ${count == 1 ? 'track' : 'tracks'} found there.',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ExpressiveSheet(
      header: Text('Add custom location', style: theme.textTheme.titleLarge),
      body: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _controller,
              autocorrect: false,
              enableSuggestions: false,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.done,
              onSubmitted: _add,
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              decoration: InputDecoration(
                labelText: 'Folder path',
                errorText: _error,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppShapes.row),
                ),
              ),
            ),
            if (_suggestions.isNotEmpty) ...[
              const SizedBox(height: AppShapes.space16),
              Text(
                'Or pick a parent folder',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 220),
                // Own Material so the rows' ink is not hidden by the sheet.
                child: Material(
                  type: MaterialType.transparency,
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final s in _suggestions)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          leading: const Icon(Icons.folder_outlined),
                          title: Text(
                            s.key,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Text(
                            '${s.value}',
                            style: theme.textTheme.labelMedium,
                          ),
                          onTap: () => _add(s.key),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppShapes.space16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => _add(_controller.text),
                child: const Text('Add location'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
