import '../../library/domain/library_sort.dart';

// How search compares text (WI-023): words are runs of letters, digits and
// combining marks (what the FTS5 `unicode61` tokenizer keeps together), and
// compare by `sortKeyOf` (case and Latin accents ignored). Matching is at
// word starts, as the FTS5 index matches: "tide" finds "Low Tide" but not
// "Riptide".

// A non-ASCII character that belongs to a word.
final RegExp _wordChar = RegExp(r'^[\p{L}\p{N}\p{M}]$', unicode: true);

/// One word of a text, folded, with where it is in the original text.
final class SearchToken {
  const SearchToken(this.key, this.start, this.end);

  /// The word through `sortKeyOf`.
  final String key;

  /// Its UTF-16 range in the original text.
  final int start;
  final int end;
}

/// The words of [text], in order.
///
/// Scanned by hand: ASCII letters and digits are checked directly (most
/// titles), other characters with a Unicode class test.
List<SearchToken> tokensOf(String text) {
  final tokens = <SearchToken>[];
  var start = -1;
  var i = 0;
  while (i < text.length) {
    final unit = text.codeUnitAt(i);
    var width = 1;
    final bool inWord;
    if (unit < 0x80) {
      final lower = unit | 0x20;
      inWord =
          (unit >= 0x30 && unit <= 0x39) || (lower >= 0x61 && lower <= 0x7A);
    } else {
      if (unit >= 0xD800 && unit <= 0xDBFF && i + 1 < text.length) width = 2;
      inWord = _wordChar.hasMatch(text.substring(i, i + width));
    }
    if (inWord) {
      if (start < 0) start = i;
    } else if (start >= 0) {
      tokens.add(_token(text, start, i));
      start = -1;
    }
    i += width;
  }
  if (start >= 0) tokens.add(_token(text, start, text.length));
  return tokens;
}

SearchToken _token(String text, int start, int end) =>
    SearchToken(sortKeyOf(text.substring(start, end)), start, end);

/// What the person typed, split into words.
final class SearchQuery {
  factory SearchQuery(String text) {
    final tokens = tokensOf(text);
    return SearchQuery._(
      text,
      [for (final t in tokens) text.substring(t.start, t.end)],
      [for (final t in tokens) t.key],
    );
  }

  SearchQuery._(this.text, this.words, this.keys);

  /// As typed.
  final String text;

  /// The words as typed (for the FTS5 index, which folds them itself).
  final List<String> words;

  /// The words through `sortKeyOf` (for ranking in Dart).
  final List<String> keys;

  /// True when there is nothing to search for.
  bool get isEmpty => words.isEmpty;
}

/// How well a name (track title, album title, artist or playlist name)
/// matches a query. Lower is better; the WI's order "exact title > prefix
/// > contains", then the looser matches.
enum MatchTier {
  /// The name's words are the query's words ("low tide radio").
  exact,

  /// The name starts with the query; its last word may be cut short while
  /// typing ("low ti" for "Low Tide Radio").
  prefix,

  /// The query's words appear together later in the name ("tide radio").
  contains,

  /// Every word of the query starts a word of the name, in any order
  /// ("radio low").
  words,

  /// The name does not match; the song was found by its artist or album.
  other,
}

/// How [name] matches [query], and the key it sorts by.
final class NameMatch {
  const NameMatch(this.tier, this.key);

  final MatchTier tier;

  /// The name's words through `sortKeyOf`, joined by spaces: what equal
  /// tiers are ordered by (A–Z, punctuation ignored).
  final String key;
}

/// How [name] matches [query]: its [MatchTier] ([MatchTier.other] when the
/// name does not contain every query word) and its sort key, from one pass
/// over the name.
NameMatch matchName(String name, SearchQuery query) {
  final n = [for (final t in tokensOf(name)) t.key];
  return NameMatch(_tierOf(n, query.keys), n.join(' '));
}

/// The [MatchTier] of [name] for [query].
MatchTier matchTier(String name, SearchQuery query) =>
    matchName(name, query).tier;

MatchTier _tierOf(List<String> n, List<String> q) {
  if (q.isEmpty) return MatchTier.other;
  final at = _phraseAt(n, q);
  if (at == 0) {
    final whole = n.length == q.length && n.last == q.last;
    return whole ? MatchTier.exact : MatchTier.prefix;
  }
  if (at > 0) return MatchTier.contains;
  final allWords = q.every((word) => n.any((token) => token.startsWith(word)));
  return allWords ? MatchTier.words : MatchTier.other;
}

// The first index where [query] starts in [tokens] as a phrase (every word
// equal, the last one a prefix), or -1.
int _phraseAt(List<String> tokens, List<String> query) {
  for (var i = 0; i + query.length <= tokens.length; i++) {
    var all = true;
    for (var j = 0; j < query.length && all; j++) {
      final token = tokens[i + j];
      all = j == query.length - 1
          ? token.startsWith(query[j])
          : token == query[j];
    }
    if (all) return i;
  }
  return -1;
}

/// A range of a text to highlight (UTF-16 offsets, end exclusive).
final class TextSpanRange {
  const TextSpanRange(this.start, this.end) : assert(start <= end);

  final int start;
  final int end;

  @override
  bool operator ==(Object other) =>
      other is TextSpanRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'TextSpanRange($start, $end)';
}

/// A lyric line that matched, as shown under the song (S-12 "In the
/// lyrics").
final class LyricLine {
  const LyricLine({
    required this.text,
    required this.highlights,
    required this.isPhrase,
  });

  /// The line without LRC time tags.
  final String text;

  /// The matched words in [text], in order: one range for a phrase match,
  /// else one per query word.
  final List<TextSpanRange> highlights;

  /// True when the query appears in the line as typed (words together, in
  /// order); false when its words are spread over the line.
  final bool isPhrase;

  @override
  bool operator ==(Object other) =>
      other is LyricLine &&
      other.text == text &&
      other.isPhrase == isPhrase &&
      _listEquals(other.highlights, highlights);

  @override
  int get hashCode => Object.hash(text, isPhrase, Object.hashAll(highlights));

  @override
  String toString() => 'LyricLine("$text", $highlights)';
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

// LRC time and metadata tags at the start of a line (`[00:12.34]`,
// `[ar:Mira]`), and enhanced-LRC word times (`<00:12.34>`).
final RegExp _lineTags = RegExp(r'^\s*(\[[^\]]*\]\s*)+');
final RegExp _wordTimes = RegExp(r'<\d+:\d+(?:[.:]\d+)?>');

/// [line] as shown: LRC tags removed, surrounding space trimmed.
String lyricLineText(String line) =>
    line.replaceFirst(_lineTags, '').replaceAll(_wordTimes, '').trim();

/// The best line of [lyrics] (plain text or LRC source) for [query]: the
/// first line holding the query as a phrase, else the first holding every
/// word. Null when no single line holds every word (the words are spread
/// over several lines, or matched only LRC time tags).
LyricLine? findLyricLine(String lyrics, SearchQuery query) {
  final q = query.keys;
  if (q.isEmpty) return null;
  LyricLine? spread;
  for (final raw in lyrics.split(RegExp(r'\r\n|\r|\n'))) {
    final text = lyricLineText(raw);
    if (text.isEmpty) continue;
    final tokens = tokensOf(text);
    final keys = [for (final t in tokens) t.key];
    final at = _phraseAt(keys, q);
    if (at >= 0) {
      return LyricLine(
        text: text,
        highlights: [
          TextSpanRange(tokens[at].start, tokens[at + q.length - 1].end),
        ],
        isPhrase: true,
      );
    }
    if (spread != null) continue;
    // Each query word's first token; two words may share one ("lo", "low").
    final hits = <SearchToken>{};
    for (final word in q) {
      final i = keys.indexWhere((k) => k.startsWith(word));
      if (i < 0) {
        hits.clear();
        break;
      }
      hits.add(tokens[i]);
    }
    if (hits.isNotEmpty) {
      final ordered = hits.toList()..sort((a, b) => a.start.compareTo(b.start));
      spread = LyricLine(
        text: text,
        highlights: [for (final t in ordered) TextSpanRange(t.start, t.end)],
        isPhrase: false,
      );
    }
  }
  return spread;
}
