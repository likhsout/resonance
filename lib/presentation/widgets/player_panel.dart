import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:on_audio_query/on_audio_query.dart';

import '../../core/dynamic_theme_cubit.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/track.dart';
import '../blocs/player_bloc.dart';
import '../blocs/player_event.dart';
import '../blocs/player_state.dart';
import '../blocs/position_cubit.dart';
import '../pages/now_playing_page.dart';

/// Draggable floating continuous Player Panel.
///
/// Uses a zero-relayout GPU clip/translate expansion and velocity-driven spring
/// physics so opening and closing between the miniplayer pill ($t = 0$) and the
/// full-screen Now Playing view ($t = 1$) stays silky smooth.
class PlayerPanel extends StatelessWidget {
  final AnimationController controller;
  final double bottomBarHeight;

  const PlayerPanel({
    super.key,
    required this.controller,
    required this.bottomBarHeight,
  });

  bool _hasDynamicThemeCubit(BuildContext context) {
    try {
      context.read<DynamicThemeCubit>();
      return true;
    } catch (_) {
      return false;
    }
  }

  void _animateWithSpring(double target, {double velocity = 0.0}) {
    final simulation = SpringSimulation(
      AppMotion.spring,
      controller.value.clamp(0.0, 1.0),
      target,
      velocity,
    );
    controller.animateWith(simulation);
  }

  void _handleDragUpdate(DragUpdateDetails details, double travelDistance) {
    if (travelDistance <= 0) return;
    final delta = details.primaryDelta ?? 0.0;
    controller.value = (controller.value - delta / travelDistance).clamp(
      0.0,
      1.0,
    );
  }

  void _handleDragEnd(DragEndDetails details, double travelDistance) {
    final vy = details.velocity.pixelsPerSecond.dy;
    final normalizedVelocity = travelDistance > 0 ? -vy / travelDistance : 0.0;
    final shouldExpand = vy < -300 || (vy <= 300 && controller.value > 0.35);
    _animateWithSpring(shouldExpand ? 1.0 : 0.0, velocity: normalizedVelocity);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final size = MediaQuery.sizeOf(context);
    final screenWidth = size.width;
    final screenHeight = size.height;

    return BlocBuilder<PlayerBloc, PlayerState>(
      buildWhen: (prev, curr) =>
          prev.currentTrack != curr.currentTrack ||
          prev.isPlaying != curr.isPlaying,
      builder: (context, state) {
        final track = state.currentTrack;
        if (track == null) {
          return const SizedBox.shrink();
        }

        const miniPlayerHeight = AppShapes.miniPlayerHeight;
        const bottomFloatingMargin = AppShapes.miniPlayerMarginBottom;
        final travelDistance =
            (screenHeight -
                    bottomBarHeight -
                    bottomFloatingMargin -
                    miniPlayerHeight)
                .clamp(1.0, screenHeight);

        final miniContent = RepaintBoundary(
          child: _MiniPlayerContent(
            track: track,
            isPlaying: state.isPlaying,
            onTap: () => _animateWithSpring(1.0),
          ),
        );

        final hasThemeCubit = _hasDynamicThemeCubit(context);

        final expandedContent = hasThemeCubit
            ? RepaintBoundary(
                child: NowPlayingPage(
                  onCollapse: () => _animateWithSpring(0.0),
                ),
              )
            : null;

        final collapsedColor = AppColors.cardColor(colorScheme)
            .withValues(alpha: 0.96);
        final expandedColor = colorScheme.surface;
        final dockShadows = AppDepth.dockShadow(colorScheme.brightness);
        final borderBaseColor = AppDepth.cardBorderColor(
          colorScheme.brightness,
        );

        return AnimatedBuilder(
          animation: controller,
          child: miniContent,
          builder: (context, cachedMini) {
            final t = controller.value.clamp(0.0, 1.0);
            final isExpanded = t > 0.005;

            final bottomOffset =
                (bottomBarHeight + bottomFloatingMargin) * (1.0 - t);
            final topOffset = travelDistance * (1.0 - t);
            final horizontalMargin =
                AppShapes.miniPlayerMarginHorizontal * (1.0 - t);
            final radiusValue = AppShapes.miniPlayer * (1.0 - t);
            final borderRadius = BorderRadius.circular(radiusValue);

            final miniOpacity = (1.0 - t * 3.0).clamp(0.0, 1.0);
            final fullOpacity = ((t - 0.08) / 0.55).clamp(0.0, 1.0);

            final surfaceColor =
                Color.lerp(collapsedColor, expandedColor, t) ?? collapsedColor;

            return Positioned(
              top: topOffset.clamp(0.0, screenHeight),
              bottom: bottomOffset.clamp(0.0, screenHeight),
              left: horizontalMargin,
              right: horizontalMargin,
              child: PopScope(
                canPop: t <= 0.05,
                onPopInvokedWithResult: (didPop, _) {
                  if (!didPop && t > 0.05) {
                    _animateWithSpring(0.0);
                  }
                },
                child: GestureDetector(
                  onVerticalDragUpdate: (details) =>
                      _handleDragUpdate(details, travelDistance),
                  onVerticalDragEnd: (details) =>
                      _handleDragEnd(details, travelDistance),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: borderRadius,
                      border: t < 0.25
                          ? Border.all(
                              color: borderBaseColor.withValues(
                                alpha:
                                    ((1.0 - t * 4).clamp(0.0, 1.0)) *
                                    (colorScheme.brightness == Brightness.light
                                        ? 0.08
                                        : 0.12),
                              ),
                              width: 1,
                            )
                          : null,
                      // Drop shadow early during expansion so Skia does not
                      // re-rasterize a growing full-screen blur every frame.
                      boxShadow: t < 0.12 ? dockShadows : const [],
                    ),
                    child: ClipRRect(
                      borderRadius: borderRadius,
                      child: Stack(
                        clipBehavior: Clip.hardEdge,
                        children: [
                          // Pre-mounted offstage so frame 0 of opening does
                          // zero widget-tree mounting or artwork decoding.
                          if (expandedContent != null)
                            Positioned(
                              top: 0,
                              left: -horizontalMargin,
                              width: screenWidth,
                              height: screenHeight,
                              child: Offstage(
                                offstage: !isExpanded,
                                child: TickerMode(
                                  enabled: isExpanded,
                                  child: Opacity(
                                    opacity: fullOpacity,
                                    child: IgnorePointer(
                                      ignoring: t < 0.6,
                                      child: expandedContent,
                                    ),
                                  ),
                                ),
                              ),
                            ),

                          // Collapsed Floating Mini Player
                          if (t < 0.5)
                            Positioned(
                              left: 0,
                              right: 0,
                              top: 0,
                              height: miniPlayerHeight,
                              child: Opacity(
                                opacity: miniOpacity,
                                child: IgnorePointer(
                                  ignoring: t > 0.15,
                                  child: cachedMini,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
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

class _MiniPlayerContent extends StatefulWidget {
  final Track track;
  final bool isPlaying;
  final VoidCallback onTap;

  const _MiniPlayerContent({
    required this.track,
    required this.isPlaying,
    required this.onTap,
  });

  @override
  State<_MiniPlayerContent> createState() => _MiniPlayerContentState();
}

class _MiniPlayerContentState extends State<_MiniPlayerContent> {
  double _dragDx = 0.0;
  int _swipeDirection = 0;
  bool _snapBack = false;

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    setState(() {
      _snapBack = false;
      _dragDx = (_dragDx + details.delta.dx * 0.45).clamp(-36.0, 36.0);
    });
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    final vx = details.velocity.pixelsPerSecond.dx;
    if (vx < -200 || _dragDx < -24) {
      HapticFeedback.lightImpact();
      context.read<PlayerBloc>().add(const SkipNextRequested());
      setState(() {
        _swipeDirection = -1;
        _snapBack = false;
        _dragDx = 0.0;
      });
    } else if (vx > 200 || _dragDx > 24) {
      HapticFeedback.lightImpact();
      context.read<PlayerBloc>().add(const SkipPreviousRequested());
      setState(() {
        _swipeDirection = 1;
        _snapBack = false;
        _dragDx = 0.0;
      });
    } else if (_dragDx != 0.0) {
      setState(() {
        _snapBack = true;
        _dragDx = 0.0;
      });
    }
  }

  void _onHorizontalDragCancel() {
    if (_dragDx != 0.0) {
      setState(() {
        _snapBack = true;
        _dragDx = 0.0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final track = widget.track;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onHorizontalDragUpdate: _onHorizontalDragUpdate,
      onHorizontalDragEnd: _onHorizontalDragEnd,
      onHorizontalDragCancel: _onHorizontalDragCancel,
      child: Stack(
        children: [
          const Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 2.2,
            child: _MiniPlayerProgressBar(),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                Expanded(
                  child: ClipRect(
                    child: AnimatedContainer(
                      duration: _snapBack ? AppMotion.quick : Duration.zero,
                      curve: AppMotion.emphasized,
                      transform: Matrix4.translationValues(_dragDx, 0, 0),
                      child: Row(
                        children: [
                          Container(
                            width: AppShapes.miniPlayerArtworkSize,
                            height: AppShapes.miniPlayerArtworkSize,
                            decoration: AppDepth.cardDecoration(
                              colorScheme,
                              borderRadius: BorderRadius.circular(
                                AppShapes.artwork - 2,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: QueryArtworkWidget(
                              id: int.tryParse(track.id) ?? 0,
                              type: ArtworkType.AUDIO,
                              keepOldArtwork: true,
                              nullArtworkWidget: Container(
                                color: colorScheme.surfaceContainerHigh,
                                child: Icon(
                                  Icons.music_note_rounded,
                                  color: colorScheme.primary,
                                  size: 22,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 220),
                              transitionBuilder: (child, animation) {
                                final isIncoming =
                                    child.key == ValueKey(track.id);
                                final dir = _swipeDirection.toDouble();
                                final opacity = CurvedAnimation(
                                  parent: animation,
                                  curve: isIncoming
                                      ? const Interval(
                                          0.45,
                                          1.0,
                                          curve: Curves.easeOut,
                                        )
                                      : const Interval(
                                          0.6,
                                          1.0,
                                          curve: Curves.easeOut,
                                        ),
                                );
                                final slideOffset = isIncoming
                                    ? Offset(-dir * 0.08, 0)
                                    : Offset(dir * 0.08, 0);
                                final position =
                                    Tween<Offset>(
                                      begin: slideOffset,
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: AppMotion.emphasized,
                                      ),
                                    );
                                return FadeTransition(
                                  opacity: opacity,
                                  child: SlideTransition(
                                    position: position,
                                    child: child,
                                  ),
                                );
                              },
                              layoutBuilder: (currentChild, previousChildren) {
                                return Stack(
                                  alignment: Alignment.centerLeft,
                                  children: [
                                    ...previousChildren,
                                    ?currentChild,
                                  ],
                                );
                              },
                              child: Column(
                                key: ValueKey(track.id),
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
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
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                _MiniPlayerPlayPauseRing(isPlaying: widget.isPlaying),
                IconButton(
                  icon: const Icon(Icons.skip_next_rounded, size: 28),
                  tooltip: 'Next Track',
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    context.read<PlayerBloc>().add(const SkipNextRequested());
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniPlayerProgressBar extends StatelessWidget {
  const _MiniPlayerProgressBar();

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return BlocBuilder<PositionCubit, PositionState>(
      builder: (context, posState) {
        return BlocSelector<PlayerBloc, PlayerState, int>(
          selector: (state) => state.durationMs,
          builder: (context, durationMs) {
            final ratio = durationMs > 0
                ? (posState.positionMs / durationMs).clamp(0.0, 1.0)
                : 0.0;
            return LinearProgressIndicator(
              value: ratio,
              backgroundColor: Colors.transparent,
              valueColor: AlwaysStoppedAnimation(primary),
            );
          },
        );
      },
    );
  }
}

class _MiniPlayerPlayPauseRing extends StatelessWidget {
  final bool isPlaying;

  const _MiniPlayerPlayPauseRing({required this.isPlaying});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return BlocBuilder<PositionCubit, PositionState>(
      builder: (context, posState) {
        return BlocSelector<PlayerBloc, PlayerState, int>(
          selector: (state) => state.durationMs,
          builder: (context, durationMs) {
            final ratio = durationMs > 0
                ? (posState.positionMs / durationMs).clamp(0.0, 1.0)
                : 0.0;

            return Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 38,
                  height: 38,
                  child: CircularProgressIndicator(
                    value: ratio,
                    strokeWidth: 2.2,
                    backgroundColor: colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.5),
                    valueColor: AlwaysStoppedAnimation(colorScheme.primary),
                  ),
                ),
                IconButton(
                  tooltip: isPlaying ? 'Pause' : 'Play',
                  iconSize: 24,
                  icon: Icon(
                    isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: colorScheme.primary,
                  ),
                  onPressed: () {
                    context.read<PlayerBloc>().add(
                      const TogglePlayPauseRequested(),
                    );
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }
}
