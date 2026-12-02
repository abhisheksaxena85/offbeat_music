import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart'
    show ProviderListenableSelect;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../history/domain/play_source.dart';
import '../../../player/data/queue_providers.dart';
import '../../../playlists/data/like_providers.dart';
import '../../../settings/data/settings_providers.dart';
import '../../../settings/domain/settings_repository.dart';
import '../../../settings/domain/settings_values.dart';
import '../../data/library_providers.dart';
import '../../domain/album.dart';
import '../../domain/artist.dart';
import '../../domain/library_sort.dart';
import '../../domain/pin.dart';
import '../../domain/playlist_summary.dart';
import '../../domain/track.dart';

export '../../domain/library_sort.dart' show LibraryLayout;

part 'library_controller.g.dart';

// The shared Library controller (S-13, S-72; WI-033): Simple's Library and
// Studio's show the same chips, pins and lists from these providers; only
// their layouts differ (ADR-001). The lists are WI-023's watched queries,
// so the Library refreshes while a scan fills it, after a play (recent
// order) and when a pin or playlist changes.

/// A type chip of the Library (S-13), in the artboards' order.
enum LibraryChip {
  playlists(LibraryList.playlists),
  albums(LibraryList.albums),
  artists(LibraryList.artists),
  songs(LibraryList.songs),

  /// Studio only: opens the folder browser (S-24) instead of choosing a
  /// list.
  folders(null);

  const LibraryChip(this.list);

  /// The list this chip shows, or null for a chip that opens a screen.
  final LibraryList? list;

  /// The chips [mode]'s Library shows, in order. The artboards' Downloads
  /// (Studio) and Downloaded (Simple) chips are left out: nothing is
  /// downloaded from local files (ADR-008).
  static List<LibraryChip> inMode(AppMode mode) => switch (mode) {
    AppMode.simple => const [playlists, albums, artists, songs],
    AppMode.studio => values,
  };

  /// The chip that shows [list].
  static LibraryChip of(LibraryList list) =>
      values.firstWhere((chip) => chip.list == list);
}

/// What the person chose on one mode's Library: the list (type chip), each
/// list's order and the layout. Only Studio offers the order and the layout
/// ([sortIn], [layoutIn]); Simple uses each list's default order, as a
/// list.
final class LibraryChoices {
  const LibraryChoices({
    this.list = LibraryList.playlists,
    this.sorts = const {},
    this.layout = LibraryLayout.list,
  });

  /// The list shown (the selected type chip). Playlists first, as drawn.
  final LibraryList list;

  /// The order picked for each list; a list not in it is in its
  /// [LibraryList.defaultSort].
  final Map<LibraryList, LibrarySort> sorts;

  /// Studio's list or grid.
  final LibraryLayout layout;

  /// The order picked for [list] (any mode's choice, for the sort sheet).
  LibrarySort sortOf(LibraryList list) => sorts[list] ?? list.defaultSort;

  /// The order [list] is shown in, in [mode].
  LibrarySort sortIn(AppMode mode, LibraryList list) => switch (mode) {
    AppMode.simple => list.defaultSort,
    AppMode.studio => sortOf(list),
  };

  /// The layout shown in [mode].
  LibraryLayout layoutIn(AppMode mode) => switch (mode) {
    AppMode.simple => LibraryLayout.list,
    AppMode.studio => layout,
  };

  LibraryChoices copyWith({
    LibraryList? list,
    Map<LibraryList, LibrarySort>? sorts,
    LibraryLayout? layout,
  }) => LibraryChoices(
    list: list ?? this.list,
    sorts: sorts ?? this.sorts,
    layout: layout ?? this.layout,
  );

  @override
  bool operator ==(Object other) =>
      other is LibraryChoices &&
      other.list == list &&
      other.layout == layout &&
      _sameSorts(other.sorts, sorts);

  @override
  int get hashCode => Object.hash(
    list,
    layout,
    Object.hashAllUnordered([
      for (final MapEntry(:key, :value) in sorts.entries) (key, value),
    ]),
  );

  @override
  String toString() => 'LibraryChoices(${list.name}, $sorts, ${layout.name})';
}

bool _sameSorts(
  Map<LibraryList, LibrarySort> a,
  Map<LibraryList, LibrarySort> b,
) {
  if (a.length != b.length) return false;
  for (final MapEntry(:key, :value) in a.entries) {
    if (b[key] != value) return false;
  }
  return true;
}

/// When a pin is made; tests override [libraryNowProvider].
typedef LibraryNow = DateTime Function();

@Riverpod(keepAlive: true)
LibraryNow libraryNow(Ref ref) => DateTime.now;

/// Each mode's Library choices ([LibraryChoices]) and the pin actions.
///
/// The choices are kept in the settings store (WI-040), each mode its own:
/// [build] reads them, so the Library opens on the list, orders and layout
/// it was left with, after a mode switch and after a relaunch. Each action
/// shows its change at once and then stores it; a write the phone refuses
/// keeps the choice until the app closes.
@Riverpod(keepAlive: true)
class LibraryController extends _$LibraryController {
  @override
  Map<AppMode, LibraryChoices> build() {
    final store = ref.watch(settingsRepositoryProvider);
    return Map.unmodifiable({
      for (final mode in AppMode.values)
        mode: LibraryChoices(
          list: store.libraryListIn(mode),
          sorts: store.librarySortsIn(mode),
          layout: store.libraryLayoutIn(mode),
        ),
    });
  }

  /// [mode]'s choices.
  LibraryChoices choicesIn(AppMode mode) => state[mode]!;

  /// Shows [list] in [mode]'s Library (a type chip tapped).
  void showList(AppMode mode, LibraryList list) {
    if (choicesIn(mode).list == list) return;
    _update(mode, choicesIn(mode).copyWith(list: list));
    _store((store) => store.setLibraryListIn(mode, list));
  }

  /// Orders the list shown in [mode]'s Library by [sort] (Studio's sort
  /// sheet); the other lists keep theirs. Throws [ArgumentError], changing
  /// nothing, when the list does not offer [sort] ([LibraryList.sorts]).
  void sortBy(AppMode mode, LibrarySort sort) {
    final choices = choicesIn(mode);
    final list = choices.list;
    list.checkSort(sort);
    if (choices.sortOf(list) == sort) return;
    _update(mode, choices.copyWith(sorts: {...choices.sorts, list: sort}));
    _store((store) => store.setLibrarySortIn(mode, list, sort));
  }

  /// Shows [mode]'s lists as [layout] (Studio's grid toggle).
  void setLayout(AppMode mode, LibraryLayout layout) {
    if (choicesIn(mode).layout == layout) return;
    _update(mode, choicesIn(mode).copyWith(layout: layout));
    _store((store) => store.setLibraryLayoutIn(mode, layout));
  }

  /// Switches [mode]'s Library between list and grid.
  void toggleLayout(AppMode mode) =>
      setLayout(mode, switch (choicesIn(mode).layout) {
        LibraryLayout.list => LibraryLayout.grid,
        LibraryLayout.grid => LibraryLayout.list,
      });

  void _update(AppMode mode, LibraryChoices choices) =>
      state = Map.unmodifiable({...state, mode: choices});

  /// Stores a choice in the background; a refused write is logged, not
  /// shown: the choice still holds while the app runs.
  void _store(Future<void> Function(SettingsRepository store) write) {
    final store = ref.read(settingsRepositoryProvider);
    unawaited(
      Future<void>.sync(() => write(store)).catchError((Object error) {
        debugPrint('Library choice not stored: $error');
      }, test: (error) => error is SettingsWriteException),
    );
  }

  /// Plays [songs] (the Songs list as shown) from [track] (a tapped row),
  /// started from [PlaySource.other] (the Songs list is not an album, an
  /// artist or a playlist, WI-055). A track no longer in the list (it
  /// moved since the row was drawn) plays on its own.
  Future<void> playSongs(List<Track> songs, Track track) async {
    final index = songs.indexWhere((t) => t.id == track.id);
    final controls = ref.read(queueControlsProvider);
    if (index < 0) {
      await controls.playTracks([track], source: PlaySource.other);
    } else {
      await controls.playTracks(
        songs,
        startIndex: index,
        source: PlaySource.other,
      );
    }
  }

  /// Pins [target] to the end of the Pinned row (I-10); pinning it again
  /// keeps its place.
  Future<void> pin(PinTarget target) => ref
      .read(pinRepositoryProvider)
      .pin(target, at: ref.read(libraryNowProvider)());

  /// Removes [target] from the Pinned row; false when it was not pinned.
  Future<bool> unpin(PinTarget target) =>
      ref.read(pinRepositoryProvider).unpin(target);

  /// Pins [target] when it is not pinned, else unpins it (a long-press);
  /// returns whether it is pinned now. Reads the stored pins, not the shown
  /// ones, so two quick long-presses pin and unpin.
  Future<bool> togglePin(PinTarget target) async {
    final pins = ref.read(pinRepositoryProvider);
    if (await pins.isPinned(target).first) {
      await pins.unpin(target);
      return false;
    }
    await pin(target);
    return true;
  }
}

/// The items of the shown list.
sealed class LibraryItems {
  const LibraryItems();

  LibraryList get list;

  /// Whether the list shows no row at all.
  bool get isEmpty;
}

/// Playlists made in the app (S-13 "Playlists"). [likedSongs] is the
/// number of liked songs when "Liked songs" leads the list: only while it
/// is not pinned, so it can always be reached from the Library (the
/// artboard pins it and lists only app playlists); null when pinned.
final class LibraryPlaylistItems extends LibraryItems {
  const LibraryPlaylistItems(this.playlists, {this.likedSongs})
    : assert(likedSongs == null || likedSongs >= 0);

  final List<PlaylistSummary> playlists;
  final int? likedSongs;

  @override
  LibraryList get list => LibraryList.playlists;

  @override
  bool get isEmpty => playlists.isEmpty && likedSongs == null;

  @override
  bool operator ==(Object other) =>
      other is LibraryPlaylistItems &&
      other.likedSongs == likedSongs &&
      _sameList(other.playlists, playlists);

  @override
  int get hashCode => Object.hash(likedSongs, Object.hashAll(playlists));
}

final class LibraryAlbumItems extends LibraryItems {
  const LibraryAlbumItems(this.albums);

  final List<Album> albums;

  @override
  LibraryList get list => LibraryList.albums;

  @override
  bool get isEmpty => albums.isEmpty;

  @override
  bool operator ==(Object other) =>
      other is LibraryAlbumItems && _sameList(other.albums, albums);

  @override
  int get hashCode => Object.hashAll(albums);
}

final class LibraryArtistItems extends LibraryItems {
  const LibraryArtistItems(this.artists);

  final List<Artist> artists;

  @override
  LibraryList get list => LibraryList.artists;

  @override
  bool get isEmpty => artists.isEmpty;

  @override
  bool operator ==(Object other) =>
      other is LibraryArtistItems && _sameList(other.artists, artists);

  @override
  int get hashCode => Object.hashAll(artists);
}

final class LibrarySongItems extends LibraryItems {
  const LibrarySongItems(this.songs);

  final List<Track> songs;

  @override
  LibraryList get list => LibraryList.songs;

  @override
  bool get isEmpty => songs.isEmpty;

  @override
  bool operator ==(Object other) =>
      other is LibrarySongItems && _sameList(other.songs, songs);

  @override
  int get hashCode => Object.hashAll(songs);
}

bool _sameList<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// What one mode's Library shows (S-13, or S-72 when [libraryIsEmpty]).
final class LibraryContent {
  const LibraryContent({
    required this.sort,
    required this.layout,
    required this.pinned,
    required this.items,
    required this.libraryIsEmpty,
  });

  /// The order [items] are in.
  final LibrarySort sort;
  final LibraryLayout layout;

  /// The Pinned row, oldest pin first (I-10).
  final List<PinnedItem> pinned;

  /// The shown list.
  final LibraryItems items;

  /// No songs and no playlists: the Library shows the empty-library block
  /// (S-72) instead of pins and rows.
  final bool libraryIsEmpty;

  LibraryList get list => items.list;

  /// Whether [target] is in the Pinned row ("Pin" or "Unpin").
  bool isPinned(PinTarget target) =>
      pinned.any((item) => item.target == target);

  @override
  bool operator ==(Object other) =>
      other is LibraryContent &&
      other.sort == sort &&
      other.layout == layout &&
      other.libraryIsEmpty == libraryIsEmpty &&
      other.items == items &&
      _sameList(other.pinned, pinned);

  @override
  int get hashCode =>
      Object.hash(sort, layout, libraryIsEmpty, items, Object.hashAll(pinned));

  @override
  String toString() =>
      'LibraryContent(${list.name}, ${sort.name}, ${layout.name}, '
      '${pinned.length} pinned, empty library: $libraryIsEmpty)';
}

/// [mode]'s Library: the chosen list in the order and layout [mode] shows
/// ([LibraryChoices.sortIn], [LibraryChoices.layoutIn]), the pins, and
/// whether the library is empty. Rebuilds when a choice or any list
/// behind it changes.
@riverpod
Future<LibraryContent> libraryContent(Ref ref, AppMode mode) async {
  final choices = ref.watch(
    libraryControllerProvider.select((all) => all[mode]!),
  );
  final list = choices.list;
  final sort = choices.sortIn(mode, list);
  // Every list is watched before the first await (a change rebuilds the
  // Library); a failing list fails the Library with its own error. The
  // playlists are read in the shown order when they are the shown list, so
  // one query serves both the rows and the empty check.
  final playlistSort = list == LibraryList.playlists
      ? sort
      : LibraryList.playlists.defaultSort;
  final playlists = ref.watch(libraryPlaylistsProvider(playlistSort).future);
  final someTrack = ref.watch(recentlyAddedProvider(limit: 1).future);
  final pinned = ref.watch(pinnedItemsProvider.future);
  final Future<LibraryItems> items = switch (list) {
    LibraryList.playlists => _playlistItems(ref, playlists, pinned),
    LibraryList.albums =>
      ref.watch(libraryAlbumsProvider(sort).future).then(LibraryAlbumItems.new),
    LibraryList.artists =>
      ref
          .watch(libraryArtistsProvider(sort).future)
          .then(LibraryArtistItems.new),
    LibraryList.songs =>
      ref.watch(librarySongsProvider(sort).future).then(LibrarySongItems.new),
  };
  // Handles every list's error and rethrows the first one as it is.
  await Future.wait([playlists, someTrack, pinned, items]);
  return LibraryContent(
    sort: sort,
    layout: choices.layoutIn(mode),
    pinned: await pinned,
    items: await items,
    libraryIsEmpty: (await someTrack).isEmpty && (await playlists).isEmpty,
  );
}

Future<LibraryItems> _playlistItems(
  Ref ref,
  Future<List<PlaylistSummary>> playlists,
  Future<List<PinnedItem>> pinned,
) {
  final liked = ref.watch(likedSongsProvider.future);
  return Future.wait([playlists, pinned, liked]).then((_) async {
    final likedPinned = (await pinned).any((item) => item is PinnedLikedSongs);
    return LibraryPlaylistItems(
      await playlists,
      likedSongs: likedPinned ? null : (await liked).length,
    );
  });
}
