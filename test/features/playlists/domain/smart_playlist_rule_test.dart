import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/playlists/domain/smart_playlist_rule.dart';

import '../../value_equality.dart';

void main() {
  // The S-52 artboard: Genre is Indie, Added within 6 months, Plays fewer
  // than 5; up to 50 songs, newest first.
  List<SmartCondition> designed() => [
    const GenreCondition('Indie'),
    const AddedWithinCondition(6, PeriodUnit.months),
    const PlayCountCondition(CountComparison.fewerThan, 5),
  ];

  SmartPlaylistRule rule({
    int playlistId = 4,
    SmartMatch match = SmartMatch.all,
    List<SmartCondition>? conditions,
    int? limit = 50,
    SmartSort sort = SmartSort.newestFirst,
  }) => SmartPlaylistRule(
    playlistId: playlistId,
    match: match,
    conditions: conditions ?? designed(),
    limit: limit,
    sort: sort,
  );

  group('SmartCondition', () {
    test('each kind has value equality over its own fields', () {
      // Calls through tear-offs are never const, so each call builds a new
      // instance (const instances with equal arguments are one object).
      const genre = GenreCondition.new;
      const year = YearCondition.new;
      const plays = PlayCountCondition.new;
      const addedWithin = AddedWithinCondition.new;
      const liked = LikedCondition.new;

      expectValueEquality<SmartCondition>(genre('Indie'), genre('Indie'), {
        'genre': genre('Folk'),
        'exclude': genre('Indie', exclude: true),
      });
      expectValueEquality<SmartCondition>(
        year(from: 2020, to: 2025),
        year(from: 2020, to: 2025),
        {'from': year(from: 2019, to: 2025), 'to': year(from: 2020, to: 2026)},
      );
      expectValueEquality<SmartCondition>(
        plays(CountComparison.fewerThan, 5),
        plays(CountComparison.fewerThan, 5),
        {
          'comparison': plays(CountComparison.moreThan, 5),
          'count': plays(CountComparison.fewerThan, 6),
        },
      );
      expectValueEquality<SmartCondition>(
        addedWithin(6, PeriodUnit.months),
        addedWithin(6, PeriodUnit.months),
        {
          'amount': addedWithin(5, PeriodUnit.months),
          'unit': addedWithin(6, PeriodUnit.weeks),
        },
      );
      expectValueEquality<SmartCondition>(liked(), liked(), {
        'liked': liked(liked: false),
      });
    });

    test('kinds with equal-looking fields never equal each other', () {
      expect(const LikedCondition(), isNot(const GenreCondition('Liked')));
      expect(
        const YearCondition(from: 5, to: 5),
        isNot(const PlayCountCondition(CountComparison.fewerThan, 5)),
      );
    });

    test('a switch over the sealed type is exhaustive', () {
      String describe(SmartCondition c) => switch (c) {
        GenreCondition() => 'genre',
        YearCondition() => 'year',
        PlayCountCondition() => 'plays',
        AddedWithinCondition() => 'added',
        LikedCondition() => 'liked',
      };
      expect(designed().map(describe), ['genre', 'added', 'plays']);
    });
  });

  group('SmartPlaylistRule', () {
    test('value equality covers every field, conditions by value', () {
      expectValueEquality(rule(), rule(), {
        'playlistId': rule(playlistId: 5),
        'match': rule(match: SmartMatch.any),
        'conditions (one less)': rule(conditions: designed()..removeLast()),
        'conditions (order)': rule(conditions: designed().reversed.toList()),
        'limit': rule(limit: null),
        'sort': rule(sort: SmartSort.mostPlayed),
      });
    });

    test('defaults: all, no limit, newest first', () {
      final r = SmartPlaylistRule(playlistId: 1, conditions: const []);
      expect(r.match, SmartMatch.all);
      expect(r.limit, isNull);
      expect(r.sort, SmartSort.newestFirst);
      expect(r.conditions, isEmpty);
    });

    test('conditions are copied and cannot be changed afterwards', () {
      final source = designed();
      final r = rule(conditions: source);
      source.clear();
      expect(r.conditions, hasLength(3));
      expect(
        () => r.conditions.add(const LikedCondition()),
        throwsUnsupportedError,
      );
    });

    test('the limit must be positive', () {
      expect(() => rule(limit: 0), throwsArgumentError);
      expect(() => rule(limit: -5), throwsArgumentError);
      expect(rule(limit: 1).limit, 1);
    });
  });
}
