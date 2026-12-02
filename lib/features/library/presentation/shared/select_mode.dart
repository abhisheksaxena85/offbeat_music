import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../player/data/queue_controls.dart';
import '../../../player/data/queue_providers.dart';
import '../../../playlists/data/like_providers.dart';
import '../../domain/media_id.dart';
import '../../domain/track.dart';

part 'select_mode.g.dart';

// Select mode's rules (S-75; WI-046), without a widget: what is selected,
// its count and length, and what the bulk bar does. `select_mode_page.dart`
// wires it; `select_parts.dart` and the layouts draw it.

/// A song Select mode lists. [key] tells rows apart: a playlist can hold
/// the same song twice (its entry's id), the Library once (its id).
final class SelectItem {
  const SelectItem({required this.key, required this.track});

  final String key;
  final Track track;

  @override
  bool operator ==(Object other) =>
      other is SelectItem && other.key == key && other.track == track;

  @override
  int get hashCode => Object.hash(key, track);
}

/// The selected rows, by [SelectItem.key]. Counts and songs are read
/// against the list as it is now ([items]), so a song that leaves the
/// list (removed from the library meanwhile) leaves the selection too.
final class SongSelection {
  const SongSelection([this.keys = const {}]);

  /// One row selected: the long-pressed song.
  SongSelection.of(String key) : keys = {key};

  final Set<String> keys;

  bool contains(String key) => keys.contains(key);

  /// [key] selected when it was not, else cleared.
  SongSelection toggle(String key) => SongSelection(
    keys.contains(key) ? ({...keys}..remove(key)) : {...keys, key},
  );

  /// Every row of [items] selected.
  SongSelection allOf(List<SelectItem> items) =>
      SongSelection({for (final item in items) item.key});

  /// Nothing selected.
  SongSelection clear() => const SongSelection();

  /// The selected rows of [items], in the list's order.
  List<SelectItem> selectedIn(List<SelectItem> items) => [
    for (final item in items)
      if (keys.contains(item.key)) item,
  ];

  /// The selected songs, in the list's order (a song twice in a playlist,
  /// both rows selected: twice).
  List<Track> tracksIn(List<SelectItem> items) => [
    for (final item in selectedIn(items)) item.track,
  ];

  int countIn(List<SelectItem> items) => selectedIn(items).length;

  /// Whether every row of [items] is selected (false for an empty list).
  bool coversAll(List<SelectItem> items) =>
      items.isNotEmpty && items.every((item) => keys.contains(item.key));

  /// The selected songs' total length.
  Duration lengthIn(List<SelectItem> items) =>
      selectedIn(items)
          .fold(Duration.zero, (sum, item) => sum + item.track.duration);

  @override
  bool operator ==(Object other) =>
      other is SongSelection &&
      other.keys.length == keys.length &&
      other.keys.containsAll(keys);

  @override
  int get hashCode => Object.hashAllUnordered(keys);
}

/// The length under the title (`B-S75`: "11 min 38 s"): seconds under a
/// minute ("42 s"), minutes and seconds under an hour, then hours and
/// minutes ("1 hr 12 min").
String selectLengthText(Duration length, AppLocalizations l10n) {
  final seconds = length.inSeconds;
  if (seconds < 60) return l10n.selectLengthSeconds(seconds);
  if (seconds < 3600) {
    return l10n.selectLengthMinutes(seconds ~/ 60, seconds % 60);
  }
  return l10n.selectLengthHours(seconds ~/ 3600, (seconds % 3600) ~/ 60);
}

/// The songs [tracks] names, each once, in order (liking a song twice is
/// liking it once).
List<MediaId> distinctSongs(List<Track> tracks) {
  final seen = <MediaId>{};
  return [
    for (final track in tracks)
      if (seen.add(track.id)) track.id,
  ];
}

/// What the bulk bar does with the selected songs (`B-S75`'s bar as WI-046
/// scopes it: add to playlist, play next, add to queue, like), and the one
/// action of a playlist's "Add songs".
final class SelectModeActions {
  SelectModeActions({
    required this._queue,
    required this._likes,
    required this.addToPlaylist,
  });

  final QueueControls _queue;
  final LikeControls _likes;

  /// Adds songs to an app playlist, at its end, in order.
  final Future<void> Function(int playlistId, List<MediaId> songs)
  addToPlaylist;

  /// The songs play after the current one, in order.
  Future<void> playNext(List<Track> tracks) => _queue.playNext(tracks);

  /// The songs go to the end of the queue, in order.
  Future<void> addToQueue(List<Track> tracks) => _queue.addToQueue(tracks);

  /// Likes the songs not liked yet ([liked]: the ids liked now); a song
  /// liked before keeps its place in Liked songs. Returns how many songs
  /// were selected (each once).
  Future<int> like(List<Track> tracks, Set<MediaId> liked) async {
    final songs = distinctSongs(tracks);
    for (final id in songs) {
      if (!liked.contains(id)) await _likes.like(id);
    }
    return songs.length;
  }

  /// Unlikes the songs. Returns how many (each once).
  Future<int> unlike(List<Track> tracks) async {
    final songs = distinctSongs(tracks);
    for (final id in songs) {
      await _likes.unlike(id);
    }
    return songs.length;
  }

  /// "Add to `playlist`" (Add songs): the songs go to the end of
  /// [playlistId], in the list's order.
  Future<void> addTo(int playlistId, List<Track> tracks) =>
      addToPlaylist(playlistId, [for (final track in tracks) track.id]);
}

@riverpod
SelectModeActions selectModeActions(Ref ref) {
  final playlists = ref.watch(playlistRepositoryProvider);
  return SelectModeActions(
    queue: ref.watch(queueControlsProvider),
    likes: ref.watch(likeControlsProvider),
    addToPlaylist: (id, songs) => playlists.insert(id, songs),
  );
}

/// Whether the bar's Like unlikes: every selected song is liked ([liked]:
/// the ids liked now). Nothing selected: false.
bool selectAllLiked(List<Track> selected, Set<MediaId> liked) =>
    selected.isNotEmpty && selected.every((track) => liked.contains(track.id));
