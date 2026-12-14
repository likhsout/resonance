import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_theme.dart';
import '../../blocs/player_bloc.dart';
import '../../blocs/player_event.dart';
import '../../blocs/player_state.dart';
import '../../blocs/settings_bloc.dart';
import '../../blocs/settings_event.dart';
import '../../blocs/settings_state.dart';
import '../../widgets/expressive/expressive.dart';
import '../../widgets/playback_speed_sheet.dart';

/// Material 3 Expressive Audio Engine & Playback Settings Page.
class AudioSettingsPage extends StatelessWidget {
  const AudioSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Audio & Playback'), centerTitle: false),
      body: BlocBuilder<SettingsBloc, SettingsState>(
        builder: (context, state) {
          return ListView(
            padding: const EdgeInsets.symmetric(
              vertical: AppShapes.space12,
              horizontal: AppShapes.space16,
            ),
            children: [
              const ExpressiveSectionHeader(
                title: 'Playback',
                subtitle: 'Resume tracks where you left off',
              ),
              ExpressiveGroupedList(
                elevated: true,
                items: [
                  ExpressiveGroupedItem(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppShapes.space16,
                      vertical: 6,
                    ),
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: ExpressivePolygonBadge(
                        icon: Icons.history_rounded,
                        size: 40,
                        iconSize: 20,
                        backgroundColor: colorScheme.primaryContainer,
                        foregroundColor: colorScheme.onPrimaryContainer,
                      ),
                      title: Text(
                        'Remember Playback Position',
                        style: theme.textTheme.titleSmall,
                      ),
                      subtitle: Text(
                        'Picks up where you stopped, unless that was near the start or end',
                        style: theme.textTheme.bodySmall,
                      ),
                      value: state.keepPositionEnabled,
                      onChanged: (value) {
                        context.read<SettingsBloc>().add(
                          ToggleKeepPositionEvent(value),
                        );
                      },
                    ),
                  ),
                  ExpressiveGroupedItem(
                    padding: const EdgeInsets.fromLTRB(
                      AppShapes.space16,
                      AppShapes.space12,
                      AppShapes.space16,
                      AppShapes.space16,
                    ),
                    child: AnimatedOpacity(
                      duration: AppMotion.medium,
                      curve: AppMotion.emphasized,
                      opacity: state.keepPositionEnabled ? 1.0 : 0.45,
                      child: IgnorePointer(
                        ignoring: !state.keepPositionEnabled,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Only remember long tracks',
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              state.resumeMinDurationMin == 0
                                  ? 'Every track resumes where you stopped'
                                  : 'Tracks shorter than ${state.resumeMinDurationMin} min always start from the beginning',
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(height: AppShapes.space12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final minutes in const [0, 5, 10, 15, 30])
                                  ChoiceChip(
                                    key: ValueKey('resume_min_$minutes'),
                                    label: Text(
                                      minutes == 0
                                          ? 'Any length'
                                          : '> $minutes min',
                                    ),
                                    selected:
                                        state.resumeMinDurationMin == minutes,
                                    onSelected: (_) {
                                      HapticFeedback.selectionClick();
                                      context.read<SettingsBloc>().add(
                                        ChangeResumeMinDurationEvent(minutes),
                                      );
                                    },
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppShapes.space24),

              const ExpressiveSectionHeader(
                title: 'Speed',
                subtitle: 'Faster or slower playback',
              ),
              Container(
                decoration: AppDepth.cardDecoration(
                  colorScheme,
                  borderRadius: BorderRadius.circular(AppShapes.groupedOuter),
                ),
                padding: const EdgeInsets.all(AppShapes.space16),
                child: BlocBuilder<PlayerBloc, PlayerState>(
                  buildWhen: (prev, curr) =>
                      prev.playbackSpeed != curr.playbackSpeed,
                  builder: (context, playerState) {
                    final currentSpeed = playerState.playbackSpeed;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Playback speed',
                              style: theme.textTheme.titleSmall,
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(
                                  AppShapes.badge * 2,
                                ),
                              ),
                              child: Text(
                                '${currentSpeed.toStringAsFixed(2)}x',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: colorScheme.onPrimaryContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppShapes.space12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ...[0.5, 0.75, 1.0, 1.25, 1.5, 2.0].map((speed) {
                              final isSelected =
                                  (currentSpeed - speed).abs() < 0.01;
                              return ChoiceChip(
                                label: Text('${speed}x'),
                                selected: isSelected,
                                onSelected: (_) {
                                  context.read<PlayerBloc>().add(
                                    SetPlaybackSpeedRequested(speed),
                                  );
                                },
                              );
                            }),
                            ActionChip(
                              avatar: Icon(
                                Icons.tune_rounded,
                                size: 16,
                                color: colorScheme.primary,
                              ),
                              label: const Text('Custom…'),
                              onPressed: () => PlaybackSpeedSheet.show(context),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: AppShapes.space32),
            ],
          );
        },
      ),
    );
  }
}
