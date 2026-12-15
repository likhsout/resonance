import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/plural.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/navigation_enums.dart';
import '../blocs/library_bloc.dart';
import '../blocs/library_state.dart';
import '../blocs/settings_bloc.dart';
import '../blocs/settings_state.dart';
import '../widgets/expressive/expressive.dart';
import 'settings/about_settings_page.dart';
import 'settings/appearance_settings_page.dart';
import 'settings/audio_settings_page.dart';
import 'settings/library_settings_page.dart';

/// Material 3 Expressive Settings Hub.
/// Organized into distinct, navigable categories with smooth transitions.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bottomSafe = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings'), centerTitle: false),
      body: BlocBuilder<SettingsBloc, SettingsState>(
        builder: (context, settingsState) {
          return BlocBuilder<LibraryBloc, LibraryState>(
            builder: (context, libraryState) {
              final modeName = switch (settingsState.themeMode) {
                ThemeMode.system => 'System theme',
                ThemeMode.light => 'Light theme',
                ThemeMode.dark => 'Dark theme',
              };

              final accentSummary =
                  settingsState.accentColorKey == AppAccents.dynamicKey
                  ? 'Dynamic colour'
                  : '${AppAccents.fromKey(settingsState.accentColorKey).label} accent';

              final clutterSummary =
                  libraryState.folderFilter.minDurationSeconds > 0
                  ? 'Hiding clips under ${libraryState.folderFilter.minDurationSeconds}s'
                  : 'Showing all lengths';

              final filter = libraryState.folderFilter;
              final folderSummary = switch (filter.mode) {
                FolderFilterMode.allExceptHidden =>
                  filter.excludedPaths.isEmpty
                      ? 'All folders shown • $clutterSummary'
                      : '${countLabel(filter.excludedPaths.length, 'folder')} hidden • $clutterSummary',
                FolderFilterMode.onlySelected =>
                  '${countLabel(filter.includedPaths.length, 'folder')} selected • $clutterSummary',
              };

              return ListView(
                padding: EdgeInsets.fromLTRB(
                  AppShapes.space16,
                  AppShapes.space12,
                  AppShapes.space16,
                  140 + bottomSafe,
                ),
                children: [
                  // Resonance hero banner: lit gradient with a soft accent glow
                  Container(
                    padding: const EdgeInsets.all(AppShapes.space16),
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
                        ExpressivePolygonBadge(
                          icon: Icons.graphic_eq_rounded,
                          size: 52,
                          iconSize: 26,
                          backgroundColor: colorScheme.primary,
                          foregroundColor: colorScheme.onPrimary,
                        ),
                        const SizedBox(width: AppShapes.space16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Resonance Player Hub',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: colorScheme.onPrimaryContainer,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Your music, fully offline',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onPrimaryContainer
                                      .withValues(alpha: 0.78),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppShapes.space24),

                  ExpressiveSectionHeader(
                    title: 'Preferences & Controls',
                    subtitle: 'Theme, playback, folders and privacy',
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                  ),

                  ExpressiveEntrance(
                    index: 0,
                    child: ExpressiveGroupedList(
                      elevated: true,
                      items: [
                        _buildCategoryItem(
                          context,
                          icon: Icons.palette_rounded,
                          title: 'Appearance',
                          subtitle: '$modeName • $accentSummary',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const AppearanceSettingsPage(),
                              ),
                            );
                          },
                        ),
                        _buildCategoryItem(
                          context,
                          icon: Icons.headphones_rounded,
                          title: 'Audio & Playback',
                          subtitle:
                              'Resume position ${settingsState.keepPositionEnabled ? "on" : "off"} • Speed',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const AudioSettingsPage(),
                              ),
                            );
                          },
                        ),
                        _buildCategoryItem(
                          context,
                          icon: Icons.folder_special_rounded,
                          title: 'Library & Storage',
                          subtitle: folderSummary,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const LibrarySettingsPage(),
                              ),
                            );
                          },
                        ),
                        _buildCategoryItem(
                          context,
                          icon: Icons.verified_user_rounded,
                          title: 'About',
                          subtitle: 'Version 1.1.3 • No internet access',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const AboutSettingsPage(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  ExpressiveGroupedItem _buildCategoryItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ExpressiveGroupedItem(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: AppShapes.space16,
        vertical: AppShapes.space16,
      ),
      child: Row(
        children: [
          ExpressivePolygonBadge(
            icon: icon,
            size: 46,
            iconSize: 22,
            backgroundColor: colorScheme.primaryContainer,
            foregroundColor: colorScheme.onPrimaryContainer,
          ),
          const SizedBox(width: AppShapes.space16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.3,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppShapes.space8),
          Icon(
            Icons.chevron_right_rounded,
            color: colorScheme.onSurfaceVariant,
            size: 24,
          ),
        ],
      ),
    );
  }
}
