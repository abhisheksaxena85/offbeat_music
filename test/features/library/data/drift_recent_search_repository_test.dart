// The recent-search repository methods added by WI-023: watch, replace in
// one transaction, delete all.
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/data/drift_recent_search_repository.dart';
import 'package:offbeat_music/features/library/domain/recent_search.dart';

void main() {
  late AppDatabase db;
  late DriftRecentSearchRepository repository;
  final at = DateTime.utc(2026, 11, 30, 20);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftRecentSearchRepository(db);
  });

  tearDown(() => db.close());

  RecentSearch search(String query, int minute) => RecentSearch(
    query: query,
    searchedAt: at.add(Duration(minutes: minute)),
  );

  List<String> queries(List<RecentSearch> list) => [
    for (final s in list) s.query,
  ];

  test('replace removes the given queries and saves the search', () async {
    await repository.save(search('a', 1));
    await repository.save(search('b', 2));

    await repository.replace(search('c', 3), removing: ['a', 'missing']);

    expect(queries(await repository.all()), ['c', 'b']);
  });

  test('replace writes once: a watcher sees one change', () async {
    await repository.save(search('a', 1));
    final updates = repository.watchAll().map(queries);
    final expectation = expectLater(
      updates,
      emitsInOrder([
        ['a'],
        ['b'],
      ]),
    );
    await Future<void>.delayed(Duration.zero);
    await repository.replace(search('b', 2), removing: ['a']);
    await expectation;
  });

  test('deleteAll removes every search', () async {
    await repository.save(search('a', 1));
    await repository.save(search('b', 2));

    await repository.deleteAll();

    expect(await repository.all(), isEmpty);
    expect(await repository.watchAll().first, isEmpty);
  });
}
