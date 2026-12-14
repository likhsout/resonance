import 'package:flutter_test/flutter_test.dart';
import 'package:resonance/domain/folder_filter.dart';
import 'package:resonance/domain/navigation_enums.dart';

void main() {
  group('FolderFilter Domain Model Tests', () {
    test('default FolderFilter allows tracks when no exclusion rules', () {
      const filter = FolderFilter();
      expect(filter.mode, equals(FolderFilterMode.allExceptHidden));
      expect(filter.includedPaths, isEmpty);
      expect(filter.excludedPaths, isEmpty);
      expect(filter.minDurationSeconds, equals(0));
      expect(
        filter.isTrackAllowed('/storage/emulated/0/Music/song.mp3', 200000),
        isTrue,
      );
    });

    test('isTrackAllowed respects excluded paths in allExceptHidden mode', () {
      const filter = FolderFilter(
        mode: FolderFilterMode.allExceptHidden,
        excludedPaths: {'/storage/emulated/0/Music/Shorts'},
      );

      expect(
        filter.isTrackAllowed('/storage/emulated/0/Music/song.mp3', 200000),
        isTrue,
      );
      expect(
        filter.isTrackAllowed(
          '/storage/emulated/0/Music/Shorts/clip.mp3',
          200000,
        ),
        isFalse,
      );
    });

    test('isTrackAllowed respects included paths in onlySelected mode', () {
      const empty = FolderFilter(mode: FolderFilterMode.onlySelected);
      expect(empty.isFolderVisible('/storage/emulated/0/Music'), isFalse);

      final toggled = empty.withFolderVisibility(
        '/storage/emulated/0/Music',
        true,
      );
      expect(toggled.isFolderVisible('/storage/emulated/0/Music'), isTrue);
      expect(
        toggled.isTrackAllowed('/storage/emulated/0/Music/song.mp3', 200000),
        isTrue,
      );
      expect(
        toggled.isTrackAllowed(
          '/storage/emulated/0/Download/other.mp3',
          200000,
        ),
        isFalse,
      );
    });

    test(
      'a hidden folder covers its subfolders but not look-alike siblings',
      () {
        const filter = FolderFilter(
          excludedPaths: {'/storage/emulated/0/Music'},
        );

        expect(
          filter.isTrackAllowed('/storage/emulated/0/Music/a.mp3', 200000),
          isFalse,
        );
        expect(
          filter.isTrackAllowed('/storage/emulated/0/Music/Live/b.mp3', 200000),
          isFalse,
        );
        expect(
          filter.isTrackAllowed('/storage/emulated/0/MusicOld/c.mp3', 200000),
          isTrue,
        );
        expect(
          filter.isTrackAllowed(
            'file:///storage/emulated/0/music/d.mp3',
            200000,
          ),
          isFalse,
        );
        expect(filter.isFolderVisible('/storage/emulated/0/Music/'), isFalse);
        expect(filter.isFolderVisible('/storage/emulated/0/Download'), isTrue);
      },
    );

    test('minDurationSeconds filters out shorter tracks', () {
      const filter = FolderFilter(minDurationSeconds: 30);
      expect(
        filter.isTrackAllowed('/storage/emulated/0/Music/short.mp3', 29000),
        isFalse,
      );
      expect(
        filter.isTrackAllowed('/storage/emulated/0/Music/long.mp3', 30000),
        isTrue,
      );
      expect(
        filter.isTrackAllowed('/storage/emulated/0/Music/longer.mp3', 60000),
        isTrue,
      );
    });

    test('copyWith updates fields correctly', () {
      const filter = FolderFilter();
      final updated = filter.copyWith(
        mode: FolderFilterMode.onlySelected,
        excludedPaths: {'/storage/Podcasts'},
        minDurationSeconds: 15,
      );

      expect(updated.mode, equals(FolderFilterMode.onlySelected));
      expect(updated.excludedPaths, contains('/storage/Podcasts'));
      expect(updated.minDurationSeconds, equals(15));
    });
  });
}
