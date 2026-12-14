/// Pure Dart domain representation of theme modes.
enum DomainThemeMode { system, light, dark }

/// Abstract domain repository contract for user settings.
abstract class SettingsRepository {
  Future<DomainThemeMode> getThemeMode();
  Future<void> saveThemeMode(DomainThemeMode mode);
  Future<bool> getKeepPositionEnabled();
  Future<void> saveKeepPositionEnabled(bool enabled);
  Future<String> getAccentColorKey();
  Future<void> saveAccentColorKey(String key);
  Future<bool> getFilterShortAudio();
  Future<void> saveFilterShortAudio(bool filter);
  Future<bool> getAmoledDark();
  Future<void> saveAmoledDark(bool amoled);
  Future<int> getCrossfadeSec();
  Future<void> saveCrossfadeSec(int seconds);
  Future<String> getProgressBarStyle();
  Future<void> saveProgressBarStyle(String style);
  Future<double> getStereoBalance();
  Future<void> saveStereoBalance(double balance);
  Future<bool> getReplayGainEnabled();
  Future<void> saveReplayGainEnabled(bool enabled);

  /// Whether the live "Stats for nerds" panel is shown on Now Playing.
  Future<bool> getStatsOverlayEnabled();
  Future<void> saveStatsOverlayEnabled(bool enabled);

  /// Tracks shorter than this many minutes never resume from a saved
  /// position. 0 means every track is remembered.
  Future<int> getResumeMinDurationMin();
  Future<void> saveResumeMinDurationMin(int minutes);
}
