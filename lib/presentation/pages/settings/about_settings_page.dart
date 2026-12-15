import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../widgets/expressive/expressive.dart';

/// Material 3 Expressive About Page.
class AboutSettingsPage extends StatelessWidget {
  const AboutSettingsPage({super.key});

  static const String _developerHandle = '@likhsout';
  static const String _githubProfileUrl = 'https://github.com/likhsout';
  static const String _repoDisplay = 'github.com/likhsout/resonance';
  static const String _repoUrl = 'https://github.com/likhsout/resonance';

  void _copyLink(BuildContext context, String label, String url) {
    HapticFeedback.selectionClick();
    Clipboard.setData(ClipboardData(text: url));
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$label copied: $url')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('About'), centerTitle: false),
      body: ListView(
        padding: const EdgeInsets.symmetric(
          vertical: AppShapes.space12,
          horizontal: AppShapes.space16,
        ),
        children: [
          // App Hero Card
          Container(
            decoration: BoxDecoration(
              color: AppColors.cardColor(colorScheme),
              borderRadius: BorderRadius.circular(AppShapes.hero),
              boxShadow: AppDepth.cardShadow(
                colorScheme.brightness,
                tint: colorScheme.primary,
              ),
            ),
            padding: const EdgeInsets.all(AppShapes.space24),
            child: Column(
              children: [
                ExpressivePolygonBadge(
                  icon: Icons.music_note_rounded,
                  size: 72,
                  iconSize: 36,
                  backgroundColor: colorScheme.primaryContainer,
                  foregroundColor: colorScheme.onPrimaryContainer,
                ),
                const SizedBox(height: AppShapes.space16),
                Text('Resonance', style: theme.textTheme.headlineSmall),
                const SizedBox(height: 4),
                Text(
                  'Version 1.1.3 (Release Build)',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppShapes.space16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(AppShapes.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.verified_user_rounded,
                        color: colorScheme.onSecondaryContainer,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '100% Offline • Zero Telemetry',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSecondaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppShapes.space24),

          const ExpressiveSectionHeader(
            title: 'Privacy',
            subtitle: 'What Resonance can and cannot do',
          ),
          ExpressiveGroupedList(
            elevated: true,
            items: [
              ExpressiveGroupedItem(
                padding: const EdgeInsets.all(AppShapes.space16),
                child: _buildInvariantTile(
                  context,
                  icon: Icons.wifi_off_rounded,
                  title: 'Zero Network Permissions',
                  subtitle: 'Resonance does not include android.permission.INTERNET. It cannot make any web requests or transmit data.',
                ),
              ),
              ExpressiveGroupedItem(
                padding: const EdgeInsets.all(AppShapes.space16),
                child: _buildInvariantTile(
                  context,
                  icon: Icons.shield_rounded,
                  title: 'Zero SDK Analytics or Trackers',
                  subtitle: 'No Firebase, Sentry, Google Analytics, or remote loggers. Your listening history never leaves your device.',
                ),
              ),
              ExpressiveGroupedItem(
                padding: const EdgeInsets.all(AppShapes.space16),
                child: _buildInvariantTile(
                  context,
                  icon: Icons.sd_card_rounded,
                  title: 'Read-Only Media Access',
                  subtitle: 'Queries only local audio media and album covers without write access or file tampering.',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppShapes.space24),

          const ExpressiveSectionHeader(
            title: 'Architecture & Design',
            subtitle: 'Core stack & local persistence',
          ),
          ExpressiveGroupedList(
            elevated: true,
            items: [
              ExpressiveGroupedItem(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppShapes.space16,
                  vertical: 14,
                ),
                child: _buildSpecTile(
                  context,
                  'UI Framework',
                  'Flutter 3 & M3 Expressive',
                ),
              ),
              ExpressiveGroupedItem(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppShapes.space16,
                  vertical: 14,
                ),
                child: _buildSpecTile(
                  context,
                  'State Management',
                  'flutter_bloc & Clean Arch',
                ),
              ),
              ExpressiveGroupedItem(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppShapes.space16,
                  vertical: 14,
                ),
                child: _buildSpecTile(
                  context,
                  'Audio Engine',
                  'Native pitch/speed playback',
                ),
              ),
              ExpressiveGroupedItem(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppShapes.space16,
                  vertical: 14,
                ),
                child: _buildSpecTile(
                  context,
                  'Local Storage',
                  'Hive key-value store',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppShapes.space24),

          const ExpressiveSectionHeader(
            title: 'Developer & Source',
            subtitle: 'Tap any link to copy URL (offline-safe)',
          ),
          ExpressiveGroupedList(
            elevated: true,
            items: [
              ExpressiveGroupedItem(
                onTap: () =>
                    _copyLink(context, 'GitHub profile', _githubProfileUrl),
                padding: const EdgeInsets.all(AppShapes.space16),
                child: _buildInvariantTile(
                  context,
                  icon: Icons.person_rounded,
                  title: 'Developer • $_developerHandle',
                  subtitle: _githubProfileUrl,
                ),
              ),
              ExpressiveGroupedItem(
                onTap: () => _copyLink(context, 'Repository URL', _repoUrl),
                padding: const EdgeInsets.all(AppShapes.space16),
                child: _buildInvariantTile(
                  context,
                  icon: Icons.code_rounded,
                  title: 'Source Repository',
                  subtitle: _repoDisplay,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppShapes.space24),

          OutlinedButton.icon(
            icon: const Icon(Icons.source_rounded),
            label: const Text('View Open Source Licenses'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppShapes.row),
              ),
            ),
            onPressed: () {
              showLicensePage(
                context: context,
                applicationName: 'Resonance',
                applicationVersion: '1.1.3',
                applicationIcon: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Icon(
                    Icons.music_note_rounded,
                    color: colorScheme.primary,
                    size: 36,
                  ),
                ),
                applicationLegalese: '100% Offline Music Player • Zero Telemetry & Privacy First',
              );
            },
          ),
          const SizedBox(height: AppShapes.space32),
        ],
      ),
    );
  }

  Widget _buildInvariantTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExpressivePolygonBadge(
          icon: icon,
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
              Text(title, style: theme.textTheme.titleSmall),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSpecTile(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: theme.textTheme.titleSmall),
        const SizedBox(width: AppShapes.space12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
