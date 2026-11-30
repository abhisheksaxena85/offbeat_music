// How search compares text: words, match tiers and lyric lines (WI-023,
// AC2).
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/search/domain/search_text.dart';

void main() {
  group('SearchQuery', () {
    test('splits words on anything but letters, digits and marks', () {
      final query = SearchQuery(' Low-tide, "radio"* AND ');
      expect(query.words, ['Low', 'tide', 'radio', 'AND']);
      expect(query.keys, ['low', 'tide', 'radio', 'and']);
    });

    test('keeps accented and non-Latin words whole', () {
      expect(SearchQuery('Écume rāga').keys, ['ecume', 'raga']);
      expect(SearchQuery('राग यमन').words, ['राग', 'यमन']);
    });

    test('has no words for blank or punctuation-only text', () {
      expect(SearchQuery('').isEmpty, isTrue);
      expect(SearchQuery('  !? -- ').isEmpty, isTrue);
    });
  });

  group('matchTier', () {
    MatchTier tier(String name, String query) =>
        matchTier(name, SearchQuery(query));

    test('exact: the same words, ignoring case, accents and punctuation', () {
      expect(tier('Low Tide Radio', 'low tide radio'), MatchTier.exact);
      expect(tier('Écume!', 'ecume'), MatchTier.exact);
    });

    test('prefix: the name starts with the query, last word cut short', () {
      expect(tier('Low Tide Radio', 'low tide'), MatchTier.prefix);
      expect(tier('Low Tide Radio', 'low ti'), MatchTier.prefix);
      expect(tier('Low Tide Radio', 'lo'), MatchTier.prefix);
      expect(tier('Low Tide', 'low tide radio'), MatchTier.other);
    });

    test('contains: the words together later in the name', () {
      expect(tier('Low Tide Radio', 'tide rad'), MatchTier.contains);
      expect(tier('Low Tide Radio', 'radio'), MatchTier.contains);
    });

    test('words: every word starts a word of the name, in any order', () {
      expect(tier('Low Tide Radio', 'radio low'), MatchTier.words);
      expect(tier('Low Tide Radio', 'ti lo'), MatchTier.words);
    });

    test('other: a word is missing or only inside a word', () {
      expect(tier('Low Tide Radio', 'low sea'), MatchTier.other);
      expect(tier('Riptide', 'tide'), MatchTier.other);
      expect(tier('Low Tide Radio', ''), MatchTier.other);
    });

    test('the tiers rank in the WI order', () {
      expect(MatchTier.values, [
        MatchTier.exact,
        MatchTier.prefix,
        MatchTier.contains,
        MatchTier.words,
        MatchTier.other,
      ]);
    });
  });

  group('findLyricLine', () {
    LyricLine? find(String lyrics, String query) =>
        findLyricLine(lyrics, SearchQuery(query));

    String highlighted(LyricLine line) =>
        [for (final h in line.highlights) line.text.substring(h.start, h.end)]
            .join('|');

    test('returns the line holding the words together, highlighted', () {
      final line = find(
        'Salt in the wiring\nLow tide radio, play it slow',
        'low tide',
      )!;
      expect(line.text, 'Low tide radio, play it slow');
      expect(line.isPhrase, isTrue);
      expect(highlighted(line), 'Low tide');
    });

    test('highlights whole words when the last one is cut short', () {
      final line = find('Low tide radio', 'tide ra')!;
      expect(highlighted(line), 'tide radio');
    });

    test('removes LRC time and metadata tags, and skips tag-only lines', () {
      const lrc =
          '[ar:Mira Solanke]\n[ti:Salt in the Wiring]\n'
          '[00:12.00][01:30.50]Salt in the <00:12.40>wiring\n'
          '[00:15.50] Low tide radio, play it slow';
      final line = find(lrc, 'wiring')!;
      expect(line.text, 'Salt in the wiring');
      expect(highlighted(line), 'wiring');
      // "Mira" is only in a metadata tag.
      expect(find(lrc, 'mira'), isNull);
    });

    test('a match in time tags only is no match', () {
      expect(find('[00:42.17]Quiet line', '42'), isNull);
    });

    test('a phrase line wins over an earlier line with the words apart', () {
      final line = find('the tide is low tonight\nlow tide again', 'low tide')!;
      expect(line.text, 'low tide again');
    });

    test('else the first line holding every word, each highlighted', () {
      final line = find(
        'nothing here\nthe tide is low tonight\nlow and then tide',
        'low tide',
      )!;
      expect(line.text, 'the tide is low tonight');
      expect(line.isPhrase, isFalse);
      expect(highlighted(line), 'tide|low');
    });

    test('punctuation between the words still makes a phrase', () {
      expect(find('low, tide', 'low tide')!.isPhrase, isTrue);
    });

    test('words on different lines are no match', () {
      expect(find('Low\ntide', 'low tide'), isNull);
    });

    test('offsets point into the original text, accents and all', () {
      final line = find('Straße der Écume', 'strasse ecume')!;
      expect(highlighted(line), 'Straße|Écume');
      expect(find('Œuvre à Straße', 'oeuvre a strasse')!.isPhrase, isTrue);
    });

    test('Windows and old Mac line ends split lines too', () {
      expect(find('one\r\ntwo\rthree', 'two')!.text, 'two');
    });
  });
}
