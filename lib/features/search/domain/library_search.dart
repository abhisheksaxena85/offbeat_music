import '../../library/domain/search_index.dart';
import 'search_results.dart';
import 'search_text.dart';

/// Ranked search across the library (S-12; WI-023).
///
/// - Songs match by title, artist or album; albums, artists and playlists
///   by their name; lyrics by a line holding every word. Each word matches
///   the start of a word, ignoring case and accents.
/// - Each group is ranked by [MatchTier] of the item's own name (exact >
///   prefix > contains > all words > found by artist or album only), then:
///   songs by plays, albums by title, artists by tracks in the library,
///   playlists by name; then A–Z and id.
/// - Top result: the best-ranked item whose name matches (tier above
///   [MatchTier.other]) across songs, albums, artists and playlists; on an
///   equal tier, an artist wins over an album, an album over a playlist and a
///   playlist over a song (a name that is both an album and its title track
///   opens the album). No top result when no name matches, e.g. a lyrics-only
///   search. The top result leaves its group.
/// - Lyrics: lines holding the words together come before lines holding
///   them apart; otherwise the index's rank order.
class LibrarySearch {
  LibrarySearch(this._index, {this.limits = const SearchLimits()});

  final SearchIndex _index;
  final SearchLimits limits;

  // Lyric candidates read per kept lyric match: some candidates have the
  // words on different lines, or only in LRC time tags, and are dropped.
  static const int _lyricsOverRead = 3;

  Future<SearchResults> search(String text) async {
    final query = SearchQuery(text);
    if (query.isEmpty) return SearchResults.empty(text);

    final (titleSongs, lyricCandidates, albums, artists, playlists) = await (
      _index.songsByTitle(query.words),
      _index.lyrics(query.words, limit: limits.lyrics * _lyricsOverRead),
      _index.albums(),
      _index.artists(),
      _index.playlists(),
    ).wait;
    // Songs found by title always rank above songs found only by their
    // artist or album, so those are read only when titles leave room (the
    // group's limit plus a possible top result).
    final songs = _rankedBy(
      titleSongs,
      query,
      name: (c) => c.title,
      id: (c) => c.id.value,
      before: (a, b) => b.plays.compareTo(a.plays),
    );
    if (songs.length <= limits.songs) {
      songs.addAll(
        _rankedBy(
          await _index.songsByArtistOrAlbum(query.words),
          query,
          name: (c) => c.title,
          id: (c) => c.id.value,
          keepOther: true,
          before: (a, b) => b.plays.compareTo(a.plays),
        ),
      );
    }
    final albumHits = [
      for (final r in _rankedBy(
        albums,
        query,
        name: (a) => a.title,
        id: (a) => a.id.value,
      ))
        AlbumHit(r.item, r.tier),
    ];
    final artistHits = [
      for (final r in _rankedBy(
        artists,
        query,
        name: (a) => a.name,
        id: (a) => a.id.value,
        before: (a, b) => b.trackCount.compareTo(a.trackCount),
      ))
        ArtistHit(r.item, r.tier),
    ];
    final playlistHits = [
      for (final r in _rankedBy(
        playlists,
        query,
        name: (p) => p.playlist.name,
        id: (p) => '${p.playlist.id}',
      ))
        PlaylistHit(r.item, r.tier),
    ];

    final lyricLines =
        <(LyricsCandidate, LyricLine, int)>[
          for (final (rank, c) in lyricCandidates.indexed)
            if (findLyricLine(c.lyrics, query) case final line?)
              (c, line, rank),
        ]..sort(
          (a, b) => _then([
            () => (a.$2.isPhrase ? 0 : 1).compareTo(b.$2.isPhrase ? 0 : 1),
            () => a.$3.compareTo(b.$3),
          ]),
        );
    final keptLyrics = lyricLines.take(limits.lyrics).toList();

    // Top result: the first of each group, best tier, then type order
    // (artist, album, playlist, song).
    final firsts = <MatchTier?>[
      artistHits.firstOrNull?.tier,
      albumHits.firstOrNull?.tier,
      playlistHits.firstOrNull?.tier,
      songs.firstOrNull?.tier,
    ];
    int? topType;
    for (final (type, tier) in firsts.indexed) {
      if (tier == null || tier == MatchTier.other) continue;
      if (topType == null || tier.index < firsts[topType]!.index) {
        topType = type;
      }
    }

    final keptSongs = songs.skip(topType == 3 ? 1 : 0).take(limits.songs);
    final topSongId = topType == 3 ? songs.first.item.id : null;
    final tracks = await _index.tracks([
      ?topSongId,
      for (final r in keptSongs) r.item.id,
      for (final (c, _, _) in keptLyrics) c.id,
    ]);
    final byId = {for (final t in tracks) t.id: t};

    final SearchHit? top = switch (topType) {
      0 => artistHits.first,
      1 => albumHits.first,
      2 => playlistHits.first,
      3 =>
        byId[topSongId] == null
            ? null
            : SongHit(byId[topSongId]!, songs.first.tier),
      _ => null,
    };

    return SearchResults(
      query: text,
      top: top,
      songs: [for (final r in keptSongs) ?byId[r.item.id]],
      albums: [
        for (final hit in albumHits.skip(topType == 1 ? 1 : 0)) hit.album,
      ].take(limits.albums).toList(),
      artists: [
        for (final hit in artistHits.skip(topType == 0 ? 1 : 0)) hit.artist,
      ].take(limits.artists).toList(),
      playlists: [
        for (final hit in playlistHits.skip(topType == 2 ? 1 : 0)) hit.playlist,
      ].take(limits.playlists).toList(),
      lyrics: [
        for (final (c, line, _) in keptLyrics)
          if (byId[c.id] case final track?) LyricMatch(track, line),
      ],
    );
  }
}

// One item with how its name matched.
final class _Ranked<T> {
  _Ranked(this.item, NameMatch match, this.name, this.id)
    : tier = match.tier,
      key = match.key;

  final T item;
  final MatchTier tier;
  final String key;
  final String name;
  final String id;
}

// [items] whose name matches [query] (all of them with [keepOther]: songs
// found by artist or album), best first: tier, then [before], then the
// name's sort key, the name as written and the id. Each name is folded
// once; the sort compares precomputed keys only.
List<_Ranked<T>> _rankedBy<T>(
  Iterable<T> items,
  SearchQuery query, {
  required String Function(T) name,
  required String Function(T) id,
  int Function(T, T)? before,
  bool keepOther = false,
}) {
  final ranked = <_Ranked<T>>[];
  for (final item in items) {
    final itemName = name(item);
    final match = matchName(itemName, query);
    if (keepOther || match.tier != MatchTier.other) {
      ranked.add(_Ranked(item, match, itemName, id(item)));
    }
  }
  return ranked..sort((a, b) {
    var order = a.tier.index - b.tier.index;
    if (order != 0) return order;
    if (before != null) {
      order = before(a.item, b.item);
      if (order != 0) return order;
    }
    order = a.key.compareTo(b.key);
    if (order != 0) return order;
    order = a.name.compareTo(b.name);
    return order != 0 ? order : a.id.compareTo(b.id);
  });
}

// The first non-zero comparison, or 0; later ones are not computed.
int _then(List<int Function()> comparisons) {
  for (final compare in comparisons) {
    final result = compare();
    if (result != 0) return result;
  }
  return 0;
}
