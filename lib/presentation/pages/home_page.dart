import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:on_audio_query/on_audio_query.dart';

import '../../core/permission_helper.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/track.dart';
import '../blocs/favorites_cubit.dart';
import '../blocs/library_bloc.dart';
import '../blocs/library_event.dart';
import '../blocs/library_state.dart';
import '../blocs/player_bloc.dart';
import '../blocs/player_event.dart';
import '../blocs/player_state.dart';
import '../widgets/expressive/expressive.dart';
import '../../core/plural.dart';

/// Material 3 Expressive "Listen Now / Home" feed page for the offline music player.
class HomePage extends StatelessWidget {
  final VoidCallback onNavigateToLibrary;

  const HomePage({super.key, required this.onNavigateToLibrary});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);
    final bottomSafe = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<LibraryBloc, LibraryState>(
          builder: (context, libState) {
            if (libState.status == LibraryStatus.initial ||
                libState.status == LibraryStatus.loading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (libState.status == LibraryStatus.permissionDenied) {
              return ExpressiveEmptyState(
                icon: Icons.folder_off_rounded,
                accentColor: semantic.warning,
                title: 'Storage Permission Required',
                message: 'Grant storage access to scan your offline local music files.',
                actionLabel: 'Grant Access & Scan',
                actionIcon: Icons.refresh_rounded,
                onAction: () async {
                  await PermissionHelper.requestAudioPermission();
                  if (context.mounted) {
                    context.read<LibraryBloc>().add(const LoadLibraryEvent());
                  }
                },
              );
            }

            if (libState.status == LibraryStatus.error) {
              return ExpressiveEmptyState(
                icon: Icons.error_outline_rounded,
                accentColor: semantic.danger,
                title: 'Unable to Load Library',
                message:
                    libState.errorMessage ??
                    'An error occurred while scanning storage.',
                actionLabel: 'Retry Scan',
                actionIcon: Icons.refresh_rounded,
                onAction: () {
                  context.read<LibraryBloc>().add(const LoadLibraryEvent());
                },
              );
            }

            final tracks = libState.visibleTracks;
            if (tracks.isEmpty && libState.allTracks.isNotEmpty) {
              return ExpressiveEmptyState(
                icon: Icons.folder_off_rounded,
                accentColor: colorScheme.primary,
                title: 'Every folder is hidden',
                message: 'Show a folder in Settings > Library > Music folders.',
              );
            }
            if (tracks.isEmpty) {
              return ExpressiveEmptyState(
                icon: Icons.library_music_rounded,
                accentColor: colorScheme.primary,
                title: 'No Local Audio Files',
                message: 'Add audio tracks (FLAC, MP3, AAC, WAV) to your device storage to begin.',
                actionLabel: 'Rescan Storage',
                actionIcon: Icons.refresh_rounded,
                onAction: () {
                  context.read<LibraryBloc>().add(const LoadLibraryEvent());
                },
              );
            }

            final recentTracks = List<Track>.from(tracks)
              ..sort((a, b) => (b.dateAdded ?? 0).compareTo(a.dateAdded ?? 0));
            final recentShelf = recentTracks.take(12).toList();

            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Listen Now', style: theme.textTheme.displayLarge),
                        const SizedBox(height: 2),
                        Text(
                          '${countLabel(tracks.length, 'track')} on this device',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Hero Quick Play / Shuffle Banner Card
                SliverToBoxAdapter(
                  child: ExpressiveEntrance(
                    index: 0,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),
                      child: _buildHeroCard(context, tracks),
                    ),
                  ),
                ),

                // Shelf 1: "Recently Added"
                SliverToBoxAdapter(
                  child: ExpressiveEntrance(
                    index: 1,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
                      child: ExpressiveSectionHeader(
                        title: 'Recently Added',
                        padding: EdgeInsets.zero,
                        trailing: TextButton(
                          onPressed: onNavigateToLibrary,
                          child: const Text('See All'),
                        ),
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: ExpressiveEntrance(
                    index: 2,
                    child: SizedBox(
                      height: 196,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        scrollDirection: Axis.horizontal,
                        itemCount: recentShelf.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 14),
                        itemBuilder: (context, index) {
                          final track = recentShelf[index];
                          // Play on through the newest tracks, in the order shown.
                          return _buildTrackShelfCard(
                            context,
                            track,
                            recentTracks,
                            'Recently added',
                          );
                        },
                      ),
                    ),
                  ),
                ),

                // Shelf 2: "Favorites & Liked Songs"
                SliverToBoxAdapter(
                  child: BlocBuilder<FavoritesCubit, Set<String>>(
                    builder: (context, favIds) {
                      final favTracks = tracks
                          .where((t) => favIds.contains(t.id))
                          .toList();
                      if (favTracks.isEmpty) return const SizedBox.shrink();

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                            child: ExpressiveSectionHeader(
                              title: 'Liked Songs',
                              padding: EdgeInsets.zero,
                              trailing: Text(
                                countLabel(favTracks.length, 'track'),
                                style: theme.textTheme.labelMedium,
                              ),
                            ),
                          ),
                          SizedBox(
                            height: 196,
                            child: ListView.separated(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              scrollDirection: Axis.horizontal,
                              itemCount: favTracks.take(10).length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 14),
                              itemBuilder: (context, index) {
                                final track = favTracks[index];
                                return _buildTrackShelfCard(
                                  context,
                                  track,
                                  favTracks,
                                  'Liked songs',
                                );
                              },
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),

                // Shelf 3: "Artists on Device"
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(20, 20, 20, 10),
                    child: ExpressiveSectionHeader(
                      title: 'Artists on Device',
                      padding: EdgeInsets.zero,
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 142,
                    child: Builder(
                      builder: (context) {
                        final artistsMap = <String, List<Track>>{};
                        for (final t in tracks) {
                          artistsMap.putIfAbsent(t.artist, () => []).add(t);
                        }
                        final artists = artistsMap.keys.take(12).toList();

                        return ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          scrollDirection: Axis.horizontal,
                          itemCount: artists.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 16),
                          itemBuilder: (context, index) {
                            final artistName = artists[index];
                            final artistTracks = artistsMap[artistName] ?? [];
                            final firstTrack = artistTracks.first;

                            return ExpressivePressable(
                              borderRadius: BorderRadius.circular(
                                AppShapes.featureTile,
                              ),
                              elevated: false,
                              color: Colors.transparent,
                              onTap: () {
                                context.read<PlayerBloc>().add(
                                  PlayTrackRequested(
                                    firstTrack,
                                    queue: artistTracks,
                                    source: artistName,
                                  ),
                                );
                              },
                              padding: const EdgeInsets.all(4),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 80,
                                    height: 80,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: AppColors.cardColor(colorScheme),
                                      boxShadow: AppDepth.cardShadow(
                                        colorScheme.brightness,
                                        tint: colorScheme.primary,
                                      ),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: QueryArtworkWidget(
                                      id: int.tryParse(firstTrack.id) ?? 0,
                                      type: ArtworkType.AUDIO,
                                      keepOldArtwork: true,
                                      nullArtworkWidget: Icon(
                                        Icons.person_rounded,
                                        size: 38,
                                        color: colorScheme.primary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  SizedBox(
                                    width: 88,
                                    child: Text(
                                      artistName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: theme.textTheme.labelLarge,
                                    ),
                                  ),
                                  Text(
                                    countLabel(artistTracks.length, 'track'),
                                    style: theme.textTheme.labelSmall,
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ),

                SliverToBoxAdapter(child: SizedBox(height: 150 + bottomSafe)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeroCard(BuildContext context, List<Track> tracks) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final onContainer = colorScheme.onPrimaryContainer;

    void shuffleAll() {
      final shuffled = List<Track>.from(tracks)..shuffle();
      if (shuffled.isNotEmpty) {
        context.read<PlayerBloc>().add(
          PlayTrackRequested(
            shuffled.first,
            queue: shuffled,
            source: 'Shuffle all',
          ),
        );
      }
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppShapes.hero),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(
              Colors.white.withValues(alpha: 0.18),
              colorScheme.primaryContainer,
            ),
            colorScheme.primaryContainer,
            Color.alphaBlend(
              colorScheme.tertiary.withValues(alpha: 0.10),
              colorScheme.primaryContainer,
            ),
          ],
        ),
        boxShadow: AppDepth.cardShadow(
          colorScheme.brightness,
          tint: colorScheme.primary,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: onContainer.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(AppShapes.badge),
                  ),
                  child: Text(
                    'ALL MUSIC',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 10,
                      letterSpacing: 1.1,
                      color: onContainer,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Shuffle Library',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: onContainer,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Play your whole library in random order',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: onContainer.withValues(alpha: 0.78),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          _ShuffleCookieButton(onTap: shuffleAll),
        ],
      ),
    );
  }

  Widget _buildTrackShelfCard(
    BuildContext context,
    Track track,
    List<Track> queue,
    String source,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ExpressivePressable(
      borderRadius: BorderRadius.circular(AppShapes.featureTile),
      elevated: false,
      color: Colors.transparent,
      onTap: () {
        context.read<PlayerBloc>().add(
          PlayTrackRequested(track, queue: queue, source: source),
        );
      },
      child: SizedBox(
        width: 132,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Container(
                  width: 132,
                  height: 132,
                  decoration: AppDepth.cardDecoration(
                    colorScheme,
                    borderRadius: BorderRadius.circular(AppShapes.featureTile),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: QueryArtworkWidget(
                    id: int.tryParse(track.id) ?? 0,
                    type: ArtworkType.AUDIO,
                    keepOldArtwork: true,
                    // Fill the tile edge to edge; the tile clips the corners.
                    artworkBorder: BorderRadius.zero,
                    artworkWidth: 132,
                    artworkHeight: 132,
                    artworkFit: BoxFit.cover,
                    nullArtworkWidget: Container(
                      color: AppColors.cardColor(colorScheme),
                      child: Icon(
                        Icons.music_note_rounded,
                        size: 42,
                        color: colorScheme.primary,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: _CoverPlayButton(
                    track: track,
                    queue: queue,
                    source: source,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              track.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 2),
            Text(
              track.artist,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// Shuffle action in the hero card: a cookie shape that rounds into a circle
/// and turns as it is pressed, then springs back.
class _ShuffleCookieButton extends StatelessWidget {
  final VoidCallback onTap;

  const _ShuffleCookieButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    const size = 68.0;

    return SpringPress(
      onTap: onTap,
      haptic: PressHaptic.medium,
      semanticLabel: 'Shuffle Library',
      tooltip: 'Shuffle library',
      builder: (context, press) {
        final p = press.clamp(0.0, 1.0);
        return Transform.rotate(
          angle: 0.35 * press,
          child: Transform.scale(
            scale: 1 - 0.08 * press,
            child: Container(
              width: size,
              height: size,
              decoration: ShapeDecoration(
                color: Color.lerp(
                  colorScheme.primary,
                  Color.alphaBlend(
                    colorScheme.onPrimary.withValues(alpha: 0.12),
                    colorScheme.primary,
                  ),
                  p,
                )!,
                shape: ScallopBorder(
                  lobes: 9,
                  depth: lerpDouble(0.14, 0.03, p)!,
                ),
              ),
              child: Icon(
                Icons.shuffle_rounded,
                color: colorScheme.onPrimary,
                size: 30,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Small play control on a cover. Plays the track, or pauses and resumes it
/// when it is already the current one.
class _CoverPlayButton extends StatelessWidget {
  final Track track;
  final List<Track> queue;
  final String source;

  const _CoverPlayButton({
    required this.track,
    required this.queue,
    required this.source,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return BlocSelector<PlayerBloc, PlayerState, (bool, bool)>(
      selector: (state) {
        final isCurrent = state.currentTrack?.id == track.id;
        return (isCurrent, isCurrent && state.isPlaying);
      },
      builder: (context, value) {
        final (isCurrent, isPlaying) = value;
        return SpringPress(
          tooltip: isPlaying ? 'Pause' : 'Play ${track.title}',
          onTap: () {
            final bloc = context.read<PlayerBloc>();
            if (isCurrent) {
              bloc.add(const TogglePlayPauseRequested());
            } else {
              bloc.add(PlayTrackRequested(track, queue: queue, source: source));
            }
          },
          builder: (context, press) {
            final p = press.clamp(0.0, 1.0);
            final bg = isCurrent
                ? colorScheme.primary
                : colorScheme.secondaryContainer;
            final fg = isCurrent
                ? colorScheme.onPrimary
                : colorScheme.onSecondaryContainer;
            return Transform.scale(
              scale: 1 - 0.12 * press,
              child: AnimatedContainer(
                duration: AppMotion.quick,
                curve: AppMotion.emphasized,
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(lerpDouble(18, 11, p)!),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF000000)
                          .withValues(alpha: 0.14 * (1 - 0.6 * p)),
                      blurRadius: 6 * (1 - 0.5 * p),
                      offset: Offset(0, 2 * (1 - 0.6 * p)),
                      spreadRadius: -1,
                    ),
                  ],
                ),
                child: AnimatedSwitcher(
                  duration: AppMotion.quick,
                  transitionBuilder: (child, animation) =>
                      ScaleTransition(scale: animation, child: child),
                  child: Icon(
                    isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    key: ValueKey(isPlaying),
                    size: 22,
                    color: fg,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
