import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/playlist.dart';
import '../../domain/playlist_repository.dart';
import '../../domain/track.dart';

class PlaylistState extends Equatable {
  final List<Playlist> playlists;
  final bool isLoading;

  const PlaylistState({this.playlists = const [], this.isLoading = false});

  PlaylistState copyWith({List<Playlist>? playlists, bool? isLoading}) {
    return PlaylistState(
      playlists: playlists ?? this.playlists,
      isLoading: isLoading ?? this.isLoading,
    );
  }

  @override
  List<Object?> get props => [playlists, isLoading];
}

class PlaylistCubit extends Cubit<PlaylistState> {
  final PlaylistRepository _repository;

  PlaylistCubit(this._repository) : super(const PlaylistState()) {
    loadPlaylists();
  }

  Future<void> loadPlaylists() async {
    emit(state.copyWith(isLoading: true));
    final playlists = await _repository.getPlaylists();
    emit(state.copyWith(playlists: playlists, isLoading: false));
  }

  Future<Playlist> createPlaylist(String name) async {
    final p = await _repository.createPlaylist(name);
    await loadPlaylists();
    return p;
  }

  Future<void> deletePlaylist(String playlistId) async {
    await _repository.deletePlaylist(playlistId);
    await loadPlaylists();
  }

  Future<void> addTrackToPlaylist(String playlistId, Track track) async {
    await _repository.addTrackToPlaylist(playlistId, track);
    await loadPlaylists();
  }

  Future<void> addTracksToPlaylist(
    String playlistId,
    List<Track> tracks,
  ) async {
    for (final track in tracks) {
      await _repository.addTrackToPlaylist(playlistId, track);
    }
    await loadPlaylists();
  }

  Future<void> removeTrackFromPlaylist(
    String playlistId,
    String trackId,
  ) async {
    await _repository.removeTrackFromPlaylist(playlistId, trackId);
    await loadPlaylists();
  }
}
