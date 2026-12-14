import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:resonance/domain/playback_state.dart';
import 'package:resonance/domain/track.dart';
import 'package:resonance/presentation/blocs/library_bloc.dart';
import 'package:resonance/presentation/blocs/library_state.dart';
import 'package:resonance/presentation/blocs/favorites_cubit.dart';
import 'package:resonance/presentation/blocs/player_bloc.dart';
import 'package:resonance/presentation/blocs/player_event.dart';
import 'package:resonance/presentation/blocs/player_state.dart';
import 'package:resonance/presentation/pages/home_page.dart';

class MockLibraryBloc extends Mock implements LibraryBloc {}
class MockFavoritesCubit extends Mock implements FavoritesCubit {}
class MockPlayerBloc extends Mock implements PlayerBloc {}

void main() {
  group('HomePage Tests', () {
    late MockLibraryBloc mockLib;
    late MockFavoritesCubit mockFav;
    late MockPlayerBloc mockPlayer;

    setUp(() {
      mockLib = MockLibraryBloc();
      mockFav = MockFavoritesCubit();
      mockPlayer = MockPlayerBloc();
    });

    testWidgets('tracks from hidden folders are not shown on Home', (tester) async {
      const shown = Track(
        id: '1',
        title: 'Visible Song',
        artist: 'Artist A',
        album: 'Album X',
        durationMs: 180000,
        uri: '/storage/emulated/0/Music/visible.mp3',
        dateAdded: 100,
      );
      const hidden = Track(
        id: '2',
        title: 'Hidden Voice Note',
        artist: 'Artist B',
        album: 'Album Y',
        durationMs: 200000,
        uri: '/storage/emulated/0/WhatsApp/hidden.mp3',
        dateAdded: 200,
      );
      final state = LibraryState(
        status: LibraryStatus.loaded,
        allTracks: const [shown, hidden],
        visibleTracks: const [shown],
      );

      when(() => mockLib.state).thenReturn(state);
      when(() => mockLib.stream).thenAnswer((_) => Stream.value(state));
      when(() => mockFav.state).thenReturn(<String>{});
      when(() => mockFav.stream).thenAnswer((_) => Stream.value(<String>{}));
      when(() => mockPlayer.state).thenReturn(const PlayerState());
      when(() => mockPlayer.stream).thenAnswer((_) => Stream.value(const PlayerState()));

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<LibraryBloc>.value(value: mockLib),
            BlocProvider<FavoritesCubit>.value(value: mockFav),
            BlocProvider<PlayerBloc>.value(value: mockPlayer),
          ],
          child: MaterialApp(home: HomePage(onNavigateToLibrary: () {})),
        ),
      );
      await tester.pump();

      expect(find.text('Visible Song'), findsOneWidget);
      expect(find.text('Hidden Voice Note'), findsNothing);
      expect(find.text('1 track on this device'), findsOneWidget);
    });

    group('cover play button', () {
      const song = Track(
        id: '7',
        title: 'Cover Song',
        artist: 'Artist C',
        album: 'Album Z',
        durationMs: 180000,
        uri: '/storage/emulated/0/Music/cover.mp3',
        dateAdded: 300,
      );

      setUpAll(() {
        registerFallbackValue(const TogglePlayPauseRequested());
      });

      Future<void> pumpHome(WidgetTester tester, PlayerState playerState) async {
        final state = LibraryState(
          status: LibraryStatus.loaded,
          allTracks: const [song],
          visibleTracks: const [song],
        );
        when(() => mockLib.state).thenReturn(state);
        when(() => mockLib.stream).thenAnswer((_) => const Stream.empty());
        when(() => mockFav.state).thenReturn(<String>{});
        when(() => mockFav.stream).thenAnswer((_) => const Stream.empty());
        when(() => mockPlayer.state).thenReturn(playerState);
        when(() => mockPlayer.stream).thenAnswer((_) => const Stream.empty());
        when(() => mockPlayer.add(any())).thenReturn(null);

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<LibraryBloc>.value(value: mockLib),
              BlocProvider<FavoritesCubit>.value(value: mockFav),
              BlocProvider<PlayerBloc>.value(value: mockPlayer),
            ],
            child: MaterialApp(home: HomePage(onNavigateToLibrary: () {})),
          ),
        );
        await tester.pump();
      }

      testWidgets('starts the track when it is not playing', (tester) async {
        await pumpHome(tester, const PlayerState());

        await tester.tap(find.byTooltip('Play Cover Song'));
        await tester.pump(const Duration(milliseconds: 500));

        final event = verify(() => mockPlayer.add(captureAny())).captured.single;
        expect(event, isA<PlayTrackRequested>());
        expect((event as PlayTrackRequested).track.id, '7');
      });

      testWidgets('pauses the track when it is already playing', (tester) async {
        await pumpHome(
          tester,
          const PlayerState(
            currentTrack: song,
            status: PlaybackStatus.playing,
          ),
        );

        await tester.tap(find.byTooltip('Pause'));
        await tester.pump(const Duration(milliseconds: 500));

        final event = verify(() => mockPlayer.add(captureAny())).captured.single;
        expect(event, isA<TogglePlayPauseRequested>());
      });
    });

    testWidgets('renders cleanly without sliver exception when favorite tracks exist', (tester) async {
      const testTrack1 = Track(
        id: '1',
        title: 'Song One',
        artist: 'Artist A',
        album: 'Album X',
        durationMs: 180000,
        uri: '/storage/song1.mp3',
        dateAdded: 100,
      );
      const testTrack2 = Track(
        id: '2',
        title: 'Song Two',
        artist: 'Artist B',
        album: 'Album Y',
        durationMs: 200000,
        uri: '/storage/song2.mp3',
        dateAdded: 200,
      );

      when(() => mockLib.state).thenReturn(const LibraryState(
        status: LibraryStatus.loaded,
        allTracks: [testTrack1, testTrack2],
      ));
      when(() => mockLib.stream).thenAnswer((_) => Stream.value(const LibraryState(
        status: LibraryStatus.loaded,
        allTracks: [testTrack1, testTrack2],
      )));

      when(() => mockFav.state).thenReturn({'1'}); // Track 1 is favorited
      when(() => mockFav.stream).thenAnswer((_) => Stream.value({'1'}));

      when(() => mockPlayer.state).thenReturn(const PlayerState());
      when(() => mockPlayer.stream).thenAnswer((_) => Stream.value(const PlayerState()));

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<LibraryBloc>.value(value: mockLib),
            BlocProvider<FavoritesCubit>.value(value: mockFav),
            BlocProvider<PlayerBloc>.value(value: mockPlayer),
          ],
          child: MaterialApp(
            home: HomePage(onNavigateToLibrary: () {}),
          ),
        ),
      );

      await tester.pump();

      // Verify the page renders headers and content without crashing
      expect(find.text('Listen Now'), findsOneWidget);
      expect(find.text('Recently Added'), findsOneWidget);
      expect(find.text('Liked Songs'), findsOneWidget);
    });

    testWidgets('shows loading indicator on initial status', (tester) async {
      when(() => mockLib.state).thenReturn(const LibraryState(
        status: LibraryStatus.initial,
        allTracks: [],
      ));
      when(() => mockLib.stream).thenAnswer((_) => Stream.value(const LibraryState(
        status: LibraryStatus.initial,
        allTracks: [],
      )));

      when(() => mockFav.state).thenReturn({});
      when(() => mockFav.stream).thenAnswer((_) => Stream.value({}));

      when(() => mockPlayer.state).thenReturn(const PlayerState());
      when(() => mockPlayer.stream).thenAnswer((_) => Stream.value(const PlayerState()));

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<LibraryBloc>.value(value: mockLib),
            BlocProvider<FavoritesCubit>.value(value: mockFav),
            BlocProvider<PlayerBloc>.value(value: mockPlayer),
          ],
          child: MaterialApp(
            home: HomePage(onNavigateToLibrary: () {}),
          ),
        ),
      );

      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });
  });
}
