import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:resonance/core/errors.dart';
import 'package:resonance/domain/audio_repository.dart';
import 'package:resonance/domain/folder_filter.dart';
import 'package:resonance/domain/track.dart';
import 'package:resonance/presentation/blocs/library_bloc.dart';
import 'package:resonance/presentation/blocs/library_event.dart';
import 'package:resonance/presentation/blocs/library_state.dart';

class MockAudioRepository extends Mock implements AudioRepository {}

void main() {
  late MockAudioRepository mockRepository;

  const testTrack1 = Track(
    id: '1',
    title: 'Neon Drift',
    artist: 'Antigravity Wave',
    album: 'Offline Horizon',
    durationMs: 200000,
    uri: '/music/track1.mp3',
    isFavorite: false,
  );

  const testTrack2 = Track(
    id: '2',
    title: 'Solar Flare',
    artist: 'Antigravity Wave',
    album: 'Offline Horizon',
    durationMs: 240000,
    uri: '/music/track2.mp3',
    isFavorite: true,
  );

  setUp(() {
    mockRepository = MockAudioRepository();
  });

  group('LibraryBloc Tests', () {
    test('initial state is initial', () {
      final bloc = LibraryBloc(mockRepository);
      expect(bloc.state.status, equals(LibraryStatus.initial));
      expect(bloc.state.allTracks, isEmpty);
      bloc.close();
    });

    blocTest<LibraryBloc, LibraryState>(
      'loads tracks and emits loaded state',
      build: () {
        when(() => mockRepository.getLocalTracks())
            .thenAnswer((_) async => [testTrack1, testTrack2]);
        return LibraryBloc(mockRepository);
      },
      act: (bloc) => bloc.add(const LoadLibraryEvent()),
      expect: () => [
        isA<LibraryState>().having((s) => s.status, 'status', LibraryStatus.loading),
        isA<LibraryState>()
            .having((s) => s.status, 'status', LibraryStatus.loaded)
            .having((s) => s.allTracks.length, 'tracks count', 2),
      ],
    );

    blocTest<LibraryBloc, LibraryState>(
      'emits permissionDenied when repository throws StorageException',
      build: () {
        when(() => mockRepository.getLocalTracks())
            .thenThrow(const StorageException('Storage/Audio permission denied'));
        return LibraryBloc(mockRepository);
      },
      act: (bloc) => bloc.add(const LoadLibraryEvent()),
      expect: () => [
        isA<LibraryState>().having((s) => s.status, 'status', LibraryStatus.loading),
        isA<LibraryState>()
            .having((s) => s.status, 'status', LibraryStatus.permissionDenied),
      ],
    );

    blocTest<LibraryBloc, LibraryState>(
      'filters by category "Favorites"',
      build: () => LibraryBloc(mockRepository),
      seed: () => const LibraryState(
        status: LibraryStatus.loaded,
        allTracks: [testTrack1, testTrack2],
        filteredTracks: [testTrack1, testTrack2],
      ),
      act: (bloc) => bloc.add(const FilterCategoryEvent('Favorites')),
      expect: () => [
        isA<LibraryState>()
            .having((s) => s.activeCategory, 'category', 'Favorites')
            .having((s) => s.filteredTracks.length, 'favorites count', 1)
            .having((s) => s.filteredTracks.first.id, 'favorite track id', '2'),
      ],
    );

    blocTest<LibraryBloc, LibraryState>(
      'filters tracks by search query',
      build: () => LibraryBloc(mockRepository),
      seed: () => const LibraryState(
        status: LibraryStatus.loaded,
        allTracks: [testTrack1, testTrack2],
        filteredTracks: [testTrack1, testTrack2],
      ),
      act: (bloc) => bloc.add(const SearchQueryChangedEvent('Solar')),
      expect: () => [
        isA<LibraryState>()
            .having((s) => s.searchQuery, 'query', 'Solar')
            .having((s) => s.filteredTracks.length, 'search count', 1)
            .having((s) => s.filteredTracks.first.title, 'title', 'Solar Flare'),
      ],
    );

    blocTest<LibraryBloc, LibraryState>(
      'toggles favorite status and updates list',
      build: () {
        when(() => mockRepository.toggleFavorite(testTrack1.id))
            .thenAnswer((_) async {});
        return LibraryBloc(mockRepository);
      },
      seed: () => const LibraryState(
        status: LibraryStatus.loaded,
        allTracks: [testTrack1, testTrack2],
        filteredTracks: [testTrack1, testTrack2],
      ),
      act: (bloc) => bloc.add(ToggleFavoriteTrackEvent(testTrack1.id)),
      expect: () => [
        isA<LibraryState>()
            .having((s) => s.allTracks.first.isFavorite, 'isFavorite', true),
      ],
      verify: (_) {
        verify(() => mockRepository.toggleFavorite(testTrack1.id)).called(1);
      },
    );

    blocTest<LibraryBloc, LibraryState>(
      'sorts tracks by duration descending',
      build: () => LibraryBloc(mockRepository),
      seed: () => const LibraryState(
        status: LibraryStatus.loaded,
        allTracks: [testTrack1, testTrack2],
        filteredTracks: [testTrack1, testTrack2],
      ),
      act: (bloc) => bloc.add(const ChangeSortOptionEvent(TrackSortOption.durationDesc)),
      expect: () => [
        isA<LibraryState>()
            .having((s) => s.sortOption, 'sortOption', TrackSortOption.durationDesc)
            .having((s) => s.filteredTracks.first.title, 'first title', 'Solar Flare'),
      ],
    );
  });

  test('hiding a folder removes its tracks from visibleTracks only', () async {
    const keep = Track(
      id: 'k',
      title: 'Keep',
      artist: 'A',
      album: 'B',
      durationMs: 100000,
      uri: '/storage/emulated/0/Music/keep.mp3',
    );
    const drop = Track(
      id: 'd',
      title: 'Drop',
      artist: 'A',
      album: 'B',
      durationMs: 100000,
      uri: '/storage/emulated/0/MusicOld/drop.mp3',
    );
    when(() => mockRepository.getLocalTracks())
        .thenAnswer((_) async => [keep, drop]);

    final bloc = LibraryBloc(mockRepository);
    bloc.add(const LoadLibraryEvent());
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(bloc.state.visibleTracks, [keep, drop]);

    bloc.add(const UpdateFolderFilterEvent(
      FolderFilter(excludedPaths: {'/storage/emulated/0/MusicOld'}),
    ));
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(bloc.state.allTracks, [keep, drop]);
    expect(bloc.state.visibleTracks, [keep]);
    expect(bloc.state.filteredTracks, [keep]);
    await bloc.close();
  });
}
