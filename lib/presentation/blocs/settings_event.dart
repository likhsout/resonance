import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

abstract class SettingsEvent extends Equatable {
  const SettingsEvent();

  @override
  List<Object?> get props => [];
}

class LoadSettingsEvent extends SettingsEvent {
  const LoadSettingsEvent();
}

class ChangeThemeModeEvent extends SettingsEvent {
  final ThemeMode themeMode;
  const ChangeThemeModeEvent(this.themeMode);

  @override
  List<Object?> get props => [themeMode];
}

class ToggleKeepPositionEvent extends SettingsEvent {
  final bool enabled;
  const ToggleKeepPositionEvent(this.enabled);

  @override
  List<Object?> get props => [enabled];
}

class ChangeAccentColorEvent extends SettingsEvent {
  final String accentColorKey;
  const ChangeAccentColorEvent(this.accentColorKey);

  @override
  List<Object?> get props => [accentColorKey];
}

class ToggleFilterShortAudioEvent extends SettingsEvent {
  final bool filter;
  const ToggleFilterShortAudioEvent(this.filter);

  @override
  List<Object?> get props => [filter];
}

class ToggleAmoledDarkEvent extends SettingsEvent {
  final bool amoled;
  const ToggleAmoledDarkEvent(this.amoled);

  @override
  List<Object?> get props => [amoled];
}

class ChangeCrossfadeSecEvent extends SettingsEvent {
  final int seconds;
  const ChangeCrossfadeSecEvent(this.seconds);

  @override
  List<Object?> get props => [seconds];
}

class ChangeProgressBarStyleEvent extends SettingsEvent {
  final String style;
  const ChangeProgressBarStyleEvent(this.style);

  @override
  List<Object?> get props => [style];
}

class ChangeStereoBalanceEvent extends SettingsEvent {
  final double balance;
  const ChangeStereoBalanceEvent(this.balance);

  @override
  List<Object?> get props => [balance];
}

class ToggleReplayGainEvent extends SettingsEvent {
  final bool enabled;
  const ToggleReplayGainEvent(this.enabled);

  @override
  List<Object?> get props => [enabled];
}

class ToggleStatsOverlayEvent extends SettingsEvent {
  final bool enabled;
  const ToggleStatsOverlayEvent(this.enabled);

  @override
  List<Object?> get props => [enabled];
}

class ChangeResumeMinDurationEvent extends SettingsEvent {
  /// 0 = remember every track.
  final int minutes;
  const ChangeResumeMinDurationEvent(this.minutes);

  @override
  List<Object?> get props => [minutes];
}
