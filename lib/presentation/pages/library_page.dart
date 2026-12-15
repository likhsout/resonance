import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:on_audio_query/on_audio_query.dart';

import '../../core/permission_helper.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/navigation_enums.dart';
import '../../domain/playlist.dart';
import '../../domain/track.dart';
import '../blocs/favorites_cubit.dart';
import '../blocs/library_bloc.dart';
import '../blocs/library_event.dart';
import '../blocs/library_state.dart';
import '../blocs/player_bloc.dart';
import '../blocs/player_event.dart';
import '../blocs/player_state.dart';
import '../blocs/playlist_cubit.dart';
import '../widgets/expressive/expressive.dart';
import '../widgets/fast_scroller.dart';
import '../widgets/track_tile.dart';
import '../../core/plural.dart';

class LibraryPage extends StatefulWidget {
  final String? initialCategory;

  const LibraryPage({super.key, this.initialCategory});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> with WidgetsBindingObserver {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isSearching = false;
  bool _isSelecting = false;
  final Set<String> _selectedTrackIds = {};
  LibrarySegment _currentSegment = LibrarySegment.songs;
  LibraryBloc? _libraryBloc;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _libraryBloc = context.read<LibraryBloc>();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final status = context.read<LibraryBloc>().state.status;
      if (status == LibraryStatus.permissionDenied ||
          status == LibraryStatus.empty) {
        context.read<LibraryBloc>().add(const LoadLibraryEvent());
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_searchController.text.isNotEmpty) {
      _libraryBloc?.add(const SearchQueryChangedEvent(''));
    }
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Set<String>? _watchFavoriteIds(BuildContext context) {
    try {
      return context.watch<FavoritesCubit>().state;
    } catch (_) {
      return null;
    }
  }

  List<Track> _resolveTracks(LibraryState state, Set<String>? liveFavIds) {
    if (state.activeCategory != 'Favorites' || liveFavIds == null) {
      return state.filteredTracks;
    }
    final q = state.searchQuery.trim().toLowerCase();
    return state.visibleTracks.where((t) {
      if (!liveFavIds.contains(t.id)) return false;
      if (q.isEmpty) return true;
      return t.title.toLowerCase().contains(q) ||
          t.artist.toLowerCase().contains(q) ||
          t.album.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);
    final effectiveCategory = widget.initialCategory ?? 'Tracks';

    String pageTitle = 'Library';
    if (widget.initialCategory == 'Folders') {
      pageTitle = 'Folders';
    } else if (widget.initialCategory == 'Playlists') {
      pageTitle = 'Playlists';
    }

    return PopScope(
      canPop: !_isSelecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isSelecting) {
          setState(() {
            _isSelecting = false;
            _selectedTrackIds.clear();
          });
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: _isSelecting
              ? IconButton(
                  icon: const Icon(Icons.close_rounded),
                  tooltip: 'Cancel selection',
                  onPressed: () {
                    setState(() {
                      _isSelecting = false;
                      _selectedTrackIds.clear();
                    });
                  },
                )
              : null,
          title: _isSelecting
              ? Text('${_selectedTrackIds.length} selected')
              : _isSearching
              ? TextField(
                  controller: _searchController,
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText: 'Search songs, artists, albums...',
                    border: InputBorder.none,
                    hintStyle: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  style: theme.textTheme.titleMedium,
                  onChanged: (query) {
                    context.read<LibraryBloc>().add(
                      SearchQueryChangedEvent(query),
                    );
                  },
                )
              : Text(pageTitle),
          actions: _isSelecting
              ? [
                  BlocBuilder<LibraryBloc, LibraryState>(
                    builder: (context, libState) {
                      final visible = _resolveTracks(
                        libState,
                        _watchFavoriteIds(context),
                      );
                      final allSelected =
                          visible.isNotEmpty &&
                          visible.every(
                            (t) => _selectedTrackIds.contains(t.id),
                          );
                      return IconButton(
                        icon: Icon(
                          allSelected
                              ? Icons.deselect_rounded
                              : Icons.select_all_rounded,
                        ),
                        tooltip: allSelected ? 'Clear selection' : 'Select all',
                        onPressed: visible.isEmpty
                            ? null
                            : () {
                                setState(() {
                                  if (allSelected) {
                                    _selectedTrackIds.clear();
                                  } else {
                                    _selectedTrackIds
                                      ..clear()
                                      ..addAll(visible.map((t) => t.id));
                                  }
                                });
                              },
                      );
                    },
                  ),
                  BlocBuilder<LibraryBloc, LibraryState>(
                    builder: (context, libState) {
                      final selectedTracks = _resolveTracks(
                        libState,
                        _watchFavoriteIds(context),
                      ).where((t) => _selectedTrackIds.contains(t.id)).toList();
                      return IconButton(
                        icon: const Icon(Icons.playlist_add_rounded),
                        tooltip: 'Add to Playlist',
                        onPressed: selectedTracks.isEmpty
                            ? null
                            : () => _showBatchAddToPlaylistSheet(
                                context,
                                selectedTracks,
                              ),
                      );
                    },
                  ),
                ]
              : [
                  if (effectiveCategory == 'Tracks' &&
                      _currentSegment == LibrarySegment.songs)
                    IconButton(
                      icon: const Icon(Icons.checklist_rounded),
                      tooltip: 'Select multiple songs',
                      onPressed: () {
                        setState(() {
                          _isSelecting = true;
                          _selectedTrackIds.clear();
                        });
                      },
                    ),
                  IconButton(
                    icon: Icon(
                      _isSearching ? Icons.close_rounded : Icons.search_rounded,
                    ),
                    onPressed: () {
                      setState(() {
                        if (_isSearching) {
                          _isSearching = false;
                          _searchController.clear();
                          context.read<LibraryBloc>().add(
                            const SearchQueryChangedEvent(''),
                          );
                        } else {
                          _isSearching = true;
                        }
                      });
                    },
                  ),
                  BlocBuilder<LibraryBloc, LibraryState>(
                    buildWhen: (prev, curr) =>
                        prev.sortOption != curr.sortOption,
                    builder: (context, state) {
                      return PopupMenuButton<TrackSortOption>(
                        icon: const Icon(Icons.sort_rounded),
                        tooltip: 'Sort Songs',
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppShapes.row),
                        ),
                        initialValue: state.sortOption,
                        onSelected: (option) {
                          context.read<LibraryBloc>().add(
                            ChangeSortOptionEvent(option),
                          );
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(
                            value: TrackSortOption.titleAsc,
                            child: Text('Title (A-Z)'),
                          ),
                          PopupMenuItem(
                            value: TrackSortOption.titleDesc,
                            child: Text('Title (Z-A)'),
                          ),
                          PopupMenuItem(
                            value: TrackSortOption.artistAsc,
                            child: Text('Artist (A-Z)'),
                          ),
                          PopupMenuItem(
                            value: TrackSortOption.durationDesc,
                            child: Text('Duration (Longest)'),
                          ),
                          PopupMenuItem(
                            value: TrackSortOption.dateAddedDesc,
                            child: Text('Recently Added'),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(width: 4),
                ],
        ),
        body: Column(
          children: [
            if (effectiveCategory == 'Tracks' && !_isSearching)
              BlocBuilder<LibraryBloc, LibraryState>(
                buildWhen: (prev, curr) =>
                    prev.activeCategory != curr.activeCategory ||
                    prev.filteredTracks.length != curr.filteredTracks.length,
                builder: (context, state) {
                  final isFavActive = state.activeCategory == 'Favorites';
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 4.0,
                    ),
                    child: Row(
                      children: [
                        SegmentedButton<LibrarySegment>(
                          segments: const [
                            ButtonSegment(
                              value: LibrarySegment.songs,
                              label: Text('Songs'),
                              icon: Icon(Icons.music_note_rounded, size: 16),
                            ),
                            ButtonSegment(
                              value: LibrarySegment.albums,
                              label: Text('Albums'),
                              icon: Icon(Icons.album_rounded, size: 16),
                            ),
                            ButtonSegment(
                              value: LibrarySegment.artists,
                              label: Text('Artists'),
                              icon: Icon(Icons.person_rounded, size: 16),
                            ),
                            ButtonSegment(
                              value: LibrarySegment.playlists,
                              label: Text('Playlists'),
                              icon: Icon(Icons.queue_music_rounded, size: 16),
                            ),
                            ButtonSegment(
                              value: LibrarySegment.folders,
                              label: Text('Folders'),
                              icon: Icon(Icons.folder_rounded, size: 16),
                            ),
                          ],
                          selected: {_currentSegment},
                          showSelectedIcon: false,
                          style: const ButtonStyle(
                            visualDensity: VisualDensity.compact,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onSelectionChanged: (selected) {
                            final next = selected.first;
                            setState(() {
                              _currentSegment = next;
                              if (next != LibrarySegment.songs) {
                                _isSelecting = false;
                                _selectedTrackIds.clear();
                              }
                              if (_isSearching &&
                                  (next == LibrarySegment.playlists ||
                                      next == LibrarySegment.folders)) {
                                _isSearching = false;
                                _searchController.clear();
                                context.read<LibraryBloc>().add(
                                  const SearchQueryChangedEvent(''),
                                );
                              }
                            });
                          },
                        ),
                        const SizedBox(width: 10),
                        FilterChip(
                          selected: isFavActive,
                          visualDensity: VisualDensity.compact,
                          avatar: Icon(
                            isFavActive
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            size: 16,
                            color: isFavActive
                                ? semantic.favorite
                                : colorScheme.onSurfaceVariant,
                          ),
                          label: const Text('Favorites'),
                          onSelected: (selected) {
                            context.read<LibraryBloc>().add(
                              FilterCategoryEvent(
                                selected ? 'Favorites' : 'Tracks',
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  );
                },
              ),
            Expanded(
              child: BlocBuilder<LibraryBloc, LibraryState>(
                builder: (context, state) {
                  return switch (state.status) {
                    LibraryStatus.initial || LibraryStatus.loading =>
                      const Center(child: CircularProgressIndicator()),
                    LibraryStatus.permissionDenied =>
                      _buildPermissionDeniedView(context),
                    LibraryStatus.empty => _buildEmptyStateView(context),
                    LibraryStatus.error => _buildErrorView(
                      context,
                      state.errorMessage,
                    ),
                    LibraryStatus.loaded => switch (effectiveCategory) {
                      'Folders' => _buildFolderListView(
                        context,
                        state.visibleTracks,
                      ),
                      'Playlists' => _buildPlaylistsView(
                        context,
                        state.visibleTracks,
                      ),
                      _ => switch (_currentSegment) {
                        LibrarySegment.playlists => _buildPlaylistsView(
                          context,
                          state.visibleTracks,
                        ),
                        LibrarySegment.folders => _buildFolderListView(
                          context,
                          state.visibleTracks,
                        ),
                        LibrarySegment.albums => _buildAlbumsGridView(
                          context,
                          _resolveTracks(state, _watchFavoriteIds(context)),
                        ),
                        LibrarySegment.artists => _buildArtistsListView(
                          context,
                          _resolveTracks(state, _watchFavoriteIds(context)),
                        ),
                        LibrarySegment.songs => _buildTrackListView(
                          context,
                          _resolveTracks(state, _watchFavoriteIds(context)),
                        ),
                      },
                    },
                  };
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrackListView(BuildContext context, List<Track> tracks) {
    if (tracks.isEmpty) {
      return const ExpressiveEmptyState(
        icon: Icons.music_off_rounded,
        title: 'No songs match your search',
        message: 'Try clearing your search or category filter.',
      );
    }

    final bottomSafe = MediaQuery.of(context).padding.bottom;

    return BlocBuilder<PlayerBloc, PlayerState>(
      buildWhen: (prev, curr) =>
          prev.currentTrack != curr.currentTrack ||
          prev.isPlaying != curr.isPlaying,
      builder: (context, playerState) {
        final hasMiniPlayer = playerState.currentTrack != null;
        final bottomPadding = (hasMiniPlayer ? 156.0 : 96.0) + bottomSafe;

        return RefreshIndicator(
          onRefresh: () async {
            context.read<LibraryBloc>().add(const RefreshLibraryEvent());
          },
          child: FastScroller(
            controller: _scrollController,
            tracks: tracks,
            itemExtent: 72.0,
            child: ListView.builder(
              controller: _scrollController,
              padding: EdgeInsets.only(bottom: bottomPadding, top: 4),
              itemCount: tracks.length,
              itemExtent: 72.0,
              itemBuilder: (context, index) {
                final track = tracks[index];
                final isCurrent = playerState.currentTrack?.id == track.id;

                final tile = TrackTile(
                  track: track,
                  isPlaying: isCurrent && playerState.isPlaying,
                  selectionMode: _isSelecting,
                  isSelected: _selectedTrackIds.contains(track.id),
                  onTap: () {
                    if (_isSelecting) {
                      setState(() {
                        if (!_selectedTrackIds.remove(track.id)) {
                          _selectedTrackIds.add(track.id);
                        }
                      });
                      return;
                    }
                    context.read<PlayerBloc>().add(
                      PlayTrackRequested(
                        track,
                        queue: tracks,
                        source: 'All songs',
                      ),
                    );
                  },
                );
                return index < 8
                    ? ExpressiveEntrance(index: index, child: tile)
                    : tile;
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildFolderListView(BuildContext context, List<Track> tracks) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bottomSafe = MediaQuery.of(context).padding.bottom;

    final folderMap = <String, List<Track>>{};
    for (final track in tracks) {
      final raw = track.uri.startsWith('file://')
          ? track.uri.replaceFirst('file://', '')
          : track.uri;
      final segments = raw.split('/');
      final folderName = segments.length > 1
          ? segments[segments.length - 2]
          : 'Music';
      folderMap.putIfAbsent(folderName, () => []).add(track);
    }

    final folderNames = folderMap.keys.toList()..sort();

    return BlocBuilder<PlayerBloc, PlayerState>(
      buildWhen: (prev, curr) =>
          (prev.currentTrack == null) != (curr.currentTrack == null),
      builder: (context, playerState) {
        final bottomPadding =
            (playerState.currentTrack != null ? 156.0 : 96.0) + bottomSafe;

        return ListView.separated(
          padding: EdgeInsets.only(
            bottom: bottomPadding,
            top: 8,
            left: 16,
            right: 16,
          ),
          itemCount: folderNames.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppShapes.space8),
          itemBuilder: (context, index) {
            final folder = folderNames[index];
            final folderTracks = folderMap[folder] ?? [];

            return ExpressivePressable(
              borderRadius: BorderRadius.circular(AppShapes.row),
              elevated: true,
              onTap: () => _openFolderDetails(context, folder, folderTracks),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                leading: ExpressivePolygonBadge(
                  icon: Icons.folder_rounded,
                  size: 44,
                  iconSize: 22,
                  backgroundColor: colorScheme.primaryContainer,
                  foregroundColor: colorScheme.onPrimaryContainer,
                ),
                title: Text(folder, style: theme.textTheme.titleMedium),
                subtitle: Text(
                  countLabel(folderTracks.length, 'track'),
                  style: theme.textTheme.bodySmall,
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.play_circle_fill_rounded, size: 36),
                  color: colorScheme.primary,
                  onPressed: () {
                    if (folderTracks.isNotEmpty) {
                      context.read<PlayerBloc>().add(
                        PlayTrackRequested(
                          folderTracks.first,
                          queue: folderTracks,
                          source: folder,
                        ),
                      );
                    }
                  },
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openFolderDetails(
    BuildContext context,
    String folderName,
    List<Track> tracks,
  ) {
    _openTrackCollectionSheet(
      context: context,
      icon: Icons.folder_rounded,
      title: folderName,
      tracks: tracks,
      emptyMessage: 'This folder has no songs',
    );
  }

  Widget _buildAlbumsGridView(BuildContext context, List<Track> tracks) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bottomSafe = MediaQuery.of(context).padding.bottom;

    final albumMap = <String, List<Track>>{};
    for (final track in tracks) {
      final albumName = track.album.trim().isNotEmpty
          ? track.album.trim()
          : 'Unknown Album';
      albumMap.putIfAbsent(albumName, () => []).add(track);
    }

    final albumNames = albumMap.keys.toList()..sort();

    return BlocBuilder<PlayerBloc, PlayerState>(
      buildWhen: (prev, curr) =>
          (prev.currentTrack == null) != (curr.currentTrack == null),
      builder: (context, playerState) {
        final bottomPadding =
            (playerState.currentTrack != null ? 156.0 : 96.0) + bottomSafe;

        return GridView.builder(
          padding: EdgeInsets.only(
            bottom: bottomPadding,
            top: 12,
            left: 16,
            right: 16,
          ),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 0.78,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
          ),
          itemCount: albumNames.length,
          itemBuilder: (context, index) {
            final album = albumNames[index];
            final albumTracks = albumMap[album] ?? [];
            final representativeTrack = albumTracks.first;

            final card = ExpressivePressable(
              borderRadius: BorderRadius.circular(AppShapes.featureTile),
              elevated: true,
              padding: const EdgeInsets.all(10),
              onTap: () => _openAlbumDetails(context, album, albumTracks),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppShapes.artwork),
                      child: QueryArtworkWidget(
                        id: int.tryParse(representativeTrack.id) ?? 0,
                        type: ArtworkType.AUDIO,
                        size: 300,
                        quality: 85,
                        keepOldArtwork: true,
                        nullArtworkWidget: Container(
                          color: colorScheme.surfaceContainerHigh,
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.album_rounded,
                            size: 48,
                            color: colorScheme.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    album,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${countLabel(albumTracks.length, 'track')} • ${representativeTrack.artist}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            );
            return index < 8
                ? ExpressiveEntrance(index: index, child: card)
                : card;
          },
        );
      },
    );
  }

  void _openAlbumDetails(
    BuildContext context,
    String albumName,
    List<Track> tracks,
  ) {
    _openTrackCollectionSheet(
      context: context,
      icon: Icons.album_rounded,
      title: albumName,
      tracks: tracks,
      emptyMessage: 'This album has no songs',
    );
  }

  Widget _buildArtistsListView(BuildContext context, List<Track> tracks) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bottomSafe = MediaQuery.of(context).padding.bottom;

    final artistMap = <String, List<Track>>{};
    for (final track in tracks) {
      final artistName = track.artist.trim().isNotEmpty
          ? track.artist.trim()
          : 'Unknown Artist';
      artistMap.putIfAbsent(artistName, () => []).add(track);
    }

    final artistNames = artistMap.keys.toList()..sort();

    return BlocBuilder<PlayerBloc, PlayerState>(
      buildWhen: (prev, curr) =>
          (prev.currentTrack == null) != (curr.currentTrack == null),
      builder: (context, playerState) {
        final bottomPadding =
            (playerState.currentTrack != null ? 156.0 : 96.0) + bottomSafe;

        return ListView.separated(
          padding: EdgeInsets.only(
            bottom: bottomPadding,
            top: 8,
            left: 16,
            right: 16,
          ),
          itemCount: artistNames.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppShapes.space8),
          itemBuilder: (context, index) {
            final artist = artistNames[index];
            final artistTracks = artistMap[artist] ?? [];
            final representativeTrack = artistTracks.first;

            return ExpressivePressable(
              borderRadius: BorderRadius.circular(AppShapes.row),
              elevated: true,
              onTap: () => _openArtistDetails(context, artist, artistTracks),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                leading: ClipOval(
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: QueryArtworkWidget(
                      id: int.tryParse(representativeTrack.id) ?? 0,
                      type: ArtworkType.AUDIO,
                      size: 200,
                      quality: 80,
                      keepOldArtwork: true,
                      nullArtworkWidget: Container(
                        color: colorScheme.secondaryContainer,
                        child: Icon(
                          Icons.person_rounded,
                          color: colorScheme.onSecondaryContainer,
                        ),
                      ),
                    ),
                  ),
                ),
                title: Text(artist, style: theme.textTheme.titleMedium),
                subtitle: Text(
                  countLabel(artistTracks.length, 'song'),
                  style: theme.textTheme.bodySmall,
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.play_circle_fill_rounded, size: 34),
                  color: colorScheme.primary,
                  onPressed: () {
                    context.read<PlayerBloc>().add(
                      PlayTrackRequested(
                        artistTracks.first,
                        queue: artistTracks,
                        source: artist,
                      ),
                    );
                  },
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openArtistDetails(
    BuildContext context,
    String artistName,
    List<Track> tracks,
  ) {
    _openTrackCollectionSheet(
      context: context,
      icon: Icons.person_rounded,
      title: artistName,
      tracks: tracks,
      emptyMessage: 'No songs found for this artist',
    );
  }

  Widget _buildPlaylistsView(
    BuildContext context, [
    List<Track> allTracks = const [],
  ]) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bottomSafe = MediaQuery.of(context).padding.bottom;

    final favorites = allTracks.where((t) => t.isFavorite).toList();
    final recentlyAdded = List<Track>.from(allTracks);
    final discoveryMix = List<Track>.from(allTracks);

    return BlocBuilder<PlaylistCubit, PlaylistState>(
      builder: (context, playlistState) {
        final playlists = playlistState.playlists;

        return BlocBuilder<PlayerBloc, PlayerState>(
          buildWhen: (prev, curr) =>
              (prev.currentTrack == null) != (curr.currentTrack == null),
          builder: (context, playerState) {
            final bottomPadding =
                (playerState.currentTrack != null ? 156.0 : 96.0) + bottomSafe;

            return ListView(
              padding: EdgeInsets.only(
                bottom: bottomPadding,
                top: 8,
                left: 16,
                right: 16,
              ),
              children: [
                const ExpressiveSectionHeader(
                  title: 'Smart Mixes',
                  padding: EdgeInsets.only(left: 4, bottom: 10),
                ),
                SizedBox(
                  height: 114,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _buildSmartMixCard(
                        context,
                        title: 'Heavy Rotation',
                        subtitle: countLabel(favorites.length, 'song'),
                        icon: Icons.local_fire_department_rounded,
                        gradientColors: [
                          colorScheme.primary,
                          colorScheme.primaryContainer,
                        ],
                        onTap: () {
                          _openPlaylistDetails(
                            context,
                            Playlist(
                              id: 'smart_favorites',
                              name: 'Heavy Rotation',
                              tracks: favorites.isNotEmpty
                                  ? favorites
                                  : allTracks.take(20).toList(),
                              createdAt: 0,
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 12),
                      _buildSmartMixCard(
                        context,
                        title: 'Recently Added',
                        subtitle: countLabel(
                          recentlyAdded.take(30).length,
                          'song',
                        ),
                        icon: Icons.history_rounded,
                        gradientColors: [
                          colorScheme.secondary,
                          colorScheme.secondaryContainer,
                        ],
                        onTap: () {
                          _openPlaylistDetails(
                            context,
                            Playlist(
                              id: 'smart_recent',
                              name: 'Recently Added',
                              tracks: recentlyAdded.take(30).toList(),
                              createdAt: 0,
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 12),
                      _buildSmartMixCard(
                        context,
                        title: 'Discovery Mix',
                        subtitle: countLabel(
                          discoveryMix.take(25).length,
                          'song',
                        ),
                        icon: Icons.auto_awesome_rounded,
                        gradientColors: [
                          colorScheme.tertiary,
                          colorScheme.tertiaryContainer,
                        ],
                        onTap: () {
                          _openPlaylistDetails(
                            context,
                            Playlist(
                              id: 'smart_discovery',
                              name: 'Discovery Mix',
                              tracks: (discoveryMix..shuffle())
                                  .take(25)
                                  .toList(),
                              createdAt: 0,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                ExpressiveSectionHeader(
                  title: 'Custom Playlists',
                  padding: const EdgeInsets.only(left: 4, bottom: 6),
                  trailing: TextButton.icon(
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Create'),
                    onPressed: () => _showCreatePlaylistDialog(context),
                  ),
                ),

                if (playlists.isEmpty)
                  const ExpressiveEmptyState(
                    icon: Icons.queue_music_rounded,
                    title: 'No custom playlists yet',
                    message: 'Tap Create above to build your own mix.',
                  )
                else
                  ExpressiveGroupedList(
                    elevated: true,
                    items: playlists.map((p) {
                      return ExpressiveGroupedItem(
                        onTap: () => _openPlaylistDetails(context, p),
                        child: ListTile(
                          leading: ExpressivePolygonBadge(
                            icon: Icons.queue_music_rounded,
                            size: 42,
                            iconSize: 20,
                            backgroundColor: colorScheme.secondaryContainer,
                            foregroundColor: colorScheme.onSecondaryContainer,
                          ),
                          title: Text(
                            p.name,
                            style: theme.textTheme.titleSmall,
                          ),
                          subtitle: Text(
                            countLabel(p.tracks.length, 'song'),
                            style: theme.textTheme.bodySmall,
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (p.tracks.isNotEmpty)
                                IconButton(
                                  icon: const Icon(
                                    Icons.play_circle_fill_rounded,
                                    size: 32,
                                  ),
                                  color: colorScheme.primary,
                                  onPressed: () {
                                    context.read<PlayerBloc>().add(
                                      PlayTrackRequested(
                                        p.tracks.first,
                                        queue: p.tracks,
                                        source: p.name,
                                      ),
                                    );
                                  },
                                ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 20,
                                ),
                                onPressed: () {
                                  context.read<PlaylistCubit>().deletePlaylist(
                                    p.id,
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildSmartMixCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Color> gradientColors,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final fg = AppColors.onColorFor(gradientColors.first);

    return ExpressivePressable(
      borderRadius: BorderRadius.circular(AppShapes.featureTile),
      elevated: true,
      customShadows: AppDepth.cardShadow(
        theme.brightness,
        tint: theme.colorScheme.primary,
      ),
      onTap: onTap,
      child: Container(
        width: 144,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: gradientColors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(AppShapes.featureTile),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: fg.withValues(alpha: 0.16),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: fg, size: 20),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(color: fg),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: fg.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showCreatePlaylistDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        title: const Text('Create Playlist'),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppShapes.dialog),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Playlist name',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dlgCtx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final name = controller.text.trim();
              if (name.isNotEmpty) {
                await context.read<PlaylistCubit>().createPlaylist(name);
                if (context.mounted) {
                  Navigator.pop(dlgCtx);
                }
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _openPlaylistDetails(BuildContext context, Playlist playlist) {
    final isSmart = playlist.id.startsWith('smart_');
    _openTrackCollectionSheet(
      context: context,
      icon: Icons.queue_music_rounded,
      title: playlist.name,
      tracks: playlist.tracks,
      emptyMessage: 'This playlist has no songs yet',
      trailingAction: isSmart
          ? null
          : IconButton(
              icon: const Icon(Icons.playlist_add_rounded),
              tooltip: 'Add songs',
              onPressed: () {
                Navigator.pop(context);
                _showAddMultipleSongsToPlaylistSheet(context, playlist);
              },
            ),
    );
  }

  void _showBatchAddToPlaylistSheet(
    BuildContext context,
    List<Track> selectedTracks,
  ) {
    final playlistCubit = context.read<PlaylistCubit>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    showExpressiveModalSheet(
      context: context,
      builder: (ctx) => BlocProvider.value(
        value: playlistCubit,
        child: BlocBuilder<PlaylistCubit, PlaylistState>(
          builder: (context, pState) {
            final playlists = pState.playlists;
            return ExpressiveSheet(
              header: Row(
                children: [
                  ExpressivePolygonBadge(
                    icon: Icons.playlist_add_rounded,
                    size: 40,
                    iconSize: 20,
                    backgroundColor: colorScheme.primaryContainer,
                    foregroundColor: colorScheme.onPrimaryContainer,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Add ${countLabel(selectedTracks.length, 'song')} to…',
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
              body: ExpressiveGroupedList(
                elevated: false,
                items: [
                  ExpressiveGroupedItem(
                    onTap: () {
                      Navigator.pop(ctx);
                      _showCreatePlaylistAndAddTracksDialog(
                        context,
                        selectedTracks,
                      );
                    },
                    child: ListTile(
                      leading: Icon(
                        Icons.add_circle_outline_rounded,
                        color: colorScheme.primary,
                      ),
                      title: const Text('New Playlist'),
                      subtitle: const Text(
                        'Create a playlist with these songs',
                      ),
                    ),
                  ),
                  for (final p in playlists)
                    ExpressiveGroupedItem(
                      onTap: () async {
                        Navigator.pop(ctx);
                        await playlistCubit.addTracksToPlaylist(
                          p.id,
                          selectedTracks,
                        );
                        if (mounted) {
                          setState(() {
                            _isSelecting = false;
                            _selectedTrackIds.clear();
                          });
                        }
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Added ${countLabel(selectedTracks.length, 'song')} to "${p.name}"',
                              ),
                            ),
                          );
                        }
                      },
                      child: ListTile(
                        leading: Icon(
                          Icons.queue_music_rounded,
                          color: colorScheme.primary,
                        ),
                        title: Text(p.name),
                        subtitle: Text(countLabel(p.tracks.length, 'song')),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  void _showCreatePlaylistAndAddTracksDialog(
    BuildContext context,
    List<Track> selectedTracks,
  ) {
    final controller = TextEditingController();
    var submitted = false;
    showDialog(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        title: const Text('New Playlist'),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppShapes.dialog),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Playlist name',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dlgCtx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (submitted) return;
              final name = controller.text.trim();
              if (name.isEmpty) return;
              submitted = true;
              final cubit = context.read<PlaylistCubit>();
              final created = await cubit.createPlaylist(name);
              await cubit.addTracksToPlaylist(created.id, selectedTracks);
              if (mounted) {
                setState(() {
                  _isSelecting = false;
                  _selectedTrackIds.clear();
                });
              }
              if (context.mounted) {
                Navigator.pop(dlgCtx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Created "${created.name}" with ${countLabel(selectedTracks.length, 'song')}',
                    ),
                  ),
                );
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _showAddMultipleSongsToPlaylistSheet(
    BuildContext context,
    Playlist playlist,
  ) {
    final allTracks = context.read<LibraryBloc>().state.visibleTracks;
    final playlistCubit = context.read<PlaylistCubit>();
    showExpressiveModalSheet(
      context: context,
      builder: (ctx) => _MultiSelectTracksSheet(
        playlistName: playlist.name,
        allTracks: allTracks,
        existingIds: playlist.tracks.map((t) => t.id).toSet(),
        onAdd: (tracks) async {
          await playlistCubit.addTracksToPlaylist(playlist.id, tracks);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Added ${countLabel(tracks.length, 'song')} to "${playlist.name}"',
                ),
              ),
            );
          }
        },
      ),
    );
  }

  void _openTrackCollectionSheet({
    required BuildContext context,
    required IconData icon,
    required String title,
    required List<Track> tracks,
    required String emptyMessage,
    Widget? trailingAction,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    showExpressiveModalSheet(
      context: context,
      builder: (ctx) => ExpressiveSheet(
        scrollable: false,
        bodyPadding: EdgeInsets.zero,
        header: Row(
          children: [
            ExpressivePolygonBadge(
              icon: icon,
              size: 40,
              iconSize: 20,
              backgroundColor: colorScheme.primaryContainer,
              foregroundColor: colorScheme.onPrimaryContainer,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge,
              ),
            ),
            ?trailingAction,
            if (tracks.isNotEmpty)
              FilledButton.tonalIcon(
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Play All'),
                onPressed: () {
                  Navigator.pop(ctx);
                  context.read<PlayerBloc>().add(
                    PlayTrackRequested(
                      tracks.first,
                      queue: tracks,
                      source: title,
                    ),
                  );
                },
              ),
          ],
        ),
        body: tracks.isEmpty
            ? Padding(
                padding: const EdgeInsets.all(24),
                child: Center(child: Text(emptyMessage)),
              )
            : ListView.builder(
                shrinkWrap: true,
                itemCount: tracks.length,
                itemBuilder: (context, i) {
                  final t = tracks[i];
                  return TrackTile(
                    track: t,
                    isPlaying: false,
                    onTap: () {
                      Navigator.pop(ctx);
                      context.read<PlayerBloc>().add(
                        PlayTrackRequested(t, queue: tracks, source: title),
                      );
                    },
                  );
                },
              ),
      ),
    );
  }

  Widget _buildEmptyStateView(BuildContext context) {
    return ExpressiveEmptyState(
      icon: Icons.music_off_rounded,
      title: 'No Music Found',
      message: 'Resonance is 100% offline. Copy audio files (.mp3, .flac, .m4a, .wav) to your device storage to play them.',
      actionLabel: 'Scan Storage',
      actionIcon: Icons.refresh_rounded,
      onAction: () {
        context.read<LibraryBloc>().add(const RefreshLibraryEvent());
      },
    );
  }

  Widget _buildPermissionDeniedView(BuildContext context) {
    final semantic = AppSemanticColors.of(context);
    return ExpressiveEmptyState(
      icon: Icons.folder_shared_outlined,
      accentColor: semantic.warning,
      title: 'Storage Permission Required',
      message: 'To play offline audio, Resonance requires permission to read media files stored on your device.',
      actionLabel: 'Grant Permission',
      onAction: () async {
        final granted = await PermissionHelper.requestAudioPermission();
        if (granted && context.mounted) {
          context.read<LibraryBloc>().add(const LoadLibraryEvent());
        }
      },
    );
  }

  Widget _buildErrorView(BuildContext context, String? message) {
    final semantic = AppSemanticColors.of(context);
    return ExpressiveEmptyState(
      icon: Icons.error_outline_rounded,
      accentColor: semantic.danger,
      title: 'Failed to load library',
      message: message ?? 'Unknown storage error occurred',
      actionLabel: 'Try Again',
      onAction: () {
        context.read<LibraryBloc>().add(const LoadLibraryEvent());
      },
    );
  }
}

class _MultiSelectTracksSheet extends StatefulWidget {
  final String playlistName;
  final List<Track> allTracks;
  final Set<String> existingIds;
  final Future<void> Function(List<Track> tracks) onAdd;

  const _MultiSelectTracksSheet({
    required this.playlistName,
    required this.allTracks,
    required this.existingIds,
    required this.onAdd,
  });

  @override
  State<_MultiSelectTracksSheet> createState() =>
      _MultiSelectTracksSheetState();
}

class _MultiSelectTracksSheetState extends State<_MultiSelectTracksSheet> {
  final TextEditingController _filterController = TextEditingController();
  final Set<String> _pickedIds = {};
  String _query = '';

  @override
  void dispose() {
    _filterController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final available = widget.allTracks
        .where((t) => !widget.existingIds.contains(t.id))
        .where((t) {
          if (_query.isEmpty) return true;
          final q = _query.toLowerCase();
          return t.title.toLowerCase().contains(q) ||
              t.artist.toLowerCase().contains(q);
        })
        .toList();

    return ExpressiveSheet(
      scrollable: false,
      bodyPadding: EdgeInsets.zero,
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExpressivePolygonBadge(
                icon: Icons.playlist_add_rounded,
                size: 40,
                iconSize: 20,
                backgroundColor: colorScheme.primaryContainer,
                foregroundColor: colorScheme.onPrimaryContainer,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Add to ${widget.playlistName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge,
                ),
              ),
              FilledButton(
                onPressed: _pickedIds.isEmpty
                    ? null
                    : () async {
                        final chosen = widget.allTracks
                            .where((t) => _pickedIds.contains(t.id))
                            .toList();
                        Navigator.pop(context);
                        await widget.onAdd(chosen);
                      },
                child: Text(
                  _pickedIds.isEmpty ? 'Add' : 'Add (${_pickedIds.length})',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _filterController,
            decoration: InputDecoration(
              hintText: 'Filter songs…',
              prefixIcon: const Icon(Icons.search_rounded),
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppShapes.row),
              ),
            ),
            onChanged: (v) => setState(() => _query = v.trim()),
          ),
        ],
      ),
      body: available.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('No matching songs available')),
            )
          : ListView.builder(
              shrinkWrap: true,
              itemCount: available.length,
              itemBuilder: (context, index) {
                final track = available[index];
                final selected = _pickedIds.contains(track.id);
                return TrackTile(
                  track: track,
                  selectionMode: true,
                  isSelected: selected,
                  onTap: () {
                    setState(() {
                      if (!selected) {
                        _pickedIds.add(track.id);
                      } else {
                        _pickedIds.remove(track.id);
                      }
                    });
                  },
                );
              },
            ),
    );
  }
}
