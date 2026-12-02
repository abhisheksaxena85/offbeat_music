// Smart playlist rules CRUD (AC1) on an in-memory database, and the JSON
// form of their conditions.
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/playlists/data/drift_playlist_repository.dart';
import 'package:offbeat_music/features/playlists/data/drift_smart_playlist_rule_repository.dart';
import 'package:offbeat_music/features/playlists/data/smart_condition_json.dart';
import 'package:offbeat_music/features/playlists/domain/smart_playlist_rule.dart';

const allConditions = <SmartCondition>[
  GenreCondition('Indie'),
  GenreCondition('Jazz', exclude: true),
  YearCondition(from: 2015, to: 2025),
  PlayCountCondition(CountComparison.fewerThan, 5),
  PlayCountCondition(CountComparison.moreThan, 0),
  AddedWithinCondition(6, PeriodUnit.months),
  LikedCondition(),
  LikedCondition(liked: false),
];

void main() {
  late AppDatabase db;
  late DriftSmartPlaylistRuleRepository repository;
  late int playlistId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftSmartPlaylistRuleRepository(db);
    playlistId = (await DriftPlaylistRepository(
      db,
    ).create(name: 'Fresh finds', isSmart: true)).id;
  });

  tearDown(() => db.close());

  test('create, then read with every kind of condition in order', () async {
    final rule = SmartPlaylistRule(
      playlistId: playlistId,
      match: SmartMatch.any,
      conditions: allConditions,
      limit: 50,
      sort: SmartSort.mostPlayed,
    );

    await repository.save(rule);

    expect(await repository.forPlaylist(playlistId), rule);
    expect(await repository.forPlaylist(playlistId + 1), isNull);
  });

  test('update replaces the rule, including a limit that goes away', () async {
    await repository.save(
      SmartPlaylistRule(
        playlistId: playlistId,
        conditions: const [LikedCondition()],
        limit: 25,
      ),
    );
    final updated = SmartPlaylistRule(
      playlistId: playlistId,
      conditions: const [YearCondition(from: 1990, to: 1999)],
      sort: SmartSort.random,
    );

    await repository.save(updated);

    expect(await repository.forPlaylist(playlistId), updated);
  });

  test('watchForPlaylist: null, then each save, then null after a delete '
      '(WI-047)', () async {
    final seen = <SmartPlaylistRule?>[];
    final sub = repository.watchForPlaylist(playlistId).listen(seen.add);
    addTearDown(sub.cancel);
    await pumpEventQueue();
    final first = SmartPlaylistRule(
      playlistId: playlistId,
      conditions: const [LikedCondition()],
    );
    await repository.save(first);
    await pumpEventQueue();
    final second = SmartPlaylistRule(
      playlistId: playlistId,
      conditions: const [GenreCondition('Folk')],
      limit: 10,
    );
    await repository.save(second);
    await pumpEventQueue();
    await repository.delete(playlistId);
    await pumpEventQueue();
    expect(seen, [null, first, second, null]);
  });

  test('an empty rule (every track) round-trips', () async {
    final rule = SmartPlaylistRule(
      playlistId: playlistId,
      conditions: const [],
    );
    await repository.save(rule);
    expect(await repository.forPlaylist(playlistId), rule);
  });

  test('delete removes the rule and reports whether it existed', () async {
    await repository.save(
      SmartPlaylistRule(playlistId: playlistId, conditions: const []),
    );

    expect(await repository.delete(playlistId), isTrue);
    expect(await repository.forPlaylist(playlistId), isNull);
    expect(await repository.delete(playlistId), isFalse);
  });

  test('a rule needs an existing playlist', () async {
    expect(
      () => repository.save(
        SmartPlaylistRule(playlistId: playlistId + 1, conditions: const []),
      ),
      throwsA(isA<ArgumentError>()),
    );
  });

  group('condition JSON', () {
    test('round-trips every condition through text', () {
      final text = jsonEncode(encodeSmartConditions(allConditions));
      expect(decodeSmartConditions(jsonDecode(text)), allConditions);
    });

    test('has a stable shape', () {
      expect(
        encodeSmartConditions(const [
          GenreCondition('Indie'),
          AddedWithinCondition(2, PeriodUnit.weeks),
        ]),
        [
          {'type': 'genre', 'genre': 'Indie', 'exclude': false},
          {'type': 'addedWithin', 'amount': 2, 'unit': 'weeks'},
        ],
      );
    });

    test('rejects malformed input with a FormatException', () {
      for (final bad in <Object?>[
        null,
        {'type': 'genre'},
        [
          {'type': 'mood', 'mood': 'calm'},
        ],
        [
          {'type': 'genre', 'genre': '', 'exclude': false},
        ],
        [
          {'type': 'year', 'from': 2025, 'to': 2015},
        ],
        [
          {'type': 'plays', 'comparison': 'exactly', 'count': 3},
        ],
        [
          {'type': 'plays', 'comparison': 'fewerThan', 'count': -1},
        ],
        [
          {'type': 'addedWithin', 'amount': 0, 'unit': 'days'},
        ],
        [
          {'type': 'addedWithin', 'amount': 3, 'unit': 'years'},
        ],
        [
          {'type': 'liked', 'liked': 'yes'},
        ],
        ['liked'],
      ]) {
        expect(
          () => decodeSmartConditions(bad),
          throwsFormatException,
          reason: '$bad',
        );
      }
    });
  });
}
