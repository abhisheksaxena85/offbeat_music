// WI-032: "Did you mean" on No results (S-73): edit distance, how a name
// fits a misspelled query, and suggestions from the seeded library of
// WI-023 (with the search samples: the album and title track "Low Tide
// Radio").
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/data/drift_search_index.dart';
import 'package:offbeat_music/features/search/domain/search_text.dart';
import 'package:offbeat_music/features/search/presentation/shared/search_suggestions.dart';

import '../../../library/data/seeded_library.dart';
import '../../search_samples.dart';

void main() {
  group('editDistance', () {
    test('counts insertions, deletions and substitutions', () {
      expect(editDistance('tide', 'tide'), 0);
      expect(editDistance('tid', 'tide'), 1);
      expect(editDistance('tidee', 'tide'), 1);
      expect(editDistance('tibe', 'tide'), 1);
      expect(editDistance('', 'low'), 3);
      expect(editDistance('kitten', 'sitting'), 3);
    });

    test('two neighbours swapped count as one edit', () {
      expect(editDistance('lwo', 'low'), 1);
      expect(editDistance('tdie', 'tide'), 1);
      expect(editDistance('raido', 'radio'), 1);
    });

    test('stops at max + 1 once the distance must exceed it', () {
      expect(editDistance('abcdef', 'uvwxyz', max: 1), 2);
      expect(editDistance('a', 'abcd', max: 2), 3);
      expect(editDistance('lwo', 'low', max: 1), 1);
    });
  });

  test('allowedEdits: none up to 2 letters, 1 up to 5, 2 above', () {
    expect(
      [for (var n = 1; n <= 7; n++) allowedEdits(n)],
      [0, 0, 1, 1, 1, 2, 2],
    );
  });

  group('fitName', () {
    test('each typed word finds a close word of the name', () {
      final fit = fitName('Low Tide Radio', SearchQuery('lwo tdie raido'))!;
      expect(fit.text, 'low tide radio');
      expect(fit.edits, 3);
      expect(fit.extraWords, 0);
    });

    test('keeps the typed order and counts the name\'s other words', () {
      final fit = fitName('Low Tide Radio', SearchQuery('raido lwo'))!;
      expect(fit.text, 'radio low');
      expect(fit.extraWords, 1);
    });

    test('the last word may be the start of a word (still typing)', () {
      // "tdi" is two edits from "tide" but one from its start "tid".
      expect(fitName('Low Tide', SearchQuery('lwo tdi'))?.text, 'low tide');
      // Not for an earlier word.
      expect(fitName('Low Tide', SearchQuery('tdi lwo')), isNull);
    });

    test('no fit when a word is too far, or its first letter differs', () {
      expect(fitName('Low Tide Radio', SearchQuery('lwo tdie xyz')), isNull);
      expect(fitName('Low Tide Radio', SearchQuery('kow')), isNull);
      // Two letters: no edits allowed.
      expect(fitName('Low Tide Radio', SearchQuery('lw')), isNull);
    });

    test('keeps accents, folds case', () {
      expect(fitName('Óvalo No. 5', SearchQuery('ovlao'))?.text, 'óvalo');
    });
  });

  group('SearchSuggester on the seeded library', () {
    late AppDatabase db;
    late SearchSuggester suggester;

    setUp(() async {
      db = await openSeededLibrary();
      await addSearchSamples(db);
      suggester = SearchSuggester(DriftSearchIndex(db));
    });

    tearDown(() => db.close());

    test('the artboard\'s typo finds "low tide radio"', () async {
      expect(await suggester.suggest('lwo tdie raido'), ['low tide radio']);
    });

    test('artist, album and title words, accents kept', () async {
      expect(await suggester.suggest('Mria Solanke'), ['mira solanke']);
      expect(await suggester.suggest('glas elevatr'), ['glass elevator']);
      expect(await suggester.suggest('ovlao'), ['óvalo']);
    });

    test('fewest edits first, at most [limit]', () async {
      // "papr" is one edit from "paper" (Paper Moons, Paper Lanterns).
      expect(await suggester.suggest('papr moons'), ['paper moons']);
      final many = await suggester.suggest('papr', limit: 1);
      expect(many, ['paper']);
    });

    test(
      'nothing for text without words, a correct query or no close name',
      () async {
        expect(await suggester.suggest(''), isEmpty);
        expect(await suggester.suggest('  !? '), isEmpty);
        expect(await suggester.suggest('Low Tide'), isEmpty);
        expect(await suggester.suggest('kow tide'), isEmpty);
        expect(await suggester.suggest('zzzz qqqq'), isEmpty);
      },
    );
  });
}
