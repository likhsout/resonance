import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/dynamic_theme_cubit.dart';
import '../../core/sleep_timer_service.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/navigation_enums.dart';
import '../../domain/playback_state.dart';
import '../blocs/favorites_cubit.dart';
import '../blocs/player_bloc.dart';
import '../blocs/player_event.dart';
import '../blocs/player_state.dart';
import '../blocs/position_cubit.dart';
import '../blocs/settings_bloc.dart';
import '../blocs/settings_event.dart';
import '../blocs/settings_state.dart';
import '../widgets/adaptive_artwork_card.dart';
import '../widgets/ambient_mesh_backdrop.dart';
import '../widgets/audio_quality_badge.dart';
import '../widgets/bouncy_control_pill.dart';
import '../widgets/expressive/expressive.dart';
import '../widgets/expressive_play_pause_button.dart';
import '../widgets/fluid_seek_bar.dart';
import '../widgets/lyrics_sheet.dart';
import '../widgets/marquee_text.dart';
import '../widgets/playback_speed_sheet.dart';
import '../widgets/queue_sheet.dart';
import '../widgets/sleep_timer_sheet.dart';
import '../widgets/stats_for_nerds_sheet.dart';
import '../widgets/stats_overlay_panel.dart';
import '../widgets/track_details_sheet.dart';
import '../widgets/vinyl_turntable_widget.dart';

/// Full-screen Material 3 Expressive Now Playing page with dynamic ambient
/// artwork mesh backdrop, audio quality badge ("Stats for Nerds"),
/// and expressive physics controls.
class NowPlayingPage extends StatefulWidget {
  final VoidCallback? onCollapse;

  const NowPlayingPage({super.key, this.onCollapse});

  @override
  State<NowPlayingPage> createState() => _NowPlayingPageState();
}

class _NowPlayingPageState extends State<NowPlayingPage> {
  NowPlayingSkin _currentSkin = NowPlayingSkin.adaptiveCard;
  bool _showHeartBurst = false;
  PageController? _pageController;
  bool _isSyncingPage = false;
  int _lastQueueLength = -1;

  /// Press amount of the play button, shared with its neighbours.
  final ValueNotifier<double> _playPress = ValueNotifier(0);

  @override
  void dispose() {
    _pageController?.dispose();
    _playPress.dispose();
    super.dispose();
  }

  PageController _ensurePageController(int initialIndex) {
    final safeIndex = initialIndex < 0 ? 0 : initialIndex;
    return _pageController ??= PageController(initialPage: safeIndex);
  }

  void _syncPageToState(PlayerState state) {
    if (state.queue.isEmpty) return;
    final target = state.currentIndex.clamp(0, state.queue.length - 1);
    final queueChanged =
        _lastQueueLength != -1 && _lastQueueLength != state.queue.length;
    _lastQueueLength = state.queue.length;

    final controller = _pageController;
    if (controller == null || !controller.hasClients) return;
    final currentPage = controller.page?.round() ?? controller.initialPage;
    if (currentPage == target) return;

    if (!queueChanged && (currentPage - target).abs() == 1) {
      _isSyncingPage = true;
      controller
          .animateToPage(
            target,
            duration: AppMotion.medium,
            curve: AppMotion.emphasized,
          )
          .whenComplete(() {
            _isSyncingPage = false;
          });
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted ||
            _pageController == null ||
            !_pageController!.hasClients) {
          return;
        }
        _isSyncingPage = true;
        _pageController!.jumpToPage(target);
        _isSyncingPage = false;
      });
    }
  }

  static bool _hasSettingsBloc(BuildContext context) {
    try {
      context.read<SettingsBloc>();
      return true;
    } catch (_) {
      return false;
    }
  }

  static String _formatSpeed(double speed) {
    final text = speed.toStringAsFixed(2);
    return text
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  Widget _secondaryAction({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    bool isSelected = false,
    String? badgeLabel,
  }) {
    return BouncyControlPill(
      icon: icon,
      size: 46,
      tooltip: tooltip,
      isSelected: isSelected,
      badgeLabel: badgeLabel,
      color: isSelected ? null : Colors.transparent,
      onTap: onTap,
    );
  }

  void _triggerDoubleTapHeart(BuildContext context, String trackId) {
    context.read<FavoritesCubit>().toggleFavorite(trackId);
    setState(() => _showHeartBurst = true);
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) setState(() => _showHeartBurst = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);

    return BlocListener<PlayerBloc, PlayerState>(
      listenWhen: (prev, curr) =>
          prev.currentIndex != curr.currentIndex ||
          prev.queue.length != curr.queue.length ||
          prev.currentTrack?.id != curr.currentTrack?.id,
      listener: (context, state) => _syncPageToState(state),
      child: BlocBuilder<PlayerBloc, PlayerState>(
        // Position ticks are rendered by PositionCubit; skip them here so the
        // whole page is not rebuilt several times a second.
        buildWhen: (prev, curr) =>
            prev.copyWith(positionMs: 0) != curr.copyWith(positionMs: 0),
        builder: (context, state) {
          final track = state.currentTrack;
          if (track == null) {
            return const Scaffold(body: Center(child: Text('No track loaded')));
          }

          final hasSource = state.queueSource?.isNotEmpty ?? false;
          final hasAlbum =
              track.album.isNotEmpty && track.album.toLowerCase() != 'unknown';
          final headerLabel = hasSource || !hasAlbum ? 'PLAYING FROM' : 'ALBUM';
          final headerValue = hasSource
              ? state.queueSource!
              : (hasAlbum ? track.album : 'Your library');
          final artGlow =
              context.select<DynamicThemeCubit, Color?>(
                (c) => c.state.artworkColor,
              ) ??
              colorScheme.primary;

          return AmbientMeshBackdrop(
            child: Scaffold(
              backgroundColor: Colors.transparent,
              appBar: AppBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                leading: IconButton(
                  tooltip: 'Collapse player',
                  icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 34),
                  onPressed: () {
                    if (widget.onCollapse != null) {
                      widget.onCollapse!();
                    } else {
                      Navigator.of(context).pop();
                    }
                  },
                ),
                title: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      headerLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        letterSpacing: 1.6,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      headerValue,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colorScheme.onSurface,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
                centerTitle: true,
                actions: [
                  IconButton(
                    icon: Icon(
                      // Shows the view a tap switches to.
                      _currentSkin == NowPlayingSkin.vinylTurntable
                          ? Icons.image_rounded
                          : Icons.album_rounded,
                      color: colorScheme.primary,
                    ),
                    tooltip: _currentSkin == NowPlayingSkin.vinylTurntable
                        ? 'Artwork view'
                        : 'Vinyl view',
                    onPressed: () {
                      setState(() {
                        _currentSkin =
                            _currentSkin == NowPlayingSkin.vinylTurntable
                            ? NowPlayingSkin.adaptiveCard
                            : NowPlayingSkin.vinylTurntable;
                      });
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.more_vert_rounded),
                    tooltip: 'Options',
                    onPressed: () => _showTrackOptions(context),
                  ),
                  const SizedBox(width: 4),
                ],
              ),
              body: GestureDetector(
                behavior: HitTestBehavior.translucent,
                // When hosted inside PlayerPanel, PlayerPanel owns the 1:1
                // vertical collapse drag so gestures don't compete.
                onVerticalDragEnd: widget.onCollapse == null
                    ? (details) {
                        final dy = details.velocity.pixelsPerSecond.dy;
                        if (dy > 300) {
                          Navigator.of(context).pop();
                        }
                      }
                    : null,
                child: SafeArea(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      // Title, seek bar and buttons: one block pinned to the
                      // bottom, so they sit in the same place for every track
                      // whatever the shape of its cover.
                      final controls = Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Track Title, Artist & Favorite Heart
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: AnimatedSwitcher(
                                  duration: AppMotion.medium,
                                  switchInCurve: AppMotion.emphasized,
                                  switchOutCurve: AppMotion.standard,
                                  layoutBuilder: (current, previous) => Stack(
                                    alignment: Alignment.centerLeft,
                                    children: [...previous, ?current],
                                  ),
                                  transitionBuilder: (child, anim) {
                                    final isIncoming =
                                        child.key == ValueKey(track.id);
                                    final fade = CurvedAnimation(
                                      parent: anim,
                                      curve: isIncoming
                                          ? const Interval(
                                              0.35,
                                              1.0,
                                              curve: Curves.easeOut,
                                            )
                                          : const Interval(
                                              0.55,
                                              1.0,
                                              curve: Curves.easeOut,
                                            ),
                                    );
                                    final slide =
                                        Tween<Offset>(
                                          begin: isIncoming
                                              ? const Offset(0.04, 0)
                                              : const Offset(-0.04, 0),
                                          end: Offset.zero,
                                        ).animate(
                                          CurvedAnimation(
                                            parent: anim,
                                            curve: AppMotion.emphasized,
                                          ),
                                        );
                                    return FadeTransition(
                                      opacity: fade,
                                      child: SlideTransition(
                                        position: slide,
                                        child: child,
                                      ),
                                    );
                                  },
                                  child: Column(
                                    key: ValueKey(track.id),
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      MarqueeText(
                                        text: track.title,
                                        style:
                                            theme.textTheme.headlineMedium ??
                                            const TextStyle(),
                                      ),
                                      const SizedBox(height: 3),
                                      MarqueeText(
                                        text: track.artist,
                                        style:
                                            theme.textTheme.titleMedium
                                                ?.copyWith(
                                                  color: colorScheme
                                                      .onSurfaceVariant,
                                                ) ??
                                            const TextStyle(),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Builder(
                                builder: (context) {
                                  final isFavorite = context
                                      .select<FavoritesCubit, bool>(
                                        (c) => c.isFavorite(track.id),
                                      );
                                  return IconButton(
                                    tooltip: isFavorite
                                        ? 'Remove from favorites'
                                        : 'Add to favorites',
                                    icon: TweenAnimationBuilder<Color?>(
                                      tween: ColorTween(
                                        end: isFavorite
                                            ? semantic.favorite
                                            : colorScheme.onSurfaceVariant,
                                      ),
                                      duration: AppMotion.medium,
                                      curve: AppMotion.emphasized,
                                      builder: (context, tint, _) =>
                                          AnimatedSwitcher(
                                            duration: AppMotion.medium,
                                            switchInCurve: Curves.easeOutBack,
                                            switchOutCurve: AppMotion.standard,
                                            transitionBuilder: (child, anim) =>
                                                ScaleTransition(
                                                  scale: Tween(
                                                    begin: 0.72,
                                                    end: 1.0,
                                                  ).animate(anim),
                                                  child: child,
                                                ),
                                            child: Icon(
                                              isFavorite
                                                  ? Icons.favorite_rounded
                                                  : Icons
                                                        .favorite_border_rounded,
                                              key: ValueKey(isFavorite),
                                              color: tint,
                                              size: 28,
                                            ),
                                          ),
                                    ),
                                    onPressed: () {
                                      HapticFeedback.selectionClick();
                                      context
                                          .read<FavoritesCubit>()
                                          .toggleFavorite(track.id);
                                    },
                                  );
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          BlocBuilder<PositionCubit, PositionState>(
                            builder: (context, posState) {
                              return FluidSeekBar(
                                positionMs: posState.positionMs,
                                durationMs: state.durationMs,
                                isPlaying: state.isPlaying,
                                playbackSpeed: state.playbackSpeed,
                                loopPointAMs: state.loopPointAMs,
                                loopPointBMs: state.loopPointBMs,
                                centerLabel: AudioQualityBadge(track: track),
                                showNegativeRemaining: true,
                                onSeek: (position) {
                                  context.read<PlayerBloc>().add(
                                    SeekRequested(position),
                                  );
                                },
                              );
                            },
                          ),
                          const SizedBox(height: 18),

                          // Transport: the side buttons make room while play is
                          // pressed, so the row moves as one piece. Scales down
                          // on narrow screens instead of overflowing.
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: SizedBox(
                              width: 300,
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  BouncyControlPill(
                                    icon: Icons.shuffle_rounded,
                                    size: 44,
                                    isSelected: state.isShuffleEnabled,
                                    showIndicatorDot: true,
                                    tooltip: state.isShuffleEnabled
                                        ? 'Shuffle on'
                                        : 'Shuffle off',
                                    onTap: () {
                                      context.read<PlayerBloc>().add(
                                        const ToggleShuffleRequested(),
                                      );
                                    },
                                  ),
                                  BouncyControlPill(
                                    icon: Icons.skip_previous_rounded,
                                    size: 52,
                                    width: 56,
                                    height: 52,
                                    tiltAngle: -0.10,
                                    tooltip: 'Previous track',
                                    neighborPress: _playPress,
                                    squeezeAlignment: Alignment.centerLeft,
                                    onTap: () {
                                      context.read<PlayerBloc>().add(
                                        const SkipPreviousRequested(),
                                      );
                                    },
                                  ),
                                  ExpressivePlayPauseButton(
                                    isPlaying: state.isPlaying,
                                    size: 72,
                                    pressNotifier: _playPress,
                                    onTap: () {
                                      context.read<PlayerBloc>().add(
                                        const TogglePlayPauseRequested(),
                                      );
                                    },
                                  ),
                                  BouncyControlPill(
                                    icon: Icons.skip_next_rounded,
                                    size: 52,
                                    width: 56,
                                    height: 52,
                                    tiltAngle: 0.10,
                                    tooltip: 'Next track',
                                    neighborPress: _playPress,
                                    squeezeAlignment: Alignment.centerRight,
                                    onTap: () {
                                      context.read<PlayerBloc>().add(
                                        const SkipNextRequested(),
                                      );
                                    },
                                  ),
                                  BouncyControlPill(
                                    icon:
                                        state.repeatMode ==
                                            PlaybackRepeatMode.one
                                        ? Icons.repeat_one_rounded
                                        : Icons.repeat_rounded,
                                    size: 44,
                                    isSelected:
                                        state.repeatMode !=
                                        PlaybackRepeatMode.off,
                                    showIndicatorDot: true,
                                    tooltip: switch (state.repeatMode) {
                                      PlaybackRepeatMode.off => 'Repeat off',
                                      PlaybackRepeatMode.all => 'Repeat all',
                                      PlaybackRepeatMode.one => 'Repeat one',
                                    },
                                    onTap: () {
                                      context.read<PlayerBloc>().add(
                                        const ToggleRepeatRequested(),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Secondary actions, grouped in one tonal bar.
                          Container(
                            padding: const EdgeInsets.all(6),
                            // Recessed tray: shaded at the top under its
                            // "lip", with a light rim, so the buttons sit
                            // down inside it.
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color.alphaBlend(
                                    Colors.black.withValues(
                                      alpha: theme.brightness == Brightness.dark
                                          ? 0.22
                                          : 0.07,
                                    ),
                                    colorScheme.surfaceContainerHigh,
                                  ).withValues(alpha: 0.85),
                                  colorScheme.surfaceContainerHigh.withValues(
                                    alpha: 0.6,
                                  ),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(
                                AppShapes.pill,
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(
                                  alpha: theme.brightness == Brightness.dark
                                      ? 0.06
                                      : 0.55,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _secondaryAction(
                                  icon: Icons.replay_10_rounded,
                                  tooltip: 'Back 10 seconds',
                                  onTap: () => context.read<PlayerBloc>().add(
                                    const QuickJumpRequested(-10),
                                  ),
                                ),
                                _secondaryAction(
                                  icon: Icons.lyrics_rounded,
                                  tooltip: 'Lyrics',
                                  onTap: () => LyricsSheet.show(context, track),
                                ),
                                _secondaryAction(
                                  icon: Icons.queue_music_rounded,
                                  tooltip: 'Queue',
                                  onTap: () => QueueSheet.show(context),
                                ),
                                _secondaryAction(
                                  icon: Icons.speed_rounded,
                                  tooltip: 'Playback speed',
                                  isSelected: state.playbackSpeed != 1.0,
                                  badgeLabel: state.playbackSpeed != 1.0
                                      ? '${_formatSpeed(state.playbackSpeed)}×'
                                      : null,
                                  onTap: () => PlaybackSpeedSheet.show(context),
                                ),
                                ValueListenableBuilder<Duration?>(
                                  valueListenable: SleepTimerService
                                      .instance
                                      .remainingTimeNotifier,
                                  builder: (context, remaining, _) {
                                    final active =
                                        SleepTimerService.instance.isActive;
                                    return _secondaryAction(
                                      icon: Icons.bedtime_rounded,
                                      tooltip: 'Sleep timer',
                                      isSelected: active,
                                      badgeLabel: remaining != null
                                          ? '${(remaining.inSeconds / 60).ceil()}m'
                                          : null,
                                      onTap: () =>
                                          SleepTimerSheet.show(context),
                                    );
                                  },
                                ),
                                _secondaryAction(
                                  icon: Icons.forward_10_rounded,
                                  tooltip: 'Forward 10 seconds',
                                  onTap: () => context.read<PlayerBloc>().add(
                                    const QuickJumpRequested(10),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                      );

                      Widget artwork(
                        double maxArtworkWidth,
                        double maxArtworkHeight,
                      ) {
                        return Stack(
                          alignment: Alignment.center,
                          children: [
                            if (_currentSkin == NowPlayingSkin.vinylTurntable)
                              VinylTurntableWidget(
                                trackId: int.tryParse(track.id) ?? 0,
                                albumId: track.albumId,
                                isPlaying: state.isPlaying,
                                size:
                                    (maxArtworkWidth < maxArtworkHeight
                                            ? maxArtworkWidth
                                            : maxArtworkHeight)
                                        .clamp(200.0, 360.0),
                                onTogglePlayPause: () {
                                  context.read<PlayerBloc>().add(
                                    const TogglePlayPauseRequested(),
                                  );
                                },
                                onSkipNext: () {
                                  context.read<PlayerBloc>().add(
                                    const SkipNextRequested(),
                                  );
                                },
                                onSkipPrevious: () {
                                  context.read<PlayerBloc>().add(
                                    const SkipPreviousRequested(),
                                  );
                                },
                                onOpenQueue: () => QueueSheet.show(context),
                                onDoubleTapFavorite: () =>
                                    _triggerDoubleTapHeart(context, track.id),
                                onArtworkLoaded: (bytes) {
                                  context
                                      .read<DynamicThemeCubit>()
                                      .updateFromArtworkBytes(bytes);
                                },
                              )
                            else if (state.queue.isEmpty)
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onDoubleTap: () =>
                                    _triggerDoubleTapHeart(context, track.id),
                                onVerticalDragEnd: (details) {
                                  final vy =
                                      details.velocity.pixelsPerSecond.dy;
                                  if (vy < -200) {
                                    QueueSheet.show(context);
                                  } else if (vy > 200) {
                                    if (widget.onCollapse != null) {
                                      widget.onCollapse!();
                                    } else {
                                      Navigator.of(context).pop();
                                    }
                                  }
                                },
                                child: AdaptiveArtworkCard(
                                  trackId: int.tryParse(track.id) ?? 0,
                                  albumId: track.albumId,
                                  isPlaying: state.isPlaying,
                                  glowColor: artGlow,
                                  maxWidth: maxArtworkWidth,
                                  maxHeight: maxArtworkHeight,
                                  onTogglePlayPause: () {
                                    context.read<PlayerBloc>().add(
                                      const TogglePlayPauseRequested(),
                                    );
                                  },
                                  onArtworkLoaded: (bytes) {
                                    context
                                        .read<DynamicThemeCubit>()
                                        .updateFromArtworkBytes(bytes);
                                  },
                                ),
                              )
                            else
                              ClipRect(
                                clipper: const _HorizontalEdgeClipper(),
                                child: SizedBox(
                                  width: maxArtworkWidth,
                                  height: maxArtworkHeight,
                                  child: PageView.builder(
                                    clipBehavior: Clip.none,
                                    controller: _ensurePageController(
                                      state.currentIndex.clamp(
                                        0,
                                        state.queue.length - 1,
                                      ),
                                    ),
                                    allowImplicitScrolling: true,
                                    physics: const BouncingScrollPhysics(),
                                    itemCount: state.queue.length,
                                    onPageChanged: (index) {
                                      if (_isSyncingPage) return;
                                      if (index == state.currentIndex ||
                                          index < 0 ||
                                          index >= state.queue.length) {
                                        return;
                                      }
                                      HapticFeedback.lightImpact();
                                      context.read<PlayerBloc>().add(
                                        PlayTrackRequested(
                                          state.queue[index].track,
                                          queueIndex: index,
                                        ),
                                      );
                                    },
                                    itemBuilder: (context, index) {
                                      final itemTrack =
                                          state.queue[index].track;
                                      final isCurrentPage =
                                          index == state.currentIndex;
                                      return Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 24,
                                        ),
                                        child: Center(
                                          child: GestureDetector(
                                            behavior: HitTestBehavior.opaque,
                                            onDoubleTap: () =>
                                                _triggerDoubleTapHeart(
                                                  context,
                                                  itemTrack.id,
                                                ),
                                            onVerticalDragEnd: (details) {
                                              final vy = details
                                                  .velocity
                                                  .pixelsPerSecond
                                                  .dy;
                                              if (vy < -200) {
                                                QueueSheet.show(context);
                                              } else if (vy > 200) {
                                                if (widget.onCollapse != null) {
                                                  widget.onCollapse!();
                                                } else {
                                                  Navigator.of(context).pop();
                                                }
                                              }
                                            },
                                            child: AdaptiveArtworkCard(
                                              key: ValueKey(
                                                state.queue[index].uid,
                                              ),
                                              trackId:
                                                  int.tryParse(itemTrack.id) ??
                                                  0,
                                              albumId: itemTrack.albumId,
                                              isPlaying:
                                                  isCurrentPage &&
                                                  state.isPlaying,
                                              showGlow: isCurrentPage,
                                              glowColor: artGlow,
                                              maxWidth: (maxArtworkWidth - 48)
                                                  .clamp(120.0, 600.0),
                                              maxHeight: maxArtworkHeight,
                                              onTogglePlayPause: () {
                                                context.read<PlayerBloc>().add(
                                                  const TogglePlayPauseRequested(),
                                                );
                                              },
                                              onArtworkLoaded: isCurrentPage
                                                  ? (bytes) {
                                                      context
                                                          .read<
                                                            DynamicThemeCubit
                                                          >()
                                                          .updateFromArtworkBytes(
                                                            bytes,
                                                          );
                                                    }
                                                  : null,
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),

                            if (_hasSettingsBloc(context))
                              Positioned(
                                top: 10,
                                left: 10,
                                child: Builder(
                                  builder: (context) {
                                    final showStats = context
                                        .select<SettingsBloc, bool>(
                                          (b) => b.state.statsOverlayEnabled,
                                        );
                                    return AnimatedSwitcher(
                                      duration: AppMotion.medium,
                                      switchInCurve: AppMotion.emphasized,
                                      switchOutCurve: AppMotion.standard,
                                      transitionBuilder: (child, anim) =>
                                          FadeTransition(
                                            opacity: anim,
                                            child: ScaleTransition(
                                              scale: Tween(
                                                begin: 0.96,
                                                end: 1.0,
                                              ).animate(anim),
                                              alignment: Alignment.topLeft,
                                              child: child,
                                            ),
                                          ),
                                      child: showStats
                                          ? StatsOverlayPanel(
                                              key: ValueKey(track.id),
                                              track: track,
                                              durationMs: state.durationMs,
                                              playbackSpeed:
                                                  state.playbackSpeed,
                                              currentIndex: state.currentIndex,
                                              queueLength: state.queue.length,
                                            )
                                          : const SizedBox.shrink(),
                                    );
                                  },
                                ),
                              ),

                            if (_showHeartBurst)
                              TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0.5, end: 1.4),
                                duration: const Duration(milliseconds: 500),
                                curve: Curves.elasticOut,
                                builder: (context, scale, child) {
                                  return Transform.scale(
                                    scale: scale,
                                    child: Container(
                                      padding: const EdgeInsets.all(20),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: semantic.scrim,
                                      ),
                                      child: Icon(
                                        Icons.favorite_rounded,
                                        color: semantic.favorite,
                                        size: 68,
                                      ),
                                    ),
                                  );
                                },
                              ),
                          ],
                        );
                      }

                      // Very short screens (or very large text): scroll.
                      if (constraints.maxHeight < 600) {
                        return SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Column(
                            children: [
                              const SizedBox(height: 8),
                              artwork(constraints.maxWidth - 48, 240),
                              const SizedBox(height: 20),
                              controls,
                            ],
                          ),
                        );
                      }

                      return Column(
                        children: [
                          // The cover floats, centred, in all the space above
                          // the controls, at its natural shape. Full-bleed
                          // width gives the ambient glow room to fade out
                          // cleanly without hitting a clip edge.
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, box) => Center(
                                child: artwork(
                                  box.maxWidth,
                                  (box.maxHeight - 32).clamp(160.0, 520.0),
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: controls,
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showTrackOptions(BuildContext context) {
    final state = context.read<PlayerBloc>().state;
    final track = state.currentTrack;
    if (track == null) return;

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    showExpressiveModalSheet(
      context: context,
      builder: (ctx) => ExpressiveSheet(
        header: Text('Track Options', style: theme.textTheme.titleLarge),
        body: ExpressiveGroupedList(
          elevated: false,
          items: [
            if (_hasSettingsBloc(context))
              ExpressiveGroupedItem(
                child: BlocBuilder<SettingsBloc, SettingsState>(
                  buildWhen: (p, c) =>
                      p.statsOverlayEnabled != c.statsOverlayEnabled,
                  builder: (context, settingsState) => SwitchListTile(
                    secondary: Icon(
                      Icons.analytics_outlined,
                      color: colorScheme.primary,
                    ),
                    title: const Text('Stats for Nerds'),
                    subtitle: const Text(
                      'Show live codec, bitrate and speed on Now Playing',
                    ),
                    value: settingsState.statsOverlayEnabled,
                    onChanged: (value) {
                      HapticFeedback.selectionClick();
                      context.read<SettingsBloc>().add(
                        ToggleStatsOverlayEvent(value),
                      );
                    },
                  ),
                ),
              )
            else
              ExpressiveGroupedItem(
                onTap: () {
                  Navigator.pop(ctx);
                  StatsForNerdsSheet.show(context, track);
                },
                child: ListTile(
                  leading: Icon(
                    Icons.high_quality_rounded,
                    color: colorScheme.primary,
                  ),
                  title: const Text('Stats for Nerds'),
                  subtitle: const Text(
                    'Detailed audio codec, bitrate, and technical specs',
                  ),
                ),
              ),
            ExpressiveGroupedItem(
              onTap: () {
                Navigator.pop(ctx);
                LyricsSheet.show(context, track);
              },
              child: ListTile(
                leading: Icon(Icons.lyrics_rounded, color: colorScheme.primary),
                title: const Text('Synchronized Lyrics'),
                subtitle: const Text(
                  'Auto-scrolling .lrc reader with tap-to-seek',
                ),
              ),
            ),
            ExpressiveGroupedItem(
              onTap: () {
                Navigator.pop(ctx);
                PlaybackSpeedSheet.show(context);
              },
              child: ListTile(
                leading: Icon(Icons.speed_rounded, color: colorScheme.primary),
                title: const Text('Playback Speed'),
                subtitle: Text('${state.playbackSpeed}x tempo multiplier'),
              ),
            ),
            ExpressiveGroupedItem(
              onTap: () {
                Navigator.pop(ctx);
                SleepTimerSheet.show(context);
              },
              child: ListTile(
                leading: Icon(
                  Icons.bedtime_rounded,
                  color: colorScheme.primary,
                ),
                title: const Text('Sleep Timer'),
                subtitle: const Text('Set countdown to pause audio'),
              ),
            ),
            ExpressiveGroupedItem(
              onTap: () {
                Navigator.pop(ctx);
                TrackDetailsSheet.show(context, track);
              },
              child: ListTile(
                leading: Icon(
                  Icons.info_outline_rounded,
                  color: colorScheme.primary,
                ),
                title: const Text('Track Details'),
                subtitle: const Text(
                  'Audio format, file size, bitrate, and path',
                ),
              ),
            ),
            ExpressiveGroupedItem(
              onTap: () {
                Navigator.pop(ctx);
                QueueSheet.show(context);
              },
              child: ListTile(
                leading: Icon(
                  Icons.queue_music_rounded,
                  color: colorScheme.primary,
                ),
                title: const Text('Up Next Queue'),
                subtitle: Text('${state.queue.length} songs queued'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Clips horizontally to the carousel's bounds while leaving vertical space
/// unclipped so the cover's ambient glow can spread freely without forming a
/// hard rectangular edge.
class _HorizontalEdgeClipper extends CustomClipper<Rect> {
  const _HorizontalEdgeClipper();

  @override
  Rect getClip(Size size) {
    return Rect.fromLTRB(0, -1000, size.width, size.height + 1000);
  }

  @override
  bool shouldReclip(covariant CustomClipper<Rect> oldClipper) => false;
}
