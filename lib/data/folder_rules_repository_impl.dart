import 'package:hive/hive.dart';

import '../domain/folder_filter.dart';
import '../domain/folder_rules_repository.dart';
import '../domain/navigation_enums.dart';

/// Hive implementation of [FolderRulesRepository] persisting to the 'folder_rules' box.
class FolderRulesRepositoryImpl implements FolderRulesRepository {
  final Box _box;

  static const String _keyMode = 'filter_mode';
  static const String _keyExcluded = 'excluded_paths';
  static const String _keyIncluded = 'included_paths';
  static const String _keyCustom = 'custom_paths';
  static const String _keyMinDuration = 'min_duration_seconds';

  const FolderRulesRepositoryImpl(this._box);

  @override
  Future<FolderFilter> getFolderFilter() async {
    final modeStr = _box.get(_keyMode, defaultValue: 'allExceptHidden') as String;
    final mode = modeStr == 'onlySelected'
        ? FolderFilterMode.onlySelected
        : FolderFilterMode.allExceptHidden;

    final rawExcluded = _box.get(_keyExcluded, defaultValue: <String>[]);
    final excluded = (rawExcluded as List).map((e) => e.toString()).toSet();

    final rawIncluded = _box.get(_keyIncluded, defaultValue: <String>[]);
    final included = (rawIncluded as List).map((e) => e.toString()).toSet();

    final rawCustom = _box.get(_keyCustom, defaultValue: <String>[]);
    final custom = (rawCustom as List).map((e) => e.toString()).toSet();

    final minDuration = _box.get(_keyMinDuration, defaultValue: 0) as int;

    return FolderFilter(
      mode: mode,
      excludedPaths: excluded,
      includedPaths: included,
      customPaths: custom,
      minDurationSeconds: minDuration,
    );
  }

  @override
  Future<void> saveFolderFilter(FolderFilter filter) async {
    await _box.put(_keyMode, filter.mode == FolderFilterMode.onlySelected ? 'onlySelected' : 'allExceptHidden');
    await _box.put(_keyExcluded, filter.excludedPaths.toList());
    await _box.put(_keyIncluded, filter.includedPaths.toList());
    await _box.put(_keyCustom, filter.customPaths.toList());
    await _box.put(_keyMinDuration, filter.minDurationSeconds);
  }
}
