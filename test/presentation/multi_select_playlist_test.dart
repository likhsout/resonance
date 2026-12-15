import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:resonance/core/theme/app_theme.dart';
import 'package:resonance/domain/playlist.dart';
import 'package:resonance/domain/playlist_repository.dart';
import 'package:resonance/domain/track.dart';
import 'package:resonance/presentation/blocs/favorites_cubit.dart';
import 'package:resonance/presentation/blocs/library_bloc.dart';
import 'package:resonance/presentation/blocs/library_state.dart';
import 'package:resonance/presentation/blocs/player_bloc.dart';
import 'package:resonance/presentation/blocs/player_state.dart';
import 'package:resonance/presentation/blocs/playlist_cubit.dart';
import 'package:resonance/presentation/pages/library_page.dart';

class _MockPlaylistRepo extends Mock implements PlaylistRepository {}

class _MockLibraryBloc extends Mock implements LibraryBloc {}

class _MockPlayerBloc extends Mock implements PlayerBloc {}

class _MockFavoritesCubit extends Mock implements FavoritesCubit {}

class _FakeTrack extends Fake implements Track {}

void main() {
  const t1 = Track(
    id: '101',
    title: 'Alpha',
    artist: 'Artist A',
    album: 'Album 1',
    durationMs: 180000,
    uri: '/storage/a.mp3',
  );
  const t2 = Track(
    id: '102',
    title: 'Beta',
    artist: 'Artist B',
    album: 'Album 1',
    durationMs: 200000,
    uri: '/storage/b.mp3',
  );

  setUpAll(() {
    registerFallbackValue(_FakeTrack());
  });

  test(
    'PlaylistCubit.addTracksToPlaylist adds all tracks with one reload',
    () async {
      final repo = _MockPlaylistRepo();
      const playlist = Playlist(
        id: 'p1',
        name: 'Mix',
        tracks: [],
        createdAt: 1,
      );
      when(() => repo.getPlaylists()).thenAnswer((_) async => [playlist]);
      when(() => repo.addTrackToPlaylist(any(), any()))
          .thenAnswer((_) async {});

      final cubit = PlaylistCubit(repo);
      await Future<void>.delayed(Duration.zero);
      clearInteractions(repo);
      when(() => repo.getPlaylists()).thenAnswer(
        (_) async => [
          playlist.copyWith(tracks: [t1, t2]),
        ],
      );

      await cubit.addTracksToPlaylist('p1', [t1, t2]);

      verify(() => repo.addTrackToPlaylist('p1', t1)).called(1);
      verify(() => repo.addTrackToPlaylist('p1', t2)).called(1);
      verify(() => repo.getPlaylists()).called(1);
      expect(cubit.state.playlists.first.tracks.length, 2);
      await cubit.close();
    },
  );

  testWidgets(
    'LibraryPage multi-select toggles tracks and batch-adds to playlist',
    (tester) async {
      final repo = _MockPlaylistRepo();
      const playlist = Playlist(
        id: 'p1',
        name: 'Roadtrip',
        tracks: [],
        createdAt: 1,
      );
      when(() => repo.getPlaylists()).thenAnswer((_) async => [playlist]);
      when(() => repo.addTrackToPlaylist(any(), any()))
          .thenAnswer((_) async {});

      final playlistCubit = PlaylistCubit(repo);
      final libraryBloc = _MockLibraryBloc();
      final playerBloc = _MockPlayerBloc();
      final favCubit = _MockFavoritesCubit();

      final libState = const LibraryState(
        status: LibraryStatus.loaded,
        allTracks: [t1, t2],
        visibleTracks: [t1, t2],
        filteredTracks: [t1, t2],
      );
      when(() => libraryBloc.state).thenReturn(libState);
      when(() => libraryBloc.stream).thenAnswer((_) => const Stream.empty());
      when(() => playerBloc.state).thenReturn(const PlayerState());
      when(() => playerBloc.stream).thenAnswer((_) => const Stream.empty());
      when(() => favCubit.state).thenReturn(const <String>{});
      when(() => favCubit.isFavorite(any())).thenReturn(false);
      when(() => favCubit.stream).thenAnswer((_) => const Stream.empty());

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme(),
          home: MultiBlocProvider(
            providers: [
              BlocProvider<LibraryBloc>.value(value: libraryBloc),
              BlocProvider<PlayerBloc>.value(value: playerBloc),
              BlocProvider<FavoritesCubit>.value(value: favCubit),
              BlocProvider<PlaylistCubit>.value(value: playlistCubit),
            ],
            child: const LibraryPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enter multi-select mode.
      await tester.tap(find.byTooltip('Select multiple songs'));
      await tester.pumpAndSettle();
      expect(find.text('0 selected'), findsOneWidget);

      // Select both songs.
      await tester.tap(find.text('Alpha'));
      await tester.pump();
      await tester.tap(find.text('Beta'));
      await tester.pump();
      expect(find.text('2 selected'), findsOneWidget);

      // Open batch Add to Playlist sheet and choose Roadtrip.
      await tester.tap(find.byTooltip('Add to Playlist'));
      await tester.pumpAndSettle();
      expect(find.text('Add 2 songs to…'), findsOneWidget);

      await tester.tap(find.text('Roadtrip'));
      await tester.pumpAndSettle();

      verify(() => repo.addTrackToPlaylist('p1', t1)).called(1);
      verify(() => repo.addTrackToPlaylist('p1', t2)).called(1);
      expect(find.text('0 selected'), findsNothing);
      await playlistCubit.close();
    },
  );
}
