// Recent searches keep order, dedupe and cap at 10 (WI-023, AC4), on the
// drift repository.
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/data/drift_recent_search_repository.dart';
import 'package:offbeat_music/features/search/domain/recent_searches.dart';

void main() {
  late AppDatabase db;
  late DriftRecentSearchRepository repository;
  late RecentSearches recent;
  final start = DateTime.utc(2026, 11, 30, 20);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftRecentSearchRepository(db);
    recent = RecentSearches(repository);
  });

  tearDown(() => db.close());

  // Records [queries] one minute apart, oldest first.
  Future<void> recordAll(List<String> queries, {int from = 0}) async {
    for (final (i, query) in queries.indexed) {
      await recent.record(query, at: start.add(Duration(minutes: from + i)));
    }
  }

  Future<List<String>> shown() async => [
    for (final s in await recent.watch().first) s.query,
  ];

  test('newest first; searching again moves a query to the top', () async {
    await recordAll(['low tide', 'juno varela', 'songs for rain']);
    expect(await shown(), ['songs for rain', 'juno varela', 'low tide']);

    await recordAll(['low tide'], from: 10);
    expect(await shown(), ['low tide', 'songs for rain', 'juno varela']);
  });

  test('one entry per query, ignoring case, accents, punctuation and '
      'spacing; the latest spelling is kept', () async {
    await recordAll(['low  tide!', 'Élan', 'LOW TIDE', 'elan']);

    expect(await shown(), ['elan', 'LOW TIDE']);
    expect(await repository.all(), hasLength(2));
  });

  test('surrounding and repeated spaces are not stored', () async {
    await recordAll(['  salt   in the  wiring ']);
    expect(await shown(), ['salt in the wiring']);
  });

  test('keeps the 10 newest', () async {
    await recordAll([for (var i = 1; i <= 12; i++) 'query $i']);

    final expected = [for (var i = 12; i >= 3; i--) 'query $i'];
    expect(await shown(), expected);
    // Stored too, not only shown.
    expect([for (final s in await repository.all()) s.query], expected);
  });

  test('searching again at the cap drops nothing else', () async {
    await recordAll([for (var i = 1; i <= 10; i++) 'query $i']);
    await recordAll(['QUERY 5'], from: 20);

    final list = await shown();
    expect(list, hasLength(10));
    expect(list.first, 'QUERY 5');
    expect(list, contains('query 1'));
  });

  test('text without words is not recorded', () async {
    await recordAll(['', '   ', '?!', '--']);
    expect(await shown(), isEmpty);
  });

  test('remove one and clear all', () async {
    await recordAll(['a', 'b', 'c']);

    expect(await recent.remove('b'), isTrue);
    expect(await recent.remove('b'), isFalse);
    expect(await shown(), ['c', 'a']);

    await recent.clear();
    expect(await shown(), isEmpty);
  });

  test('the list updates as searches are recorded and removed', () async {
    final updates = recent.watch().map((l) => [for (final s in l) s.query]);
    final expectation = expectLater(
      updates,
      emitsInOrder([
        <String>[],
        ['low tide'],
        <String>[],
      ]),
    );
    await Future<void>.delayed(Duration.zero);
    await recordAll(['low tide']);
    await recent.remove('low tide');
    await expectation;
  });

  test('records made at once never show more than 10', () async {
    await Future.wait([
      for (var i = 1; i <= 14; i++)
        recent.record('query $i', at: start.add(Duration(minutes: i))),
    ]);
    expect(await shown(), hasLength(lessThanOrEqualTo(10)));

    await recordAll(['one more'], from: 30);
    expect(await repository.all(), hasLength(10));
  });
}
