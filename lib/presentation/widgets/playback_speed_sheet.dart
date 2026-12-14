import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/app_theme.dart';
import '../blocs/player_bloc.dart';
import '../blocs/player_event.dart';
import '../blocs/player_state.dart';
import 'expressive/expressive.dart';

/// Interactive playback speed sheet featuring a continuous precision slider
/// (0.5x - 2.5x), ±0.05x fine steppers, preset pills, and a custom speed input
/// (0.25x - 4.00x).
class PlaybackSpeedSheet extends StatefulWidget {
  const PlaybackSpeedSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showExpressiveModalSheet<void>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: context.read<PlayerBloc>(),
        child: const PlaybackSpeedSheet(),
      ),
    );
  }

  @override
  State<PlaybackSpeedSheet> createState() => _PlaybackSpeedSheetState();
}

class _PlaybackSpeedSheetState extends State<PlaybackSpeedSheet> {
  static const double _minSpeed = 0.25;
  static const double _maxSpeed = 4.0;
  static const double _sliderMin = 0.5;
  static const double _sliderMax = 2.5;
  static const List<double> _presets = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

  bool _editingCustom = false;
  String? _errorText;
  late final TextEditingController _customController = TextEditingController();

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  void _applySpeed(double speed, {bool haptic = true}) {
    final clamped = double.parse(
      speed.clamp(_minSpeed, _maxSpeed).toStringAsFixed(2),
    );
    if (haptic) {
      HapticFeedback.lightImpact();
    }
    context.read<PlayerBloc>().add(SetPlaybackSpeedRequested(clamped));
  }

  void _toggleCustomEditor(double currentSpeed) {
    HapticFeedback.selectionClick();
    setState(() {
      _editingCustom = !_editingCustom;
      _errorText = null;
      if (_editingCustom) {
        _customController.text = currentSpeed.toStringAsFixed(2);
        _customController.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _customController.text.length,
        );
      }
    });
  }

  void _submitCustomSpeed() {
    final raw = _customController.text.trim().replaceAll(',', '.');
    final parsed = double.tryParse(raw);
    if (parsed == null || parsed < _minSpeed || parsed > _maxSpeed) {
      setState(() {
        _errorText = 'Enter a speed between ${_minSpeed}x and ${_maxSpeed}x';
      });
      return;
    }
    _applySpeed(parsed);
    setState(() {
      _editingCustom = false;
      _errorText = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return BlocBuilder<PlayerBloc, PlayerState>(
      buildWhen: (prev, curr) => prev.playbackSpeed != curr.playbackSpeed,
      builder: (context, state) {
        final currentSpeed = state.playbackSpeed;
        final isCustomValue = _presets.every(
          (p) => (currentSpeed - p).abs() >= 0.01,
        );

        return ExpressiveSheet(
          header: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  ExpressivePolygonBadge(
                    icon: Icons.speed_rounded,
                    size: 40,
                    iconSize: 20,
                    backgroundColor: colorScheme.primaryContainer,
                    foregroundColor: colorScheme.onPrimaryContainer,
                  ),
                  const SizedBox(width: 12),
                  Text('Playback Speed', style: theme.textTheme.titleLarge),
                ],
              ),
              InkWell(
                borderRadius: BorderRadius.circular(AppShapes.pill),
                onTap: () => _toggleCustomEditor(currentSpeed),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primary,
                    borderRadius: BorderRadius.circular(AppShapes.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${currentSpeed.toStringAsFixed(2)}x',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: colorScheme.onPrimary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.edit_rounded,
                        size: 14,
                        color: colorScheme.onPrimary,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          body: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 4),
              Row(
                children: [
                  IconButton.filledTonal(
                    tooltip: 'Slower (-0.05x)',
                    icon: const Icon(Icons.remove_rounded, size: 18),
                    onPressed: currentSpeed > _minSpeed
                        ? () => _applySpeed(currentSpeed - 0.05)
                        : null,
                  ),
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 6,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 10,
                        ),
                        activeTrackColor: colorScheme.primary,
                        inactiveTrackColor: colorScheme.surfaceContainerHighest,
                      ),
                      child: Slider(
                        value: currentSpeed.clamp(_sliderMin, _sliderMax),
                        min: _sliderMin,
                        max: _sliderMax,
                        divisions: 40,
                        onChanged: (val) {
                          _applySpeed(val, haptic: false);
                        },
                      ),
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Faster (+0.05x)',
                    icon: const Icon(Icons.add_rounded, size: 18),
                    onPressed: currentSpeed < _maxSpeed
                        ? () => _applySpeed(currentSpeed + 0.05)
                        : null,
                  ),
                ],
              ),
              const SizedBox(height: 12),

              if (_editingCustom) ...[
                Container(
                  decoration: AppDepth.cardDecoration(
                    colorScheme,
                    borderRadius: BorderRadius.circular(AppShapes.row),
                    elevated: false,
                  ),
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _customController,
                          autofocus: true,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          textInputAction: TextInputAction.done,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9.,]'),
                            ),
                          ],
                          decoration: InputDecoration(
                            labelText: 'Custom speed (0.25x – 4.00x)',
                            hintText: 'e.g. 1.15',
                            suffixText: 'x',
                            errorText: _errorText,
                            isDense: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onSubmitted: (_) => _submitCustomSpeed(),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: FilledButton(
                          onPressed: _submitCustomSpeed,
                          child: const Text('Apply'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],

              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  ..._presets.map((preset) {
                    final isSelected = (currentSpeed - preset).abs() < 0.01;
                    return ChoiceChip(
                      label: Text(
                        preset == 1.0 ? '1.0x (Normal)' : '${preset}x',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: isSelected
                              ? colorScheme.onPrimaryContainer
                              : colorScheme.onSurface,
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: colorScheme.primaryContainer,
                      onSelected: (_) {
                        _applySpeed(preset);
                        if (_editingCustom) {
                          setState(() => _editingCustom = false);
                        }
                      },
                    );
                  }),
                  ChoiceChip(
                    avatar: Icon(
                      Icons.tune_rounded,
                      size: 16,
                      color: (_editingCustom || isCustomValue)
                          ? colorScheme.onPrimaryContainer
                          : colorScheme.onSurfaceVariant,
                    ),
                    label: Text(
                      isCustomValue
                          ? 'Custom (${currentSpeed.toStringAsFixed(2)}x)'
                          : 'Custom',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: (_editingCustom || isCustomValue)
                            ? colorScheme.onPrimaryContainer
                            : colorScheme.onSurface,
                      ),
                    ),
                    selected: _editingCustom || isCustomValue,
                    selectedColor: colorScheme.primaryContainer,
                    onSelected: (_) => _toggleCustomEditor(currentSpeed),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }
}
