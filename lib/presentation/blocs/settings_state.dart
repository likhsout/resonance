import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

class SettingsState extends Equatable {
  final ThemeMode themeMode;
  final bool keepPositionEnabled;
  final String accentColorKey;
  final bool filterShortAudio;
  final bool amoledDark;
  final int crossfadeSec;
  final String progressBarStyle;
  final double stereoBalance;
  final bool replayGainEnabled;
  final bool statsOverlayEnabled;
  final int resumeMinDurationMin;
  final bool isLoaded;

  const SettingsState({
    this.themeMode = ThemeMode.dark,
    this.keepPositionEnabled = true,
    this.accentColorKey = 'dynamic',
    this.filterShortAudio = false,
    this.amoledDark = false,
    this.crossfadeSec = 0,
    this.progressBarStyle = 'wave',
    this.stereoBalance = 0.0,
    this.replayGainEnabled = true,
    this.statsOverlayEnabled = false,
    this.resumeMinDurationMin = 0,
    this.isLoaded = false,
  });

  SettingsState copyWith({
    ThemeMode? themeMode,
    bool? keepPositionEnabled,
    String? accentColorKey,
    bool? filterShortAudio,
    bool? amoledDark,
    int? crossfadeSec,
    String? progressBarStyle,
    double? stereoBalance,
    bool? replayGainEnabled,
    bool? statsOverlayEnabled,
    int? resumeMinDurationMin,
    bool? isLoaded,
  }) {
    return SettingsState(
      themeMode: themeMode ?? this.themeMode,
      keepPositionEnabled: keepPositionEnabled ?? this.keepPositionEnabled,
      accentColorKey: accentColorKey ?? this.accentColorKey,
      filterShortAudio: filterShortAudio ?? this.filterShortAudio,
      amoledDark: amoledDark ?? this.amoledDark,
      crossfadeSec: crossfadeSec ?? this.crossfadeSec,
      progressBarStyle: progressBarStyle ?? this.progressBarStyle,
      stereoBalance: stereoBalance ?? this.stereoBalance,
      replayGainEnabled: replayGainEnabled ?? this.replayGainEnabled,
      statsOverlayEnabled: statsOverlayEnabled ?? this.statsOverlayEnabled,
      resumeMinDurationMin: resumeMinDurationMin ?? this.resumeMinDurationMin,
      isLoaded: isLoaded ?? this.isLoaded,
    );
  }

  @override
  List<Object?> get props => [
    themeMode,
    keepPositionEnabled,
    accentColorKey,
    filterShortAudio,
    amoledDark,
    crossfadeSec,
    progressBarStyle,
    stereoBalance,
    replayGainEnabled,
    statsOverlayEnabled,
    resumeMinDurationMin,
    isLoaded,
  ];
}
