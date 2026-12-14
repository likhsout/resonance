import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/errors.dart';
import '../../domain/audio_repository.dart';
import '../../domain/folder_filter.dart';
import '../../domain/folder_rules_repository.dart';
import '../../domain/track.dart';
import 'library_event.dart';
import 'library_state.dart';

class LibraryBloc extends Bloc<LibraryEvent, LibraryState> {
  final AudioRepository _repository;
  final FolderRulesRepository? _folderRulesRepository;

  LibraryBloc(this._repository, [this._folderRulesRepository])
    : super(const LibraryState()) {
    on<LoadLibraryEvent>(_onLoadLibrary);
    on<RefreshLibraryEvent>(_onRefreshLibrary);
    on<FilterCategoryEvent>(_onFilterCategory);
    on<SearchQueryChangedEvent>(_onSearchQueryChanged);
    on<ToggleFavoriteTrackEvent>(_onToggleFavoriteTrack);
    on<ChangeSortOptionEvent>(_onChangeSortOption);
    on<UpdateFolderFilterEvent>(_onUpdateFolderFilter);
  }

  Future<void> _onLoadLibrary(
    LoadLibraryEvent event,
    Emitter<LibraryState> emit,
  ) async {
    emit(state.copyWith(status: LibraryStatus.loading));
    try {
      var activeFilter = state.folderFilter;
      if (_folderRulesRepository != null) {
        try {
          activeFilter = await _folderRulesRepository.getFolderFilter();
        } catch (_) {}
      }

      final tracks = await _repository.getLocalTracks();
      if (tracks.isEmpty) {
        emit(
          state.copyWith(
            status: LibraryStatus.empty,
            allTracks: [],
            visibleTracks: [],
            filteredTracks: [],
            folderFilter: activeFilter,
          ),
        );
      } else {
        emit(
          state.copyWith(
            status: LibraryStatus.loaded,
            allTracks: tracks,
            visibleTracks: _visible(tracks, activeFilter),
            folderFilter: activeFilter,
            filteredTracks: _applyFiltersAndSort(
              tracks,
              state.activeCategory,
              state.searchQuery,
              state.sortOption,
              activeFilter,
            ),
          ),
        );
      }
    } on StorageException catch (e) {
      final isPermission = e.message.toLowerCase().contains('permission');
      emit(
        state.copyWith(
          status: isPermission
              ? LibraryStatus.permissionDenied
              : LibraryStatus.error,
          errorMessage: isPermission
              ? 'Storage/Audio permission denied'
              : e.message,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(status: LibraryStatus.error, errorMessage: e.toString()),
      );
    }
  }

  Future<void> _onRefreshLibrary(
    RefreshLibraryEvent event,
    Emitter<LibraryState> emit,
  ) async {
    try {
      final tracks = await _repository.scanStorage();
      emit(
        state.copyWith(
          status: tracks.isEmpty ? LibraryStatus.empty : LibraryStatus.loaded,
          allTracks: tracks,
          visibleTracks: _visible(tracks, state.folderFilter),
          filteredTracks: _applyFiltersAndSort(
            tracks,
            state.activeCategory,
            state.searchQuery,
            state.sortOption,
          ),
        ),
      );
    } on StorageException catch (e) {
      final isPermission = e.message.toLowerCase().contains('permission');
      emit(
        state.copyWith(
          status: isPermission
              ? LibraryStatus.permissionDenied
              : LibraryStatus.error,
          errorMessage: isPermission
              ? 'Storage/Audio permission denied'
              : e.message,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(status: LibraryStatus.error, errorMessage: e.toString()),
      );
    }
  }

  void _onFilterCategory(
    FilterCategoryEvent event,
    Emitter<LibraryState> emit,
  ) {
    emit(
      state.copyWith(
        activeCategory: event.category,
        filteredTracks: _applyFiltersAndSort(
          state.allTracks,
          event.category,
          state.searchQuery,
          state.sortOption,
        ),
      ),
    );
  }

  void _onSearchQueryChanged(
    SearchQueryChangedEvent event,
    Emitter<LibraryState> emit,
  ) {
    emit(
      state.copyWith(
        searchQuery: event.query,
        filteredTracks: _applyFiltersAndSort(
          state.allTracks,
          state.activeCategory,
          event.query,
          state.sortOption,
        ),
      ),
    );
  }

  void _onChangeSortOption(
    ChangeSortOptionEvent event,
    Emitter<LibraryState> emit,
  ) {
    emit(
      state.copyWith(
        sortOption: event.sortOption,
        filteredTracks: _applyFiltersAndSort(
          state.allTracks,
          state.activeCategory,
          state.searchQuery,
          event.sortOption,
          state.folderFilter,
        ),
      ),
    );
  }

  void _onUpdateFolderFilter(
    UpdateFolderFilterEvent event,
    Emitter<LibraryState> emit,
  ) {
    _folderRulesRepository?.saveFolderFilter(event.filter);
    emit(
      state.copyWith(
        folderFilter: event.filter,
        visibleTracks: _visible(state.allTracks, event.filter),
        filteredTracks: _applyFiltersAndSort(
          state.allTracks,
          state.activeCategory,
          state.searchQuery,
          state.sortOption,
          event.filter,
        ),
      ),
    );
  }

  Future<void> _onToggleFavoriteTrack(
    ToggleFavoriteTrackEvent event,
    Emitter<LibraryState> emit,
  ) async {
    await _repository.toggleFavorite(event.trackId);
    final updatedTracks = state.allTracks.map((t) {
      if (t.id == event.trackId) {
        return t.copyWith(isFavorite: !t.isFavorite);
      }
      return t;
    }).toList();

    emit(
      state.copyWith(
        allTracks: updatedTracks,
        visibleTracks: _visible(updatedTracks, state.folderFilter),
        filteredTracks: _applyFiltersAndSort(
          updatedTracks,
          state.activeCategory,
          state.searchQuery,
          state.sortOption,
          state.folderFilter,
        ),
      ),
    );
  }

  List<Track> _visible(List<Track> tracks, FolderFilter filter) =>
      tracks.where((t) => filter.isTrackAllowed(t.uri, t.durationMs)).toList();

  List<Track> _applyFiltersAndSort(
    List<Track> tracks,
    String category,
    String query,
    TrackSortOption sortOption, [
    FolderFilter? folderFilter,
  ]) {
    final activeFilter = folderFilter ?? state.folderFilter;
    var result = tracks
        .where((t) => activeFilter.isTrackAllowed(t.uri, t.durationMs))
        .toList();

    if (category == 'Favorites') {
      result = result.where((t) => t.isFavorite).toList();
    }

    if (query.trim().isNotEmpty) {
      final q = query.toLowerCase().trim();
      result = result.where((t) {
        return t.title.toLowerCase().contains(q) ||
            t.artist.toLowerCase().contains(q) ||
            t.album.toLowerCase().contains(q);
      }).toList();
    }

    switch (sortOption) {
      case TrackSortOption.titleAsc:
        result.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
      case TrackSortOption.titleDesc:
        result.sort(
          (a, b) => b.title.toLowerCase().compareTo(a.title.toLowerCase()),
        );
      case TrackSortOption.artistAsc:
        result.sort(
          (a, b) => a.artist.toLowerCase().compareTo(b.artist.toLowerCase()),
        );
      case TrackSortOption.durationDesc:
        result.sort((a, b) => b.durationMs.compareTo(a.durationMs));
      case TrackSortOption.dateAddedDesc:
        result.sort((a, b) => (b.dateAdded ?? 0).compareTo(a.dateAdded ?? 0));
    }

    return result;
  }
}
