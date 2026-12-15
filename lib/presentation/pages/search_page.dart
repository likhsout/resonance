import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/plural.dart';
import '../../core/theme/app_theme.dart';
import '../blocs/library_bloc.dart';
import '../blocs/library_state.dart';
import '../blocs/player_bloc.dart';
import '../blocs/player_event.dart';
import '../widgets/expressive/expressive.dart';
import '../widgets/track_tile.dart';

enum SearchFilterCategory { all, tracks, artists, albums }

/// Material 3 Expressive unified local search page.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _controller = TextEditingController();
  SearchFilterCategory _category = SearchFilterCategory.all;
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bottomSafe = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<LibraryBloc, LibraryState>(
          builder: (context, libState) {
            final allTracks = libState.visibleTracks;

            final q = _query.trim().toLowerCase();
            final results = allTracks.where((track) {
              if (q.isEmpty) return true;
              switch (_category) {
                case SearchFilterCategory.all:
                  return track.title.toLowerCase().contains(q) ||
                      track.artist.toLowerCase().contains(q) ||
                      track.album.toLowerCase().contains(q);
                case SearchFilterCategory.tracks:
                  return track.title.toLowerCase().contains(q);
                case SearchFilterCategory.artists:
                  return track.artist.toLowerCase().contains(q);
                case SearchFilterCategory.albums:
                  return track.album.toLowerCase().contains(q);
              }
            }).toList();

            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
                    child: Text('Search', style: theme.textTheme.displayLarge),
                  ),
                ),

                // Search Bar Input
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Container(
                      decoration: AppDepth.cardDecoration(
                        colorScheme,
                        borderRadius: BorderRadius.circular(AppShapes.row),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 2,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.search_rounded,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _controller,
                              decoration: InputDecoration(
                                hintText: 'Search songs, artists, albums...',
                                border: InputBorder.none,
                                hintStyle: theme.textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              style: theme.textTheme.bodyLarge,
                              onChanged: (val) {
                                setState(() => _query = val);
                              },
                            ),
                          ),
                          if (_query.isNotEmpty)
                            IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 20),
                              onPressed: () {
                                _controller.clear();
                                setState(() => _query = '');
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Category Filter Pills
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildFilterChip('All', SearchFilterCategory.all),
                          const SizedBox(width: 8),
                          _buildFilterChip(
                            'Songs',
                            SearchFilterCategory.tracks,
                          ),
                          const SizedBox(width: 8),
                          _buildFilterChip(
                            'Artists',
                            SearchFilterCategory.artists,
                          ),
                          const SizedBox(width: 8),
                          _buildFilterChip(
                            'Albums',
                            SearchFilterCategory.albums,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                if (_query.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(22, 4, 22, 8),
                      child: Text(
                        '${countLabel(results.length, 'result')} found',
                        style: theme.textTheme.labelMedium,
                      ),
                    ),
                  ),

                if (results.isEmpty && _query.isNotEmpty)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.only(top: 32),
                      child: ExpressiveEmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'No matching tracks found',
                        message: 'Try checking the spelling or searching another category.',
                      ),
                    ),
                  )
                else
                  SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final track = results[index];
                      final tile = TrackTile(
                        track: track,
                        onTap: () {
                          context.read<PlayerBloc>().add(
                            PlayTrackRequested(
                              track,
                              queue: results,
                              source: 'Search',
                            ),
                          );
                        },
                      );
                      return index < 8
                          ? ExpressiveEntrance(index: index, child: tile)
                          : tile;
                    }, childCount: results.length),
                  ),

                SliverToBoxAdapter(child: SizedBox(height: 150 + bottomSafe)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, SearchFilterCategory category) {
    final isSelected = _category == category;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return FilterChip(
      selected: isSelected,
      label: Text(label),
      labelStyle: theme.textTheme.labelLarge?.copyWith(
        color: isSelected ? colorScheme.onPrimary : colorScheme.onSurface,
      ),
      selectedColor: colorScheme.primary,
      backgroundColor: AppColors.cardColor(colorScheme),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppShapes.row),
      ),
      side: BorderSide(
        color: isSelected
            ? Colors.transparent
            : AppDepth.cardBorderColor(colorScheme.brightness),
      ),
      onSelected: (_) {
        setState(() => _category = category);
      },
    );
  }
}
