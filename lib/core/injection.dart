import 'package:get_it/get_it.dart';
import 'package:hive/hive.dart';
import 'package:on_audio_query/on_audio_query.dart';

import '../data/audio_engine_service.dart';
import '../data/audio_query_data_source.dart';
import '../data/audio_repository_impl.dart';
import '../data/folder_rules_repository_impl.dart';
import '../data/lyrics_service.dart';
import '../data/media_session_service.dart';
import '../data/playback_position_repository_impl.dart';
import '../data/playlist_repository_impl.dart';
import '../data/settings_repository_impl.dart';
import '../domain/audio_repository.dart';
import '../domain/folder_rules_repository.dart';
import '../domain/playback_position_repository.dart';
import '../domain/playlist_repository.dart';
import '../domain/settings_repository.dart';
import '../presentation/blocs/favorites_cubit.dart';
import '../presentation/blocs/library_bloc.dart';
import '../presentation/blocs/player_bloc.dart';
import '../presentation/blocs/playlist_cubit.dart';
import '../presentation/blocs/position_cubit.dart';
import '../presentation/blocs/settings_bloc.dart';
import 'dynamic_theme_cubit.dart';

final sl = GetIt.instance;

Future<void> initInjection() async {
  // Hive Boxes
  final playbackPositionsBox = Hive.box('playback_positions');
  final settingsBox = Hive.box('settings');
  final favoritesBox = Hive.box('favorites');
  final playlistsBox = Hive.box('playlists');
  final folderRulesBox = Hive.box('folder_rules');

  // External & Device Data Sources
  sl.registerLazySingleton<OnAudioQuery>(() => OnAudioQuery());

  // Services & Repositories
  sl.registerLazySingleton<AudioEngineService>(() => AudioEngineServiceImpl());
  sl.registerLazySingleton<LyricsService>(() => const LyricsService());
  sl.registerLazySingleton<MediaSessionService>(() => MediaSessionServiceImpl());
  sl.registerLazySingleton<AudioQueryDataSource>(
    () => AudioQueryDataSourceImpl(sl<OnAudioQuery>()),
  );
  sl.registerLazySingleton<AudioRepository>(
    () => AudioRepositoryImpl(sl<AudioQueryDataSource>(), favoritesBox),
  );
  sl.registerLazySingleton<PlaybackPositionRepository>(
    () => PlaybackPositionRepositoryImpl(playbackPositionsBox),
  );
  sl.registerLazySingleton<SettingsRepository>(
    () => SettingsRepositoryImpl(settingsBox),
  );
  sl.registerLazySingleton<PlaylistRepository>(
    () => PlaylistRepositoryImpl(playlistsBox),
  );
  sl.registerLazySingleton<FolderRulesRepository>(
    () => FolderRulesRepositoryImpl(folderRulesBox),
  );

  // Cubits & BLoCs
  sl.registerLazySingleton<DynamicThemeCubit>(() => DynamicThemeCubit());
  sl.registerLazySingleton<PositionCubit>(() => PositionCubit(sl<AudioEngineService>()));
  sl.registerLazySingleton<FavoritesCubit>(() => FavoritesCubit(sl<AudioRepository>()));
  sl.registerLazySingleton<PlaylistCubit>(() => PlaylistCubit(sl<PlaylistRepository>()));
  sl.registerLazySingleton<LibraryBloc>(
    () => LibraryBloc(sl<AudioRepository>(), sl<FolderRulesRepository>()),
  );
  sl.registerLazySingleton<PlayerBloc>(
    () => PlayerBloc(
      sl<AudioEngineService>(),
      sl<PlaybackPositionRepository>(),
      sl<AudioRepository>(),
      null,
      sl<SettingsRepository>(),
      sl<MediaSessionService>(),
    ),
  );
  sl.registerLazySingleton<SettingsBloc>(
    () => SettingsBloc(sl<SettingsRepository>()),
  );
}
