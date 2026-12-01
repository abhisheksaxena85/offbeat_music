import 'dart:math' as math;

import '../../../library/domain/search_index.dart';
import '../../../library/domain/library_sort.dart';
import '../../domain/search_text.dart';

// "Did you mean" on No results (S-73, WI-032): spelling-tolerant
// alternatives built from names in the library.
//
// - Candidates: song titles that the FTS index finds by the first letter of
//   every typed word (`SearchIndex.songsByTitle` with one-letter prefixes),
//   and album, artist and playlist names whose words start the same way.
//   A typo in a word's first letter is not corrected ("Check the spelling"
//   stays on screen).
// - A name fits when each typed word is within [allowedEdits] of one of its
//   words: letters added, left out, changed or two neighbours swapped
//   ("lwo" → "low", "raido" → "radio"). The last typed word may also be
//   the start of a word, as search matches it while typing.
// - The suggestion is the name's words that fit, in the typed order,
//   lower-cased ("low tide radio"); searching it finds that name. Best
//   first: fewest edits, then the name with fewest extra words, then A–Z.

/// How many edits a typed word of [length] letters may be away from a word
/// in the library: none up to two letters, one up to five, two above.
int allowedEdits(int length) => length <= 2 ? 0 : (length <= 5 ? 1 : 2);

/// The edits between [a] and [b]: letters inserted, deleted or substituted,
/// and two adjacent letters swapped (optimal string alignment distance).
/// Stops early and returns `max + 1` once the distance must exceed [max].
int editDistance(String a, String b, {int max = 1 << 30}) {
  if ((a.length - b.length).abs() > max) return max + 1;
  if (a == b) return 0;
  var before = List<int>.filled(b.length + 1, 0);
  var previous = List<int>.generate(b.length + 1, (j) => j);
  var current = List<int>.filled(b.length + 1, 0);
  for (var i = 1; i <= a.length; i++) {
    current[0] = i;
    var rowMin = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
      var d = math.min(
        math.min(previous[j] + 1, current[j - 1] + 1),
        previous[j - 1] + cost,
      );
      if (i > 1 &&
          j > 1 &&
          a.codeUnitAt(i - 1) == b.codeUnitAt(j - 2) &&
          a.codeUnitAt(i - 2) == b.codeUnitAt(j - 1)) {
        d = math.min(d, before[j - 2] + 1);
      }
      current[j] = d;
      rowMin = math.min(rowMin, d);
    }
    if (rowMin > max) return max + 1;
    final spare = before;
    before = previous;
    previous = current;
    current = spare;
  }
  return previous[b.length];
}

/// How [name] fits a misspelled [query]: the suggestion text and its edits,
/// or null when some typed word has no word of the name close enough.
({String text, int edits, int extraWords})? fitName(
  String name,
  SearchQuery query,
) {
  final q = query.keys;
  if (q.isEmpty) return null;
  final tokens = tokensOf(name);
  if (tokens.isEmpty) return null;
  final words = <String>[];
  var edits = 0;
  for (final (i, typed) in q.indexed) {
    final allowed = allowedEdits(typed.length);
    final last = i == q.length - 1;
    var best = allowed + 1;
    SearchToken? bestToken;
    for (final token in tokens) {
      if (token.key.isEmpty || token.key[0] != typed[0]) continue;
      var d = editDistance(typed, token.key, max: allowed);
      if (last && d > 0 && token.key.length > typed.length) {
        // Still typing: the start of the word may be enough.
        d = math.min(
          d,
          editDistance(
            typed,
            token.key.substring(0, typed.length),
            max: allowed,
          ),
        );
      }
      if (d < best) {
        best = d;
        bestToken = token;
      }
    }
    if (bestToken == null) return null;
    edits += best;
    words.add(name.substring(bestToken.start, bestToken.end).toLowerCase());
  }
  return (
    text: words.join(' '),
    edits: edits,
    extraWords: math.max(0, tokens.length - q.length),
  );
}

/// Finds "Did you mean" suggestions in the library ([SearchIndex]).
class SearchSuggester {
  SearchSuggester(this._index);

  final SearchIndex _index;

  /// Up to [limit] suggestions for [text], best first; empty when nothing
  /// in the library is close, or when [text] has no words. A suggestion is
  /// never [text] itself (case, accents and spacing ignored).
  Future<List<String>> suggest(String text, {int limit = 3}) async {
    final query = SearchQuery(text);
    if (query.isEmpty) return const [];
    final initials = [for (final key in query.keys) key[0]];
    final (songs, albums, artists, playlists) = await (
      _index.songsByTitle(initials),
      _index.albums(),
      _index.artists(),
      _index.playlists(),
    ).wait;
    final names = <String>{
      for (final s in songs) s.title,
      for (final a in albums) a.title,
      for (final a in artists) a.name,
      for (final p in playlists) p.playlist.name,
    };

    final typedKey = query.keys.join(' ');
    final best = <String, (int, int, String)>{};
    for (final name in names) {
      final fit = fitName(name, query);
      if (fit == null) continue;
      final key = SearchQuery(fit.text).keys.join(' ');
      if (key == typedKey) continue;
      final rank = (fit.edits, fit.extraWords, sortKeyOf(fit.text));
      final kept = best[fit.text];
      if (kept == null || _compare(rank, kept) < 0) best[fit.text] = rank;
    }
    final ranked = best.entries.toList()
      ..sort((a, b) {
        final order = _compare(a.value, b.value);
        return order != 0 ? order : a.key.compareTo(b.key);
      });
    return [for (final e in ranked.take(limit)) e.key];
  }

  static int _compare((int, int, String) a, (int, int, String) b) {
    var order = a.$1.compareTo(b.$1);
    if (order != 0) return order;
    order = a.$2.compareTo(b.$2);
    return order != 0 ? order : a.$3.compareTo(b.$3);
  }
}
