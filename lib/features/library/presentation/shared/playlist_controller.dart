import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../history/domain/play_source.dart';
import '../../../home/presentation/shared/daily_mixes.dart';
import '../../../home/presentation/shared/home_sections_controller.dart';
import '../../../playlists/data/like_providers.dart';
import '../../../playlists/data/smart_playlist_providers.dart';
import '../../../playlists/domain/like.dart';
import '../../../playlists/domain/like_repository.dart';
import '../../../playlists/domain/playlist.dart';
import '../../../playlists/domain/playlist_entry.dart';
import '../../../playlists/domain/playlist_repository.dart';
import '../../../playlists/domain/smart_playlist_rule.dart';
import '../../domain/library_sort.dart';
import '../../domain/track.dart';
import 'collection_player.dart';

part 'playlist_controller.g.dart';

// The shared Playlist controller (S-21; WI-035): Simple's Playlist and
// Studio's show the same list from this controller; only their layouts
// differ (ADR-001). One route opens three kinds of list: an app playlist
// (`playlist/7`), "Liked songs" (`playlist/liked`, WI-030) and one of
// Studio Home's daily mixes (`playlist/mix:genre:jazz`, WI-031). Every
// queue it starts carries its source (WI-055). A smart app playlist lists
// the songs its rule gives (WI-047), kept current.

/// What the Playlist screen shows, as the route names it.
sealed class PlaylistSubject {
  const PlaylistSubject();

  /// The subject a route's `playlistId` names: a playlist number, `liked`
  /// or `mix:<mix id>`; null for anything else.
  static PlaylistRef? parse(String playlistId) {
    if (playlistId == likedSongsId) return const LikedSongsRef();
    if (playlistId.startsWith(DailyMixPlaySource.idPrefix)) {
      final mixId = playlistId.substring(DailyMixPlaySource.idPrefix.length);
      return mixId.isEmpty ? null : DailyMixRef(mixId);
    }
    final id = int.tryParse(playlistId);
    return id == null || id < 0 || '$id' != playlistId
        ? null
        : AppPlaylistRef(id);
  }

  /// `ShellScreens.likedSongsId` (features import nothing from `lib/app/`
  /// but its routes; this keeps the controller free of them).
  static const String likedSongsId = 'liked';

  /// Where its plays are recorded from (WI-055).
  PlaySource get source;

  /// Whether songs can be dragged to a new place (an app playlist that is
  /// not smart; Liked songs keeps the order of the likes).
  bool get canReorder => false;

  /// Whether a song can be taken out (an app playlist that is not smart;
  /// Liked songs: the song is unliked). A daily mix is read-only.
  bool get canRemove => false;

  /// The orders Studio's sort offers, the first the default; empty (no
  /// sort) for a daily mix, whose order is the mix.
  List<PlaylistSort> get sorts;

  /// A smart playlist's own order: its rule's sort, which Studio names in
  /// place of "Custom order" (owner decision 2026-12-03); null otherwise.
  SmartSort? get ruleSort => null;
}

/// A playlist made in the app.
final class AppPlaylistSubject extends PlaylistSubject {
  const AppPlaylistSubject(this.playlist, {this.ruleSort});

  final Playlist playlist;

  @override
  final SmartSort? ruleSort;

  @override
  PlaySource get source => PlaylistPlaySource(playlist.id);

  @override
  bool get canReorder => !playlist.isSmart;

  @override
  bool get canRemove => !playlist.isSmart;

  @override
  List<PlaylistSort> get sorts => const [
    PlaylistSort.custom,
    PlaylistSort.alphabetical,
    PlaylistSort.artist,
    PlaylistSort.album,
    PlaylistSort.dateAdded,
  ];

  @override
  bool operator ==(Object other) =>
      other is AppPlaylistSubject &&
      other.playlist == playlist &&
      other.ruleSort == ruleSort;

  @override
  int get hashCode => Object.hash(playlist, ruleSort);
}

/// "Liked songs": every liked song still in the library, newest like
/// first.
final class LikedSongsSubject extends PlaylistSubject {
  const LikedSongsSubject();

  @override
  PlaySource get source => PlaySource.liked;

  @override
  bool get canRemove => true;

  @override
  List<PlaylistSort> get sorts => const [
    PlaylistSort.dateAdded,
    PlaylistSort.alphabetical,
    PlaylistSort.artist,
    PlaylistSort.album,
  ];

  @override
  bool operator ==(Object other) => other is LikedSongsSubject;

  @override
  int get hashCode => (LikedSongsSubject).hashCode;
}

/// One of today's daily mixes (read-only: play and shuffle).
final class DailyMixSubject extends PlaylistSubject {
  const DailyMixSubject(this.mix);

  final DailyMix mix;

  @override
  PlaySource get source => DailyMixPlaySource(mix.id);

  @override
  List<PlaylistSort> get sorts => const [];

  @override
  bool operator ==(Object other) =>
      other is DailyMixSubject && other.mix == mix;

  @override
  int get hashCode => mix.hashCode;
}

/// What a route's `playlistId` points at, before it is read.
sealed class PlaylistRef {
  const PlaylistRef();
}

final class AppPlaylistRef extends PlaylistRef {
  const AppPlaylistRef(this.id);

  final int id;
}

final class LikedSongsRef extends PlaylistRef {
  const LikedSongsRef();
}

final class DailyMixRef extends PlaylistRef {
  const DailyMixRef(this.mixId);

  final String mixId;
}

/// Studio's orders for a playlist's songs. They change what the screen
/// shows (and the order Play uses), never the stored order.
enum PlaylistSort {
  /// The playlist's own order (an app playlist; drag to change it).
  custom,

  /// By title, A to Z.
  alphabetical,

  /// By artist, then title.
  artist,

  /// By album, then disc and track number.
  album,

  /// Newest first: when the song was added (or liked).
  dateAdded,
}

/// One song of the list. [entry] is its place in an app playlist (null in
/// Liked songs and a mix); [addedAt] is when it was added or liked.
final class PlaylistItem {
  const PlaylistItem({required this.track, this.entry, this.addedAt});

  final Track track;
  final PlaylistEntry? entry;
  final DateTime? addedAt;

  @override
  bool operator ==(Object other) =>
      other is PlaylistItem &&
      other.track == track &&
      other.entry == entry &&
      other.addedAt == addedAt;

  @override
  int get hashCode => Object.hash(track, entry, addedAt);
}

/// What the Playlist screen shows: the list and its songs in their own
/// order (the playlist's, the likes' or the mix's).
final class PlaylistContent {
  const PlaylistContent({required this.subject, required this.items});

  final PlaylistSubject subject;
  final List<PlaylistItem> items;

  List<Track> get tracks => [for (final item in items) item.track];

  /// The songs' lengths added up.
  Duration get length =>
      items.fold(Duration.zero, (sum, item) => sum + item.track.duration);

  /// The order Studio shows first.
  PlaylistSort? get defaultSort =>
      subject.sorts.isEmpty ? null : subject.sorts.first;

  /// The songs in [sort] (null or not offered: their own order). Ties keep
  /// their own order.
  List<PlaylistItem> itemsIn(PlaylistSort? sort) {
    if (sort == null || !subject.sorts.contains(sort)) return items;
    if (sort == PlaylistSort.custom) return items;
    if (sort == PlaylistSort.dateAdded && subject is LikedSongsSubject) {
      return items; // Already newest like first.
    }
    final indexed = items.indexed.toList();
    int byText(String a, String b) => compareText(a, b);
    int compare((int, PlaylistItem) a, (int, PlaylistItem) b) {
      final (ai, x) = a;
      final (bi, y) = b;
      final ta = x.track, tb = y.track;
      final order = switch (sort) {
        PlaylistSort.alphabetical => byText(ta.title, tb.title),
        PlaylistSort.artist => _then(
          byText(ta.artist, tb.artist),
          () => byText(ta.title, tb.title),
        ),
        PlaylistSort.album => _then(
          byText(ta.album, tb.album),
          () => _then(
            (ta.discNumber ?? 0).compareTo(tb.discNumber ?? 0),
            () => (ta.trackNumber ?? 0).compareTo(tb.trackNumber ?? 0),
          ),
        ),
        PlaylistSort.dateAdded => (y.addedAt ?? _never).compareTo(
          x.addedAt ?? _never,
        ),
        PlaylistSort.custom => 0,
      };
      return order != 0 ? order : ai.compareTo(bi);
    }

    indexed.sort(compare);
    return [for (final (_, item) in indexed) item];
  }

  static final DateTime _never = DateTime.utc(0);

  static int _then(int first, int Function() next) =>
      first != 0 ? first : next();

  PlaylistContent withItems(List<PlaylistItem> items) =>
      PlaylistContent(subject: subject, items: items);

  @override
  bool operator ==(Object other) =>
      other is PlaylistContent &&
      other.subject == subject &&
      _sameItems(other.items, items);

  @override
  int get hashCode => Object.hash(subject, Object.hashAll(items));

  static bool _sameItems(List<PlaylistItem> a, List<PlaylistItem> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// A song taken out of a list, kept so "Undo" can put it back.
sealed class PlaylistRemoval {
  const PlaylistRemoval(this.track);

  final Track track;
}

/// An app playlist's entry, put back at its place.
final class EntryRemoval extends PlaylistRemoval {
  const EntryRemoval(super.track, this.entry);

  final PlaylistEntry entry;
}

/// A like, put back with its time (so the song keeps its place).
final class LikeRemoval extends PlaylistRemoval {
  const LikeRemoval(super.track, this.like);

  final Like like;
}

/// The order [content] is shown in: [chosen] when the list offers it, else
/// its default (none for a mix).
PlaylistSort? playlistSortShown(
  PlaylistContent content,
  PlaylistSort? chosen,
) => chosen != null && content.subject.sorts.contains(chosen)
    ? chosen
    : content.defaultSort;

/// Whether [content]'s songs can be dragged in [sort]: an app playlist
/// (not smart) in its own order.
bool playlistCanReorder(PlaylistContent content, PlaylistSort? sort) =>
    content.subject.canReorder && sort == PlaylistSort.custom;

/// Studio's order for the list [playlistId] while its screen is open;
/// null is the list's default ([PlaylistContent.defaultSort]).
@riverpod
class PlaylistSortChoice extends _$PlaylistSortChoice {
  @override
  PlaylistSort? build(String playlistId) => null;

  void choose(PlaylistSort sort) => state = sort;
}

/// The list a route's [playlistId] names, and what its screen does:
/// Play, Shuffle and a tapped song start it as the queue with its source
/// (WI-055), in the order shown (the screen passes it: Studio's sort,
/// Simple's default); an app playlist's songs can be dragged to a new place
/// and taken out, a Liked song unliked, each with "Undo".
///
/// Null when it is not there: no such playlist (deleted), a mix that is
/// not among today's, or an id that names nothing.
@riverpod
class PlaylistController extends _$PlaylistController {
  @override
  Future<PlaylistContent?> build(String playlistId) async {
    switch (PlaylistSubject.parse(playlistId)) {
      case null:
        return null;
      case AppPlaylistRef(:final id):
        // Both watched before the first await: a change to either rebuilds.
        final playlist = ref.watch(appPlaylistProvider(id).future);
        final tracks = ref.watch(appPlaylistTracksProvider(id).future);
        await Future.wait([playlist, tracks]);
        final found = await playlist;
        if (found == null) return null;
        if (found.isSmart) {
          // WI-047: a smart playlist's songs come from its rule (sorted and
          // cut to its limit), not from entries; its queue still carries
          // the playlist as its source.
          final rule = ref.watch(smartPlaylistRuleProvider(id).future);
          final smart = await ref.watch(smartPlaylistTracksProvider(id).future);
          return PlaylistContent(
            subject: AppPlaylistSubject(found, ruleSort: (await rule)?.sort),
            items: [
              for (final track in smart.tracks)
                PlaylistItem(track: track, addedAt: track.dateAdded),
            ],
          );
        }
        return PlaylistContent(
          subject: AppPlaylistSubject(found),
          items: [
            for (final listed in await tracks)
              PlaylistItem(
                track: listed.track,
                entry: listed.entry,
                addedAt: listed.entry.addedAt,
              ),
          ],
        );
      case LikedSongsRef():
        final liked = await ref.watch(likedSongsProvider.future);
        return PlaylistContent(
          subject: const LikedSongsSubject(),
          items: [for (final track in liked) PlaylistItem(track: track)],
        );
      case DailyMixRef(:final mixId):
        final mixes = await ref.watch(homeDailyMixesProvider.future);
        for (final mix in mixes) {
          if (mix.id != mixId) continue;
          return PlaylistContent(
            subject: DailyMixSubject(mix),
            items: [for (final track in mix.tracks) PlaylistItem(track: track)],
          );
        }
        return null;
    }
  }

  PlaylistContent? get _content => state.value;

  /// The songs of the list in [sort] (as the screen shows them).
  List<Track> _tracksIn(PlaylistSort? sort) => [
    for (final item in _content?.itemsIn(sort) ?? const <PlaylistItem>[])
      item.track,
  ];

  PlaySource? get _source => _content?.subject.source;

  /// Plays the list from its first song in [sort] (shuffle off).
  Future<void> play(PlaylistSort? sort) async {
    final source = _source;
    if (source == null) return;
    await ref.read(collectionPlayerProvider).play(_tracksIn(sort), source);
  }

  /// Plays the list shuffled, from a random song (shuffle on).
  Future<void> shuffle(PlaylistSort? sort) async {
    final source = _source;
    if (source == null) return;
    await ref.read(collectionPlayerProvider).shuffle(_tracksIn(sort), source);
  }

  /// Plays the list in [sort] from the song at [index] of it, keeping the
  /// shuffle setting.
  Future<void> playAt(PlaylistSort? sort, int index) async {
    final source = _source;
    if (source == null) return;
    await ref
        .read(collectionPlayerProvider)
        .playAt(_tracksIn(sort), index, source);
  }

  /// Moves the song at [from] to [to] (indexes of the list as it is, with
  /// [to] counted after the song left its place). The screen shows the new
  /// order at once; the stored order follows.
  ///
  /// Only an app playlist (not smart) moves, and only in its own order
  /// ([playlistCanReorder]).
  Future<void> move(int from, int to) async {
    final content = _content;
    if (content == null || !content.subject.canReorder) return;
    final items = [...content.items];
    if (from < 0 || from >= items.length || to < 0 || to >= items.length) {
      return;
    }
    if (from == to) return;
    final moving = items.removeAt(from);
    items.insert(to, moving);
    state = AsyncData(content.withItems(items));
    final entry = moving.entry;
    if (entry == null) return;
    // Positions count every stored entry, also those of songs not in the
    // library now; the song lands just before the one it was dropped on.
    final stored = await ref
        .read(playlistRepositoryProvider)
        .entries(entry.playlistId);
    final next = to + 1 < items.length ? items[to + 1].entry : null;
    final previous = to > 0 ? items[to - 1].entry : null;
    final target = _storedTarget(stored, entry, next, previous);
    if (target == null) return;
    await ref.read(playlistRepositoryProvider).move(entry.id, target);
  }

  /// The stored position that puts [moving] right after [previous] (or
  /// before [next] when it is first).
  static int? _storedTarget(
    List<PlaylistEntry> stored,
    PlaylistEntry moving,
    PlaylistEntry? next,
    PlaylistEntry? previous,
  ) {
    final without = [
      for (final e in stored)
        if (e.id != moving.id) e,
    ];
    if (without.length + 1 != stored.length) return null;
    if (previous != null) {
      final i = without.indexWhere((e) => e.id == previous.id);
      if (i >= 0) return i + 1;
    }
    if (next != null) {
      final i = without.indexWhere((e) => e.id == next.id);
      if (i >= 0) return i;
    }
    return 0;
  }

  /// Takes the song at [index] of the list in [sort] out: an app
  /// playlist's entry is removed, a Liked song unliked. The screen drops it
  /// at once. Returns what [undo] needs, or null when nothing was taken
  /// out.
  Future<PlaylistRemoval?> remove(PlaylistSort? sort, int index) async {
    final content = _content;
    if (content == null || !content.subject.canRemove) return null;
    final shownNow = content.itemsIn(sort);
    if (index < 0 || index >= shownNow.length) return null;
    final item = shownNow[index];
    final at = content.items.indexOf(item);
    if (at < 0) return null;
    state = AsyncData(content.withItems([...content.items]..removeAt(at)));
    switch (content.subject) {
      case AppPlaylistSubject():
        final entry = item.entry!;
        await ref.read(playlistRepositoryProvider).removeEntry(entry.id);
        return EntryRemoval(item.track, entry);
      case LikedSongsSubject():
        final likes = ref.read(likeRepositoryProvider);
        final like = await likes.forTrack(item.track.id);
        if (like == null) return null;
        await likes.delete(item.track.id);
        return LikeRemoval(item.track, like);
      case DailyMixSubject():
        return null;
    }
  }

  /// Takes several songs out at once (Select mode's "Remove", owner
  /// decision 2026-12-02): [items] of the list, each as [remove] would.
  /// The screen drops them at once. Returns what [undoRemovals] needs
  /// (empty when nothing was taken out: a list that cannot lose songs).
  Future<List<PlaylistRemoval>> removeItems(List<PlaylistItem> items) async {
    final content = _content;
    if (content == null || !content.subject.canRemove) return const [];
    final taking = {
      for (final item in items)
        if (content.items.contains(item)) item,
    };
    if (taking.isEmpty) return const [];
    state = AsyncData(
      content.withItems([
        for (final item in content.items)
          if (!taking.contains(item)) item,
      ]),
    );
    final removals = <PlaylistRemoval>[];
    switch (content.subject) {
      case AppPlaylistSubject():
        final playlists = ref.read(playlistRepositoryProvider);
        for (final item in taking) {
          final entry = item.entry!;
          if (await playlists.removeEntry(entry.id)) {
            removals.add(EntryRemoval(item.track, entry));
          }
        }
      case LikedSongsSubject():
        final likes = ref.read(likeRepositoryProvider);
        for (final item in taking) {
          final like = await likes.forTrack(item.track.id);
          if (like == null) continue;
          await likes.delete(item.track.id);
          removals.add(LikeRemoval(item.track, like));
        }
      case DailyMixSubject():
        break;
    }
    return removals;
  }

  /// Puts back what [remove] took out ([undoRemoval]).
  Future<void> undo(PlaylistRemoval removal) => undoRemoval(
    ref.read(playlistRepositoryProvider),
    ref.read(likeRepositoryProvider),
    removal,
  );
}

/// Puts back what [PlaylistController.removeItems] took out: entries in
/// the order of their old places, so each lands where it was; likes with
/// their times.
Future<void> undoRemovals(
  PlaylistRepository playlists,
  LikeRepository likes,
  List<PlaylistRemoval> removals,
) async {
  int placeOf(PlaylistRemoval removal) => switch (removal) {
    EntryRemoval(:final entry) => entry.position,
    LikeRemoval() => 0,
  };
  final ordered = [...removals]
    ..sort((a, b) => placeOf(a).compareTo(placeOf(b)));
  for (final removal in ordered) {
    await undoRemoval(playlists, likes, removal);
  }
}

/// Puts back what [PlaylistController.remove] took out: the entry at its
/// old place (or the end, should the playlist have grown shorter; nothing
/// when the playlist is gone), the like with its time. A function of the
/// stores, so the undo bar can run it after the screen has gone.
Future<void> undoRemoval(
  PlaylistRepository playlists,
  LikeRepository likes,
  PlaylistRemoval removal,
) async {
  switch (removal) {
    case EntryRemoval(:final entry):
      if (await playlists.byId(entry.playlistId) == null) return;
      final count = (await playlists.entries(entry.playlistId)).length;
      await playlists.insert(entry.playlistId, [
        entry.trackId,
      ], at: entry.position.clamp(0, count));
    case LikeRemoval(:final like):
      await likes.save(like);
  }
}
