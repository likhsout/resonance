import 'package:equatable/equatable.dart';
import '../../domain/folder_filter.dart';
import '../../domain/track.dart';
import 'library_event.dart';

enum LibraryStatus { initial, loading, loaded, empty, error, permissionDenied }

class LibraryState extends Equatable {
  final LibraryStatus status;
  final List<Track> allTracks;
  final List<Track> filteredTracks;
  final List<Track>? _visibleTracks;
  final String activeCategory;
  final String searchQuery;
  final TrackSortOption sortOption;
  final FolderFilter folderFilter;
  final String? errorMessage;

  const LibraryState({
    this.status = LibraryStatus.initial,
    this.allTracks = const [],
    this.filteredTracks = const [],
    List<Track>? visibleTracks,
    this.activeCategory = 'Tracks',
    this.searchQuery = '',
    this.sortOption = TrackSortOption.titleAsc,
    this.folderFilter = const FolderFilter(),
    this.errorMessage,
    // ignore: prefer_initializing_formals
  }) : _visibleTracks = visibleTracks;

  /// Every track the folder rules allow, before category, search and sort.
  /// This is what Home, Search and the library overviews must show;
  /// [allTracks] also contains tracks from hidden folders.
  List<Track> get visibleTracks => _visibleTracks ?? allTracks;

  LibraryState copyWith({
    LibraryStatus? status,
    List<Track>? allTracks,
    List<Track>? filteredTracks,
    List<Track>? visibleTracks,
    String? activeCategory,
    String? searchQuery,
    TrackSortOption? sortOption,
    FolderFilter? folderFilter,
    String? errorMessage,
  }) {
    return LibraryState(
      status: status ?? this.status,
      allTracks: allTracks ?? this.allTracks,
      filteredTracks: filteredTracks ?? this.filteredTracks,
      visibleTracks: visibleTracks ?? _visibleTracks,
      activeCategory: activeCategory ?? this.activeCategory,
      searchQuery: searchQuery ?? this.searchQuery,
      sortOption: sortOption ?? this.sortOption,
      folderFilter: folderFilter ?? this.folderFilter,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        allTracks,
        filteredTracks,
        _visibleTracks,
        activeCategory,
        searchQuery,
        sortOption,
        folderFilter,
        errorMessage,
      ];
}
