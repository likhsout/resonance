import 'package:hive/hive.dart';

import '../domain/settings_repository.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  final Box _box;

  static const _keyThemeMode = 'theme_mode';
  static const _keyKeepPosition = 'keep_position_enabled';
  static const _keyAccentColorKey = 'accent_color_key';
  static const _keyFilterShortAudio = 'filter_short_audio';
  static const _keyAmoledDark = 'amoled_dark';
  static const _keyCrossfadeSec = 'crossfade_sec';
  static const _keyProgressBarStyle = 'progressbar_style';
  static const _keyStereoBalance = 'stereo_balance';
  static const _keyReplayGain = 'replaygain_enabled';
  static const _keyStatsOverlay = 'stats_overlay';
  static const _keyResumeMinDuration = 'resume_min_duration_min';

  SettingsRepositoryImpl(this._box);

  @override
  Future<DomainThemeMode> getThemeMode() async {
    final modeVal = _box.get(_keyThemeMode, defaultValue: 'dark');
    final modeStr = modeVal?.toString() ?? 'dark';
    return switch (modeStr) {
      'light' => DomainThemeMode.light,
      'dark' => DomainThemeMode.dark,
      'system' => DomainThemeMode.system,
      _ => DomainThemeMode.dark,
    };
  }

  @override
  Future<void> saveThemeMode(DomainThemeMode mode) async {
    final modeStr = switch (mode) {
      DomainThemeMode.light => 'light',
      DomainThemeMode.dark => 'dark',
      DomainThemeMode.system => 'system',
    };
    await _box.put(_keyThemeMode, modeStr);
  }

  @override
  Future<bool> getKeepPositionEnabled() async {
    final val = _box.get(_keyKeepPosition, defaultValue: true);
    return val is bool ? val : true;
  }

  @override
  Future<void> saveKeepPositionEnabled(bool enabled) async {
    await _box.put(_keyKeepPosition, enabled);
  }

  @override
  Future<String> getAccentColorKey() async {
    final val = _box.get(_keyAccentColorKey, defaultValue: 'dynamic');
    return val?.toString() ?? 'dynamic';
  }

  @override
  Future<void> saveAccentColorKey(String key) async {
    await _box.put(_keyAccentColorKey, key);
  }

  @override
  Future<bool> getFilterShortAudio() async {
    final val = _box.get(_keyFilterShortAudio, defaultValue: false);
    return val is bool ? val : false;
  }

  @override
  Future<void> saveFilterShortAudio(bool filter) async {
    await _box.put(_keyFilterShortAudio, filter);
  }

  @override
  Future<bool> getAmoledDark() async {
    final val = _box.get(_keyAmoledDark, defaultValue: false);
    return val is bool ? val : false;
  }

  @override
  Future<void> saveAmoledDark(bool amoled) async {
    await _box.put(_keyAmoledDark, amoled);
  }

  @override
  Future<int> getCrossfadeSec() async {
    final val = _box.get(_keyCrossfadeSec, defaultValue: 0);
    if (val is num) return val.toInt();
    return 0;
  }

  @override
  Future<void> saveCrossfadeSec(int seconds) async {
    await _box.put(_keyCrossfadeSec, seconds);
  }

  @override
  Future<String> getProgressBarStyle() async {
    final val = _box.get(_keyProgressBarStyle, defaultValue: 'wave');
    return val?.toString() ?? 'wave';
  }

  @override
  Future<void> saveProgressBarStyle(String style) async {
    await _box.put(_keyProgressBarStyle, style);
  }

  @override
  Future<double> getStereoBalance() async {
    final val = _box.get(_keyStereoBalance, defaultValue: 0.0);
    if (val is num) return val.toDouble();
    return 0.0;
  }

  @override
  Future<void> saveStereoBalance(double balance) async {
    await _box.put(_keyStereoBalance, balance);
  }

  @override
  Future<bool> getReplayGainEnabled() async {
    final val = _box.get(_keyReplayGain, defaultValue: true);
    return val is bool ? val : true;
  }

  @override
  Future<void> saveReplayGainEnabled(bool enabled) async {
    await _box.put(_keyReplayGain, enabled);
  }

  @override
  Future<bool> getStatsOverlayEnabled() async {
    final val = _box.get(_keyStatsOverlay, defaultValue: false);
    return val is bool ? val : false;
  }

  @override
  Future<void> saveStatsOverlayEnabled(bool enabled) async {
    await _box.put(_keyStatsOverlay, enabled);
  }

  @override
  Future<int> getResumeMinDurationMin() async {
    final val = _box.get(_keyResumeMinDuration, defaultValue: 0);
    return val is int && val >= 0 ? val : 0;
  }

  @override
  Future<void> saveResumeMinDurationMin(int minutes) async {
    await _box.put(_keyResumeMinDuration, minutes < 0 ? 0 : minutes);
  }
}
