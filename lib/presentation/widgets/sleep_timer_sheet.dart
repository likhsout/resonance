import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/sleep_timer_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/time_formatter.dart';
import '../blocs/player_bloc.dart';
import '../blocs/player_event.dart';
import 'expressive/expressive.dart';

/// Material 3 Expressive sleep timer bottom sheet: presets, end of track,
/// a custom duration (1–240 min) and +5 / +15 min extensions while running.
class SleepTimerSheet extends StatefulWidget {
  const SleepTimerSheet({super.key});

  static const int minMinutes = 1;
  static const int maxMinutes = 240;

  static void show(BuildContext context) {
    showExpressiveModalSheet(
      context: context,
      builder: (ctx) => BlocProvider.value(
        value: context.read<PlayerBloc>(),
        child: const SleepTimerSheet(),
      ),
    );
  }

  /// "1 h 25 min", "45 min".
  static String formatMinutes(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h == 0) return '$m min';
    if (m == 0) return '$h h';
    return '$h h $m min';
  }

  @override
  State<SleepTimerSheet> createState() => _SleepTimerSheetState();
}

class _SleepTimerSheetState extends State<SleepTimerSheet> {
  bool _editingCustom = false;
  int _customMinutes = 20;
  String? _errorText;
  late final TextEditingController _minutesController = TextEditingController(
    text: '$_customMinutes',
  );

  @override
  void dispose() {
    _minutesController.dispose();
    super.dispose();
  }

  VoidCallback _pauseCallback() {
    final playerBloc = context.read<PlayerBloc>();
    return () => playerBloc.add(const PauseRequested());
  }

  void _setCustomMinutes(int minutes, {bool syncField = true}) {
    final clamped = minutes.clamp(
      SleepTimerSheet.minMinutes,
      SleepTimerSheet.maxMinutes,
    );
    setState(() {
      _customMinutes = clamped;
      _errorText = null;
      if (syncField) {
        _minutesController.text = '$clamped';
        _minutesController.selection = TextSelection.collapsed(
          offset: _minutesController.text.length,
        );
      }
    });
  }

  void _toggleCustom() {
    HapticFeedback.selectionClick();
    setState(() {
      _editingCustom = !_editingCustom;
      _errorText = null;
    });
  }

  void _startDuration(Duration duration, String label) {
    HapticFeedback.lightImpact();
    SleepTimerService.instance.startDurationTimer(
      duration,
      onTrigger: _pauseCallback(),
    );
    final messenger = ScaffoldMessenger.maybeOf(context);
    Navigator.pop(context);
    messenger?.showSnackBar(
      SnackBar(content: Text('Sleep timer set for $label')),
    );
  }

  void _startCustom() {
    final parsed = int.tryParse(_minutesController.text.trim());
    if (parsed == null ||
        parsed < SleepTimerSheet.minMinutes ||
        parsed > SleepTimerSheet.maxMinutes) {
      setState(() {
        _errorText =
            'Enter ${SleepTimerSheet.minMinutes}–${SleepTimerSheet.maxMinutes} minutes';
      });
      return;
    }
    _startDuration(
      Duration(minutes: parsed),
      SleepTimerSheet.formatMinutes(parsed),
    );
  }

  void _extend(int minutes) {
    final service = SleepTimerService.instance;
    final remaining = service.remainingTimeNotifier.value;
    if (!service.isActive ||
        service.currentMode != SleepTimerMode.duration ||
        remaining == null) {
      return;
    }
    HapticFeedback.selectionClick();
    final maxDuration = const Duration(minutes: SleepTimerSheet.maxMinutes);
    final extended = remaining + Duration(minutes: minutes);
    service.startDurationTimer(
      extended > maxDuration ? maxDuration : extended,
      onTrigger: _pauseCallback(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final timerService = SleepTimerService.instance;

    return ExpressiveSheet(
      header: Row(
        children: [
          ExpressivePolygonBadge(
            icon: Icons.bedtime_rounded,
            size: 40,
            iconSize: 20,
            backgroundColor: colorScheme.primaryContainer,
            foregroundColor: colorScheme.onPrimaryContainer,
          ),
          const SizedBox(width: 12),
          Text('Sleep Timer', style: theme.textTheme.titleLarge),
        ],
      ),
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ValueListenableBuilder<Duration?>(
            valueListenable: timerService.remainingTimeNotifier,
            builder: (context, remaining, _) {
              final isActive = timerService.isActive;
              final isEndTrack =
                  timerService.currentMode == SleepTimerMode.endOfTrack;

              return AnimatedSize(
                duration: AppMotion.medium,
                curve: AppMotion.emphasized,
                alignment: Alignment.topCenter,
                child: !isActive
                    ? const SizedBox(width: double.infinity)
                    : _ActiveTimerCard(
                        statusText: isEndTrack
                            ? 'Pauses at the end of this track'
                            : 'Pauses in ${remaining != null ? TimeFormatter.formatMs(remaining.inMilliseconds) : ''}',
                        canExtend: !isEndTrack && remaining != null,
                        onExtend: _extend,
                        onCancel: () {
                          HapticFeedback.selectionClick();
                          timerService.cancel();
                          final messenger = ScaffoldMessenger.maybeOf(context);
                          Navigator.pop(context);
                          messenger?.showSnackBar(
                            const SnackBar(
                              content: Text('Sleep timer cancelled'),
                            ),
                          );
                        },
                      ),
              );
            },
          ),
          ExpressiveGroupedList(
            elevated: false,
            items: [
              for (final minutes in const [15, 30, 45, 60])
                _buildTimerItem(
                  context,
                  label: '$minutes Minutes',
                  icon: Icons.timer_outlined,
                  onTap: () => _startDuration(
                    Duration(minutes: minutes),
                    '$minutes minutes',
                  ),
                ),
              _buildTimerItem(
                context,
                label: 'End of Track',
                icon: Icons.skip_next_rounded,
                onTap: () {
                  HapticFeedback.lightImpact();
                  timerService.setEndOfTrack(onTrigger: _pauseCallback());
                  final messenger = ScaffoldMessenger.maybeOf(context);
                  Navigator.pop(context);
                  messenger?.showSnackBar(
                    const SnackBar(
                      content: Text('Playback will pause when track finishes'),
                    ),
                  );
                },
              ),
              _buildTimerItem(
                context,
                label: 'Custom',
                icon: Icons.tune_rounded,
                trailing: AnimatedRotation(
                  turns: _editingCustom ? 0.25 : 0,
                  duration: AppMotion.medium,
                  curve: AppMotion.emphasized,
                  child: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                ),
                onTap: _toggleCustom,
              ),
            ],
          ),
          AnimatedSize(
            duration: AppMotion.medium,
            curve: AppMotion.emphasized,
            alignment: Alignment.topCenter,
            child: _editingCustom
                ? _buildCustomEditor(context)
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomEditor(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(top: AppShapes.space12),
      child: Container(
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(AppShapes.groupedOuter),
        ),
        padding: const EdgeInsets.all(AppShapes.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AnimatedSwitcher(
              duration: AppMotion.quick,
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: ScaleTransition(
                  scale: Tween(begin: 0.92, end: 1.0).animate(anim),
                  child: child,
                ),
              ),
              child: Text(
                SleepTimerSheet.formatMinutes(_customMinutes),
                key: ValueKey(_customMinutes),
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: AppShapes.space8),
            Row(
              children: [
                IconButton.filledTonal(
                  tooltip: '5 minutes less',
                  icon: const Icon(Icons.remove_rounded, size: 18),
                  onPressed: _customMinutes > SleepTimerSheet.minMinutes
                      ? () {
                          HapticFeedback.selectionClick();
                          _setCustomMinutes(_customMinutes - 5);
                        }
                      : null,
                ),
                Expanded(
                  child: Slider(
                    value: _customMinutes.toDouble(),
                    min: SleepTimerSheet.minMinutes.toDouble(),
                    max: SleepTimerSheet.maxMinutes.toDouble(),
                    divisions:
                        SleepTimerSheet.maxMinutes - SleepTimerSheet.minMinutes,
                    label: SleepTimerSheet.formatMinutes(_customMinutes),
                    onChanged: (v) => _setCustomMinutes(v.round()),
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: '5 minutes more',
                  icon: const Icon(Icons.add_rounded, size: 18),
                  onPressed: _customMinutes < SleepTimerSheet.maxMinutes
                      ? () {
                          HapticFeedback.selectionClick();
                          _setCustomMinutes(_customMinutes + 5);
                        }
                      : null,
                ),
              ],
            ),
            const SizedBox(height: AppShapes.space8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('sleep_custom_minutes'),
                    controller: _minutesController,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(3),
                    ],
                    decoration: InputDecoration(
                      labelText: 'Minutes (1–240)',
                      suffixText: 'min',
                      errorText: _errorText,
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onChanged: (text) {
                      final v = int.tryParse(text);
                      if (v != null &&
                          v >= SleepTimerSheet.minMinutes &&
                          v <= SleepTimerSheet.maxMinutes) {
                        _setCustomMinutes(v, syncField: false);
                      }
                    },
                    onSubmitted: (_) => _startCustom(),
                  ),
                ),
                const SizedBox(width: 10),
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: FilledButton(
                    onPressed: _startCustom,
                    child: const Text('Start'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  ExpressiveGroupedItem _buildTimerItem(
    BuildContext context, {
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ExpressiveGroupedItem(
      onTap: onTap,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        leading: Icon(icon, color: colorScheme.primary),
        title: Text(label, style: theme.textTheme.bodyLarge),
        trailing:
            trailing ?? const Icon(Icons.arrow_forward_ios_rounded, size: 14),
      ),
    );
  }
}

class _ActiveTimerCard extends StatelessWidget {
  final String statusText;
  final bool canExtend;
  final ValueChanged<int> onExtend;
  final VoidCallback onCancel;

  const _ActiveTimerCard({
    required this.statusText,
    required this.canExtend,
    required this.onExtend,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final fg = colorScheme.onPrimaryContainer;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(AppShapes.row),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.hourglass_bottom_rounded, color: fg, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  statusText,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                onPressed: onCancel,
                child: Text(
                  'Cancel',
                  style: theme.textTheme.labelLarge?.copyWith(color: fg),
                ),
              ),
            ],
          ),
          if (canExtend) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const SizedBox(width: 34),
                for (final minutes in const [5, 15]) ...[
                  ActionChip(
                    avatar: Icon(Icons.add_rounded, size: 16, color: fg),
                    label: Text('$minutes min'),
                    labelStyle: theme.textTheme.labelLarge?.copyWith(color: fg),
                    backgroundColor: colorScheme.primaryContainer,
                    side: BorderSide(color: fg.withValues(alpha: 0.3)),
                    onPressed: () => onExtend(minutes),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}
