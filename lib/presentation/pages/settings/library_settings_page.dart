import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/plural.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/navigation_enums.dart';
import '../../blocs/library_bloc.dart';
import '../../blocs/library_event.dart';
import '../../blocs/library_state.dart';
import '../../widgets/expressive/expressive.dart';
import 'folder_manager_page.dart';

/// Material 3 Expressive Library & Storage Settings Page.
class LibrarySettingsPage extends StatelessWidget {
  const LibrarySettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Library & Storage'),
        centerTitle: false,
      ),
      body: BlocBuilder<LibraryBloc, LibraryState>(
        builder: (context, state) {
          final filter = state.folderFilter;

          return ListView(
            padding: const EdgeInsets.symmetric(
              vertical: AppShapes.space12,
              horizontal: AppShapes.space16,
            ),
            children: [
              const ExpressiveSectionHeader(
                title: 'Folders',
                subtitle: 'Which folders appear, and short clips',
              ),
              ExpressiveGroupedList(
                elevated: true,
                items: [
                  ExpressiveGroupedItem(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const FolderManagerPage(),
                        ),
                      );
                    },
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppShapes.space16,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        ExpressivePolygonBadge(
                          icon: Icons.folder_shared_rounded,
                          size: 40,
                          iconSize: 20,
                          backgroundColor: colorScheme.primaryContainer,
                          foregroundColor: colorScheme.onPrimaryContainer,
                        ),
                        const SizedBox(width: AppShapes.space12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Music folders',
                                style: theme.textTheme.titleSmall,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                switch (filter.mode) {
                                  FolderFilterMode.allExceptHidden =>
                                    filter.excludedPaths.isEmpty
                                        ? 'All folders shown'
                                        : '${countLabel(filter.excludedPaths.length, 'folder')} hidden',
                                  FolderFilterMode.onlySelected =>
                                    '${countLabel(filter.includedPaths.length, 'folder')} selected',
                                },
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded),
                      ],
                    ),
                  ),
                  ExpressiveGroupedItem(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppShapes.space16,
                      vertical: 8,
                    ),
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: ExpressivePolygonBadge(
                        icon: Icons.filter_alt_rounded,
                        size: 40,
                        iconSize: 20,
                        backgroundColor: colorScheme.primaryContainer,
                        foregroundColor: colorScheme.onPrimaryContainer,
                      ),
                      title: Text(
                        'Hide short clips',
                        style: theme.textTheme.titleSmall,
                      ),
                      subtitle: Text(
                        filter.minDurationSeconds == 0
                            ? 'Off: ringtones and voice notes are shown'
                            : 'Hiding anything shorter than ${filter.minDurationSeconds} seconds',
                        style: theme.textTheme.bodySmall,
                      ),
                      trailing: DropdownButton<int>(
                        value: filter.minDurationSeconds,
                        underline: const SizedBox(),
                        borderRadius: BorderRadius.circular(AppShapes.row),
                        items: const [
                          DropdownMenuItem(value: 0, child: Text('All (0s)')),
                          DropdownMenuItem(value: 15, child: Text('≥ 15s')),
                          DropdownMenuItem(value: 30, child: Text('≥ 30s')),
                          DropdownMenuItem(value: 60, child: Text('≥ 60s')),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            context.read<LibraryBloc>().add(
                              UpdateFolderFilterEvent(
                                filter.copyWith(minDurationSeconds: val),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppShapes.space24),

              const ExpressiveSectionHeader(
                title: 'Storage & Scans',
                subtitle: 'Find newly added music',
              ),
              ExpressiveGroupedList(
                elevated: true,
                items: [
                  ExpressiveGroupedItem(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppShapes.space16,
                      vertical: 8,
                    ),
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: ExpressivePolygonBadge(
                        icon: Icons.refresh_rounded,
                        size: 40,
                        iconSize: 20,
                        backgroundColor: colorScheme.primaryContainer,
                        foregroundColor: colorScheme.onPrimaryContainer,
                      ),
                      title: Text(
                        'Rescan for music',
                        style: theme.textTheme.titleSmall,
                      ),
                      subtitle: Text(
                        'Looks for music added since the last scan, including SD cards',
                        style: theme.textTheme.bodySmall,
                      ),
                      trailing: OutlinedButton(
                        child: const Text('Scan Now'),
                        onPressed: () {
                          context.read<LibraryBloc>().add(
                            const RefreshLibraryEvent(),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Scanning storage for new audio tracks...',
                              ),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  ExpressiveGroupedItem(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppShapes.space16,
                      vertical: 8,
                    ),
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: ExpressivePolygonBadge(
                        icon: Icons.sd_card_rounded,
                        size: 40,
                        iconSize: 20,
                        backgroundColor: colorScheme.primaryContainer,
                        foregroundColor: colorScheme.onPrimaryContainer,
                      ),
                      title: Text(
                        'Read-only access',
                        style: theme.textTheme.titleSmall,
                      ),
                      subtitle: Text(
                        'Resonance never changes or deletes your files',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppShapes.space32),
            ],
          );
        },
      ),
    );
  }
}
