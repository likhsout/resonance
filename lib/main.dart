import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:simple_audio_kit/simple_audio_kit.dart';

import 'app.dart';
import 'core/injection.dart';
import 'core/migration_runner.dart';
import 'data/media_session_service.dart';

/// Opens a Hive box safely with a timeout and lockfile/corruption recovery.
Future<Box<dynamic>> _openBoxSafely(
  String name, {
  Duration timeout = const Duration(seconds: 3),
}) async {
  if (Hive.isBoxOpen(name)) {
    return Hive.box(name);
  }

  try {
    return await Hive.openBox(name).timeout(timeout);
  } on TimeoutException catch (error) {
    // Never delete user data (playlists, favorites, positions) on a slow start;
    // simply wait for the box to finish opening without timeout.
    debugPrint(
      '[HiveBootstrap] Warning: Box "$name" timed out after $timeout ($error). Waiting without deleting.',
    );
    return await Hive.openBox(name);
  } catch (error) {
    final isCorruption =
        error is HiveError || error is FormatException || error is RangeError;
    if (!isCorruption) {
      debugPrint(
        '[HiveBootstrap] Warning: Non-corruption error opening "$name": $error. Retrying without deleting.',
      );
      return await Hive.openBox(name);
    }
    debugPrint(
      '[HiveBootstrap] Warning: Box "$name" appears corrupted: $error. Attempting recovery.',
    );
    try {
      await Hive.deleteBoxFromDisk(name);
      return await Hive.openBox(name).timeout(timeout);
    } catch (e2) {
      debugPrint(
        '[HiveBootstrap] Critical: Recovery open failed for "$name": $e2',
      );
      return await Hive.openBox(name);
    }
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));

  // Expressive Material 3 Error Boundary: Never render a blank white screen on build errors
  ErrorWidget.builder = (FlutterErrorDetails details) {
    return Material(
      color: const Color(0xFF141218),
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: Color(0xFFFFB4AB),
                  size: 48,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Initialization Notice',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  kDebugMode
                      ? details.exceptionAsString()
                      : 'Resonance encountered an issue loading UI components.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  };

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('[FlutterError] ${details.exceptionAsString()}');
  };

  try {
    // Initialize Hive local database
    await Hive.initFlutter();

    // Directives compliance: Hive box playback_positions must be opened in main.dart before runApp()
    await _openBoxSafely('playback_positions');

    // Open remaining app boxes safely with timeout & lock recovery
    await Future.wait([
      _openBoxSafely('settings'),
      _openBoxSafely('favorites'),
      _openBoxSafely('playlists'),
      _openBoxSafely('play_stats'),
      _openBoxSafely('folder_rules'),
      _openBoxSafely('sessions'),
    ]);

    // Schema migrations
    try {
      await MigrationRunner.run();
    } catch (e, st) {
      debugPrint('[MigrationRunner] Error during migrations: $e\n$st');
    }

    // The app owns the playback queue, so it also owns the OS media session
    // (see MediaSessionService). Keep the audio kit from registering its own
    // session, whose next/previous buttons only see a one-item playlist.
    // ignore: invalid_use_of_visible_for_testing_member
    SimpleAudioController.debugSkipAudioServiceInit = true;

    // Initialize background audio engine session asynchronously (non-blocking for instant first frame render)
    unawaited(
      Audio.init()
          .then((_) {
            // The kit tears its player down when the Activity is destroyed
            // (Back at the root, or Android reclaiming the Activity), which would
            // stop the music and orphan every stream the app listens to. Playback
            // is owned by the foreground service and must outlive the Activity,
            // so stop the kit from observing the app lifecycle.
            WidgetsBinding.instance.removeObserver(
              SimpleAudioController.instance,
            );
          })
          .catchError((e, st) {
            debugPrint('[Audio.init] Background audio session error: $e\n$st');
          }),
    );

    // Configure GetIt dependency injection
    await initInjection();
    unawaited(sl<MediaSessionService>().init());

    runApp(const ResonanceApp());
  } catch (error, stackTrace) {
    debugPrint('[CriticalBootstrapError] $error\n$stackTrace');
    runApp(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark(),
        home: Scaffold(
          backgroundColor: const Color(0xFF0A090D),
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(28.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: Colors.amber,
                      size: 56,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Startup Notice',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Resonance encountered an issue during startup storage initialization:\n$error',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
