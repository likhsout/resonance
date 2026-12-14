import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/settings_repository.dart';
import 'settings_event.dart';
import 'settings_state.dart';

class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  final SettingsRepository _repository;

  SettingsBloc(this._repository) : super(const SettingsState()) {
    on<LoadSettingsEvent>(_onLoadSettings);
    on<ChangeThemeModeEvent>(_onChangeThemeMode);
    on<ToggleKeepPositionEvent>(_onToggleKeepPosition);
    on<ChangeAccentColorEvent>(_onChangeAccentColor);
    on<ToggleFilterShortAudioEvent>(_onToggleFilterShortAudio);
    on<ToggleAmoledDarkEvent>(_onToggleAmoledDark);
    on<ChangeCrossfadeSecEvent>(_onChangeCrossfadeSec);
    on<ChangeProgressBarStyleEvent>(_onChangeProgressBarStyle);
    on<ChangeStereoBalanceEvent>(_onChangeStereoBalance);
    on<ToggleReplayGainEvent>(_onToggleReplayGain);
    on<ToggleStatsOverlayEvent>(_onToggleStatsOverlay);
    on<ChangeResumeMinDurationEvent>(_onChangeResumeMinDuration);
  }

  Future<void> _onToggleStatsOverlay(
    ToggleStatsOverlayEvent event,
    Emitter<SettingsState> emit,
  ) async {
    emit(state.copyWith(statsOverlayEnabled: event.enabled));
    try {
      await _repository.saveStatsOverlayEnabled(event.enabled);
    } catch (e) {
      debugPrint('SettingsBloc: failed to save stats overlay: $e');
    }
  }

  Future<void> _onChangeResumeMinDuration(
    ChangeResumeMinDurationEvent event,
    Emitter<SettingsState> emit,
  ) async {
    final minutes = event.minutes < 0 ? 0 : event.minutes;
    emit(state.copyWith(resumeMinDurationMin: minutes));
    try {
      await _repository.saveResumeMinDurationMin(minutes);
    } catch (e) {
      debugPrint('SettingsBloc: failed to save resume threshold: $e');
    }
  }

  Future<void> _onLoadSettings(
    LoadSettingsEvent event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      final domainMode = await _repository.getThemeMode();
      final keep = await _repository.getKeepPositionEnabled();
      final accentKey = await _repository.getAccentColorKey();
      final filter = await _repository.getFilterShortAudio();
      final amoled = await _repository.getAmoledDark();
      final crossfade = await _repository.getCrossfadeSec();
      final progressStyle = await _repository.getProgressBarStyle();
      final balance = await _repository.getStereoBalance();
      final replayGain = await _repository.getReplayGainEnabled();

      // Newer settings load on their own so an older store (or a test
      // double that doesn't know them) keeps the defaults.
      var statsOverlay = false;
      var resumeMin = 0;
      try {
        statsOverlay = await _repository.getStatsOverlayEnabled();
        resumeMin = await _repository.getResumeMinDurationMin();
      } catch (e) {
        debugPrint('SettingsBloc: newer settings unavailable: $e');
      }

      final themeMode = switch (domainMode) {
        DomainThemeMode.light => ThemeMode.light,
        DomainThemeMode.dark => ThemeMode.dark,
        DomainThemeMode.system => ThemeMode.system,
      };

      emit(
        state.copyWith(
          themeMode: themeMode,
          keepPositionEnabled: keep,
          accentColorKey: accentKey,
          filterShortAudio: filter,
          amoledDark: amoled,
          crossfadeSec: crossfade,
          progressBarStyle: progressStyle,
          stereoBalance: balance,
          replayGainEnabled: replayGain,
          statsOverlayEnabled: statsOverlay,
          resumeMinDurationMin: resumeMin,
          isLoaded: true,
        ),
      );
    } catch (_) {
      emit(state.copyWith(isLoaded: true));
    }
  }

  Future<void> _onChangeThemeMode(
    ChangeThemeModeEvent event,
    Emitter<SettingsState> emit,
  ) async {
    final domainMode = switch (event.themeMode) {
      ThemeMode.light => DomainThemeMode.light,
      ThemeMode.dark => DomainThemeMode.dark,
      ThemeMode.system => DomainThemeMode.system,
    };
    await _repository.saveThemeMode(domainMode);
    emit(state.copyWith(themeMode: event.themeMode));
  }

  Future<void> _onToggleKeepPosition(
    ToggleKeepPositionEvent event,
    Emitter<SettingsState> emit,
  ) async {
    await _repository.saveKeepPositionEnabled(event.enabled);
    emit(state.copyWith(keepPositionEnabled: event.enabled));
  }

  Future<void> _onChangeAccentColor(
    ChangeAccentColorEvent event,
    Emitter<SettingsState> emit,
  ) async {
    await _repository.saveAccentColorKey(event.accentColorKey);
    emit(state.copyWith(accentColorKey: event.accentColorKey));
  }

  Future<void> _onToggleFilterShortAudio(
    ToggleFilterShortAudioEvent event,
    Emitter<SettingsState> emit,
  ) async {
    await _repository.saveFilterShortAudio(event.filter);
    emit(state.copyWith(filterShortAudio: event.filter));
  }

  Future<void> _onToggleAmoledDark(
    ToggleAmoledDarkEvent event,
    Emitter<SettingsState> emit,
  ) async {
    await _repository.saveAmoledDark(event.amoled);
    emit(state.copyWith(amoledDark: event.amoled));
  }

  Future<void> _onChangeCrossfadeSec(
    ChangeCrossfadeSecEvent event,
    Emitter<SettingsState> emit,
  ) async {
    await _repository.saveCrossfadeSec(event.seconds);
    emit(state.copyWith(crossfadeSec: event.seconds));
  }

  Future<void> _onChangeProgressBarStyle(
    ChangeProgressBarStyleEvent event,
    Emitter<SettingsState> emit,
  ) async {
    await _repository.saveProgressBarStyle(event.style);
    emit(state.copyWith(progressBarStyle: event.style));
  }

  Future<void> _onChangeStereoBalance(
    ChangeStereoBalanceEvent event,
    Emitter<SettingsState> emit,
  ) async {
    await _repository.saveStereoBalance(event.balance);
    emit(state.copyWith(stereoBalance: event.balance));
  }

  Future<void> _onToggleReplayGain(
    ToggleReplayGainEvent event,
    Emitter<SettingsState> emit,
  ) async {
    await _repository.saveReplayGainEnabled(event.enabled);
    emit(state.copyWith(replayGainEnabled: event.enabled));
  }
}
