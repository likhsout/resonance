import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:resonance/domain/folder_filter.dart';
import 'package:resonance/domain/track.dart';
import 'package:resonance/presentation/blocs/library_bloc.dart';
import 'package:resonance/presentation/blocs/library_event.dart';
import 'package:resonance/presentation/blocs/library_state.dart';
import 'package:resonance/presentation/pages/settings/folder_manager_page.dart';

class MockLibraryBloc extends Mock implements LibraryBloc {}
class FakeLibraryEvent extends Fake implements LibraryEvent {}

void main() {
  late MockLibraryBloc mockLibraryBloc;

  setUpAll(() {
    registerFallbackValue(FakeLibraryEvent());
  });

  const track1 = Track(
    id: '1',
    title: 'Song 1',
    artist: 'Artist 1',
    album: 'Album 1',
    durationMs: 120000,
    uri: '/storage/emulated/0/Music/song1.mp3',
  );

  const track2 = Track(
    id: '2',
    title: 'Song 2',
    artist: 'Artist 2',
    album: 'Album 2',
    durationMs: 15000,
    uri: '/storage/emulated/0/Download/song2.mp3',
  );

  setUp(() {
    mockLibraryBloc = MockLibraryBloc();
    when(() => mockLibraryBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => mockLibraryBloc.state).thenReturn(
      const LibraryState(
        allTracks: [track1, track2],
        folderFilter: FolderFilter(),
      ),
    );
  });

  Widget buildWidget() {
    // Same arrangement as the app: blocs sit above MaterialApp, so pushed
    // routes and sheets can reach them.
    return BlocProvider<LibraryBloc>.value(
      value: mockLibraryBloc,
      child: const MaterialApp(home: FolderManagerPage()),
    );
  }

  group('FolderManagerPage Tests', () {
    testWidgets('lists each music folder with its location', (tester) async {
      await tester.pumpWidget(buildWidget());

      expect(find.text('Music folders'), findsOneWidget);
      expect(find.text('Music'), findsOneWidget);
      expect(find.text('Download'), findsOneWidget);
      expect(find.text('1 track • Internal storage'), findsNWidgets(2));
      expect(find.text('Add custom location'), findsOneWidget);
    });

    testWidgets('switching a folder off hides exactly that folder', (tester) async {
      await tester.pumpWidget(buildWidget());

      // Folders are sorted by name: Download first.
      await tester.tap(find.byType(Switch).first);
      await tester.pump();

      final event = verify(
        () => mockLibraryBloc.add(captureAny(that: isA<UpdateFolderFilterEvent>())),
      ).captured.single as UpdateFolderFilterEvent;
      expect(event.filter.excludedPaths, {'/storage/emulated/0/Download'});
    });

    testWidgets('tapping a folder opens its detail screen', (tester) async {
      await tester.pumpWidget(buildWidget());

      await tester.tap(find.text('Music'));
      await tester.pumpAndSettle();

      expect(find.text('Location'), findsOneWidget);
      expect(find.text('/storage/emulated/0/Music'), findsOneWidget);
      expect(find.text('Show in library'), findsOneWidget);
      expect(find.text('Song 1'), findsOneWidget);
      expect(find.text('Song 2'), findsNothing);
    });

    testWidgets('a folder under a hidden parent cannot be switched on its own',
        (tester) async {
      when(() => mockLibraryBloc.state).thenReturn(
        const LibraryState(
          allTracks: [track1, track2],
          folderFilter: FolderFilter(excludedPaths: {'/storage/emulated/0'}),
        ),
      );
      await tester.pumpWidget(buildWidget());

      final switches = tester.widgetList<Switch>(find.byType(Switch));
      expect(switches.every((s) => s.onChanged == null && !s.value), isTrue);
      expect(find.textContaining('follows 0'), findsNWidgets(2));
    });

    testWidgets('adding a custom location saves it', (tester) async {
      await tester.pumpWidget(buildWidget());

      await tester.tap(find.text('Add custom location'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '/storage/emulated/0/Podcasts/');
      await tester.tap(find.text('Add location'));
      await tester.pumpAndSettle();

      final event = verify(
        () => mockLibraryBloc.add(captureAny(that: isA<UpdateFolderFilterEvent>())),
      ).captured.single as UpdateFolderFilterEvent;
      expect(event.filter.customPaths, {'/storage/emulated/0/Podcasts'});
      expect(find.text('Added. No scanned music is in this location yet.'), findsOneWidget);
    });
  });
}
