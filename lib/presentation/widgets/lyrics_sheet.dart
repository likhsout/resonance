import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/app_theme.dart';
import '../../data/lyrics_service.dart';
import '../../domain/lyrics.dart';
import '../../domain/track.dart';
import '../blocs/player_bloc.dart';
import '../blocs/player_event.dart';
import '../blocs/position_cubit.dart';
import 'expressive/expressive.dart';

/// Material 3 Expressive synchronized lyrics sheet with live auto-scroll
/// and tap-line-to-seek functionality.
class LyricsSheet extends StatefulWidget {
  final Track track;

  const LyricsSheet({super.key, required this.track});

  static void show(BuildContext context, Track track) {
    showExpressiveModalSheet(
      context: context,
      builder: (ctx) => LyricsSheet(track: track),
    );
  }

  @override
  State<LyricsSheet> createState() => _LyricsSheetState();
}

class _LyricsSheetState extends State<LyricsSheet> {
  final LyricsService _lyricsService = const LyricsService();
  final ScrollController _scrollController = ScrollController();

  Lyrics? _lyrics;
  bool _isLoading = true;
  int _lastActiveIndex = -1;

  @override
  void initState() {
    super.initState();
    _loadLyrics();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadLyrics() async {
    final lyrics = await _lyricsService.loadLyricsForTrack(widget.track);
    if (mounted) {
      setState(() {
        _lyrics = lyrics;
        _isLoading = false;
      });
    }
  }

  void _scrollToActiveIndex(int index, double screenHeight) {
    if (index == _lastActiveIndex || !_scrollController.hasClients) return;
    _lastActiveIndex = index;

    const itemHeight = 52.0;
    final targetOffset = (index * itemHeight) - (screenHeight * 0.35);
    final clampedOffset = targetOffset.clamp(
      0.0,
      _scrollController.position.maxScrollExtent,
    );

    _scrollController.animateTo(
      clampedOffset,
      duration: AppMotion.medium,
      curve: AppMotion.emphasized,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final mediaQuery = MediaQuery.of(context);

    return ExpressiveSheet(
      scrollable: false,
      bodyPadding: EdgeInsets.zero,
      header: Row(
        children: [
          ExpressivePolygonBadge(
            icon: Icons.lyrics_rounded,
            size: 40,
            iconSize: 20,
            backgroundColor: colorScheme.primaryContainer,
            foregroundColor: colorScheme.onPrimaryContainer,
          ),
          const SizedBox(width: 12),
          Text('Lyrics', style: theme.textTheme.titleLarge),
          const Spacer(),
          if (_lyrics?.isSynchronized ?? false)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(AppShapes.badge * 2),
              ),
              child: Text(
                'SYNCHRONIZED',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onPrimaryContainer,
                  letterSpacing: 0.8,
                ),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator()),
            )
          : _lyrics == null || _lyrics!.lines.isEmpty
          ? const ExpressiveEmptyState(
              icon: Icons.subtitles_off_rounded,
              title: 'No Offline Lyrics Found',
              message: 'Place a .lrc file in the same folder as the audio track with the same filename to enable synchronized karaoke lyrics.',
            )
          : BlocBuilder<PositionCubit, PositionState>(
              buildWhen: (prev, curr) =>
                  (prev.positionMs / 300).floor() !=
                  (curr.positionMs / 300).floor(),
              builder: (context, positionState) {
                final activeIndex = _lyrics!.findActiveIndex(
                  positionState.positionMs,
                );
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _scrollToActiveIndex(activeIndex, mediaQuery.size.height);
                });

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 20,
                  ),
                  itemCount: _lyrics!.lines.length,
                  itemBuilder: (context, index) {
                    final line = _lyrics!.lines[index];
                    final isActive = index == activeIndex;

                    return InkWell(
                      borderRadius: BorderRadius.circular(AppShapes.row),
                      onTap: () {
                        context.read<PlayerBloc>().add(
                          SeekRequested(
                            Duration(milliseconds: line.timestampMs),
                          ),
                        );
                      },
                      child: AnimatedContainer(
                        duration: AppMotion.quick,
                        curve: AppMotion.emphasized,
                        padding: const EdgeInsets.symmetric(
                          vertical: 10,
                          horizontal: 12,
                        ),
                        decoration: BoxDecoration(
                          color: isActive
                              ? colorScheme.primaryContainer.withValues(
                                  alpha: 0.4,
                                )
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(
                            AppShapes.artwork,
                          ),
                        ),
                        child: Text(
                          line.text,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontSize: isActive ? 20 : 16,
                            fontWeight: isActive
                                ? FontWeight.w700
                                : FontWeight.w400,
                            color: isActive
                                ? colorScheme.primary
                                : colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
