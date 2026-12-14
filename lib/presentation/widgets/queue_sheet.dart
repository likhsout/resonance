import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:on_audio_query/on_audio_query.dart';

import '../../core/theme/app_theme.dart';
import '../../core/time_formatter.dart';
import '../blocs/player_bloc.dart';
import '../blocs/player_event.dart';
import '../blocs/player_state.dart';
import 'expressive/expressive.dart';

/// Material 3 Expressive bottom sheet showing the current "Up Next" play queue
/// with drag-to-reorder, swipe-to-dismiss, and clear queue options.
class QueueSheet extends StatelessWidget {
  const QueueSheet({super.key});

  static void show(BuildContext context) {
    showExpressiveModalSheet(
      context: context,
      builder: (ctx) => const QueueSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);

    return BlocBuilder<PlayerBloc, PlayerState>(
      buildWhen: (prev, curr) =>
          prev.queue != curr.queue ||
          prev.currentIndex != curr.currentIndex ||
          prev.status != curr.status,
      builder: (context, state) {
        final queue = state.queue;

        return ExpressiveSheet(
          scrollable: false,
          bodyPadding: EdgeInsets.zero,
          header: Row(
            children: [
              ExpressivePolygonBadge(
                icon: Icons.queue_music_rounded,
                size: 40,
                iconSize: 20,
                backgroundColor: colorScheme.primaryContainer,
                foregroundColor: colorScheme.onPrimaryContainer,
              ),
              const SizedBox(width: 12),
              Text('Up Next Queue', style: theme.textTheme.titleLarge),
              const SizedBox(width: 8),
              Text(
                '(${queue.length})',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              if (queue.length > 1)
                TextButton.icon(
                  icon: const Icon(Icons.clear_all_rounded, size: 20),
                  label: const Text('Clear'),
                  onPressed: () {
                    context.read<PlayerBloc>().add(const ClearQueueRequested());
                  },
                ),
            ],
          ),
          body: queue.isEmpty
              ? const ExpressiveEmptyState(
                  icon: Icons.queue_music_rounded,
                  title: 'Queue is empty',
                  message: 'Play a song or album to build your Up Next queue.',
                )
              : ReorderableListView.builder(
                  itemCount: queue.length,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  // ignore: deprecated_member_use
                  onReorder: (oldIndex, newIndex) {
                    context.read<PlayerBloc>().add(
                      ReorderQueueRequested(oldIndex, newIndex),
                    );
                  },
                  itemBuilder: (context, index) {
                    final item = queue[index];
                    final track = item.track;
                    final isCurrent = index == state.currentIndex;

                    return Dismissible(
                      key: ValueKey(item.uid),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        color: semantic.danger,
                        child: Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.onColorFor(semantic.danger),
                        ),
                      ),
                      onDismissed: (_) {
                        context.read<PlayerBloc>().add(
                          RemoveFromQueueRequested(index),
                        );
                      },
                      child: ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(
                            AppShapes.artwork,
                          ),
                          child: SizedBox(
                            width: 44,
                            height: 44,
                            child: QueryArtworkWidget(
                              id: int.tryParse(track.id) ?? 0,
                              type: ArtworkType.AUDIO,
                              size: 200,
                              quality: 80,
                              keepOldArtwork: true,
                              nullArtworkWidget: Container(
                                color: colorScheme.surfaceContainerHigh,
                                child: Icon(
                                  Icons.music_note_rounded,
                                  color: colorScheme.onSurfaceVariant,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                        ),
                        title: Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: isCurrent
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isCurrent
                                ? colorScheme.primary
                                : colorScheme.onSurface,
                          ),
                        ),
                        subtitle: Text(
                          '${track.artist} • ${TimeFormatter.formatMs(track.durationMs)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isCurrent)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(
                                    AppShapes.badge * 2,
                                  ),
                                ),
                                child: Text(
                                  'PLAYING',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colorScheme.onPrimaryContainer,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              )
                            else
                              ReorderableDragStartListener(
                                index: index,
                                child: Icon(
                                  Icons.drag_handle_rounded,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                        onTap: () {
                          context.read<PlayerBloc>().add(
                            PlayTrackRequested(track, queueIndex: index),
                          );
                        },
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}
