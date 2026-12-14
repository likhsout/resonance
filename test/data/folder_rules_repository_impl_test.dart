import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mocktail/mocktail.dart';
import 'package:resonance/data/folder_rules_repository_impl.dart';
import 'package:resonance/domain/folder_filter.dart';
import 'package:resonance/domain/navigation_enums.dart';

class MockBox extends Mock implements Box {}

void main() {
  late MockBox mockBox;
  late FolderRulesRepositoryImpl repository;

  setUp(() {
    mockBox = MockBox();
    repository = FolderRulesRepositoryImpl(mockBox);
  });

  group('FolderRulesRepositoryImpl Tests', () {
    test('getFolderFilter returns default filter when box is empty', () async {
      when(() => mockBox.get('filter_mode', defaultValue: 'allExceptHidden'))
          .thenReturn('allExceptHidden');
      when(() => mockBox.get('excluded_paths', defaultValue: any(named: 'defaultValue')))
          .thenReturn(<String>[]);
      when(() => mockBox.get('included_paths', defaultValue: any(named: 'defaultValue')))
          .thenReturn(<String>[]);
      when(() => mockBox.get('custom_paths', defaultValue: any(named: 'defaultValue')))
          .thenReturn(<String>[]);
      when(() => mockBox.get('min_duration_seconds', defaultValue: 0))
          .thenReturn(0);

      final filter = await repository.getFolderFilter();

      expect(filter.mode, equals(FolderFilterMode.allExceptHidden));
      expect(filter.excludedPaths, isEmpty);
      expect(filter.includedPaths, isEmpty);
      expect(filter.minDurationSeconds, equals(0));
    });

    test('getFolderFilter parses saved exclusions and duration', () async {
      when(() => mockBox.get('filter_mode', defaultValue: 'allExceptHidden'))
          .thenReturn('onlySelected');
      when(() => mockBox.get('excluded_paths', defaultValue: any(named: 'defaultValue')))
          .thenReturn(['/storage/emulated/0/WhatsApp/Media']);
      when(() => mockBox.get('included_paths', defaultValue: any(named: 'defaultValue')))
          .thenReturn(['/storage/emulated/0/Music']);
      when(() => mockBox.get('custom_paths', defaultValue: any(named: 'defaultValue')))
          .thenReturn(['/storage/emulated/0/Recordings']);
      when(() => mockBox.get('min_duration_seconds', defaultValue: 0))
          .thenReturn(30);

      final filter = await repository.getFolderFilter();

      expect(filter.mode, equals(FolderFilterMode.onlySelected));
      expect(filter.excludedPaths, contains('/storage/emulated/0/WhatsApp/Media'));
      expect(filter.includedPaths, contains('/storage/emulated/0/Music'));
      expect(filter.customPaths, contains('/storage/emulated/0/Recordings'));
      expect(filter.minDurationSeconds, equals(30));
    });

    test('saveFolderFilter serializes filter into box', () async {
      when(() => mockBox.put(any(), any())).thenAnswer((_) async {});

      const filter = FolderFilter(
        mode: FolderFilterMode.allExceptHidden,
        excludedPaths: {'/Download', '/Ringtones'},
        includedPaths: {'/Music'},
        customPaths: {'/Recordings'},
        minDurationSeconds: 15,
      );

      await repository.saveFolderFilter(filter);

      verify(() => mockBox.put('filter_mode', 'allExceptHidden')).called(1);
      verify(() => mockBox.put('excluded_paths', any(that: containsAll(['/Download', '/Ringtones'])))).called(1);
      verify(() => mockBox.put('included_paths', any(that: containsAll(['/Music'])))).called(1);
      verify(() => mockBox.put('custom_paths', any(that: containsAll(['/Recordings'])))).called(1);
      verify(() => mockBox.put('min_duration_seconds', 15)).called(1);
    });
  });
}
