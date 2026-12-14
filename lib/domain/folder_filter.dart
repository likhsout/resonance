import 'package:equatable/equatable.dart';

import 'navigation_enums.dart';

/// Entity representing folder filtering rules in Resonance.
///
/// Rules are folder paths. A rule covers the folder itself and everything
/// beneath it, and never a sibling that merely shares a name prefix
/// (`/Music` does not cover `/MusicOld`).
class FolderFilter extends Equatable {
  final FolderFilterMode mode;
  final Set<String> excludedPaths;
  final Set<String> includedPaths;

  /// Locations the user added by hand, listed in the folder manager even
  /// when no scanned track currently lives directly in them.
  final Set<String> customPaths;
  final int minDurationSeconds;

  const FolderFilter({
    this.mode = FolderFilterMode.allExceptHidden,
    this.excludedPaths = const {},
    this.includedPaths = const {},
    this.customPaths = const {},
    this.minDurationSeconds = 0,
  });

  FolderFilter copyWith({
    FolderFilterMode? mode,
    Set<String>? excludedPaths,
    Set<String>? includedPaths,
    Set<String>? customPaths,
    int? minDurationSeconds,
  }) {
    return FolderFilter(
      mode: mode ?? this.mode,
      excludedPaths: excludedPaths ?? this.excludedPaths,
      includedPaths: includedPaths ?? this.includedPaths,
      customPaths: customPaths ?? this.customPaths,
      minDurationSeconds: minDurationSeconds ?? this.minDurationSeconds,
    );
  }

  /// Canonical form used for comparisons: no scheme, no trailing slash,
  /// case-insensitive (Android shared storage is case-insensitive).
  static String normalize(String path) {
    var p = path.trim();
    if (p.startsWith('file://')) p = p.substring(7);
    while (p.length > 1 && p.endsWith('/')) {
      p = p.substring(0, p.length - 1);
    }
    return p.toLowerCase();
  }

  /// Folder containing the file at [fileUri].
  static String parentOf(String fileUri) {
    var p = fileUri.startsWith('file://') ? fileUri.substring(7) : fileUri;
    final slash = p.lastIndexOf('/');
    if (slash > 0) p = p.substring(0, slash);
    return p;
  }

  /// Whether [folder] is [rule] itself or lies beneath it.
  static bool isWithin(String folder, String rule) {
    final f = normalize(folder);
    final r = normalize(rule);
    if (r.isEmpty) return false;
    return f == r || f.startsWith(r.endsWith('/') ? r : '$r/');
  }

  /// Whether tracks directly in [folderPath] are shown in the library.
  bool isFolderVisible(String folderPath) {
    if (mode == FolderFilterMode.allExceptHidden) {
      return !excludedPaths.any((rule) => isWithin(folderPath, rule));
    }
    if (includedPaths.isEmpty) return false;
    return includedPaths.any((rule) => isWithin(folderPath, rule));
  }

  Set<String> get _activeRules =>
      mode == FolderFilterMode.allExceptHidden ? excludedPaths : includedPaths;

  /// The rule on a parent folder that decides [folderPath]'s visibility, if
  /// any. While one exists the folder cannot be toggled on its own.
  String? inheritedRuleFor(String folderPath) {
    final self = normalize(folderPath);
    for (final rule in _activeRules) {
      if (normalize(rule) != self && isWithin(folderPath, rule)) return rule;
    }
    return null;
  }

  /// Copy of this filter with [folderPath] shown or hidden.
  FolderFilter withFolderVisibility(String folderPath, bool visible) {
    final self = normalize(folderPath);
    final rules = _activeRules.where((r) => normalize(r) != self).toSet();
    final hiding = mode == FolderFilterMode.allExceptHidden;
    // In "hide" mode a rule hides; in "only selected" mode a rule shows.
    if (hiding != visible) rules.add(folderPath);
    return hiding
        ? copyWith(excludedPaths: rules)
        : copyWith(includedPaths: rules);
  }

  bool isTrackAllowed(String trackUri, int durationMs) {
    if (minDurationSeconds > 0 && durationMs < minDurationSeconds * 1000) {
      return false;
    }
    return isFolderVisible(parentOf(trackUri));
  }

  @override
  List<Object?> get props => [
    mode,
    excludedPaths,
    includedPaths,
    customPaths,
    minDurationSeconds,
  ];
}
