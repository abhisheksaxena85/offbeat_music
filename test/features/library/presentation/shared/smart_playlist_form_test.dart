// WI-047 session 2: the Smart playlist screen's rules without a widget
// (S-52): each rule's three parts and what they offer, a new rule's
// defaults, the draft's changes, the labels and the sheets' parsing.
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/library/presentation/shared/smart_playlist_form.dart';
import 'package:offbeat_music/features/playlists/domain/smart_playlist_rule.dart';
import 'package:offbeat_music/l10n/app_localizations_en.dart';

void main() {
  final l10n = AppLocalizationsEn();
  final now = DateTime(2026, 12, 3);

  test('every condition reads as field, operator and value', () {
    final cases = <SmartCondition, String>{
      const GenreCondition('Indie'): 'Genre is Indie',
      const GenreCondition('Jazz', exclude: true): 'Genre is not Jazz',
      const YearCondition(from: 2010, to: 2019): 'Year between 2010–2019',
      const YearCondition(from: 1999, to: 1999): 'Year between 1999',
      const PlayCountCondition(CountComparison.fewerThan, 5):
          'Plays fewer than 5',
      const PlayCountCondition(CountComparison.moreThan, 10):
          'Plays more than 10',
      const AddedWithinCondition(6, PeriodUnit.months): 'Added within 6 months',
      const AddedWithinCondition(1, PeriodUnit.weeks): 'Added within 1 week',
      const AddedWithinCondition(3, PeriodUnit.days): 'Added within 3 days',
      const LikedCondition(): 'Liked is Yes',
      const LikedCondition(liked: false): 'Liked is No',
    };
    cases.forEach((condition, text) {
      expect(smartRuleLabel(condition, l10n), text, reason: '$condition');
      final operator = smartOperatorOf(condition);
      expect(
        smartOperatorsOf(smartFieldOf(condition)),
        contains(operator),
        reason: '$condition',
      );
    });
  });

  test('changing the operator keeps the value; one the field does not '
      'offer changes nothing', () {
    expect(
      smartWithOperator(const GenreCondition('Folk'), SmartOperator.isNot),
      const GenreCondition('Folk', exclude: true),
    );
    expect(
      smartWithOperator(
        const GenreCondition('Folk', exclude: true),
        SmartOperator.isEqual,
      ),
      const GenreCondition('Folk'),
    );
    expect(
      smartWithOperator(
        const PlayCountCondition(CountComparison.fewerThan, 7),
        SmartOperator.moreThan,
      ),
      const PlayCountCondition(CountComparison.moreThan, 7),
    );
    expect(
      smartWithOperator(const LikedCondition(), SmartOperator.isNot),
      const LikedCondition(),
    );
  });

  test('a new rule\'s defaults; Genre only with genres in the library', () {
    expect(
      smartDefaultFor(SmartField.genre, genres: ['Indie', 'Jazz'], now: now),
      const GenreCondition('Indie'),
    );
    expect(
      smartDefaultFor(SmartField.year, genres: const [], now: now),
      const YearCondition(from: 2020, to: 2029),
    );
    expect(
      smartDefaultFor(SmartField.plays, genres: const [], now: now),
      const PlayCountCondition(CountComparison.fewerThan, 5),
    );
    expect(
      smartDefaultFor(SmartField.added, genres: const [], now: now),
      const AddedWithinCondition(6, PeriodUnit.months),
    );
    expect(
      smartDefaultFor(SmartField.liked, genres: const [], now: now),
      const LikedCondition(),
    );
    expect(smartFieldsOffered(hasGenres: true), SmartField.values);
    expect(
      smartFieldsOffered(hasGenres: false),
      isNot(contains(SmartField.genre)),
    );
  });

  test('the draft: add, replace, remove, match, limit, sort, and its rule', () {
    var draft = SmartDraft();
    expect(draft.match, SmartMatch.all);
    expect(draft.limit, isNull);
    expect(draft.sort, SmartSort.newestFirst);
    draft = draft
        .adding(const LikedCondition())
        .adding(const GenreCondition('Indie'))
        .replacing(0, const LikedCondition(liked: false))
        .withMatch(SmartMatch.any)
        .withLimit(50)
        .withSort(SmartSort.random);
    expect(draft.conditions, const [
      LikedCondition(liked: false),
      GenreCondition('Indie'),
    ]);
    expect(draft.removing(0).conditions, const [GenreCondition('Indie')]);
    expect(draft.withLimit(null).limit, isNull);
    final rule = draft.ruleFor(9);
    expect(
      rule,
      SmartPlaylistRule(
        playlistId: 9,
        match: SmartMatch.any,
        conditions: const [
          LikedCondition(liked: false),
          GenreCondition('Indie'),
        ],
        limit: 50,
        sort: SmartSort.random,
      ),
    );
    expect(SmartDraft.of(rule), draft);
    expect(SmartDraft.of(rule).hashCode, draft.hashCode);
    expect(
      () => draft.conditions.add(const LikedCondition()),
      throwsUnsupportedError,
    );
  });

  test('limit and sort labels', () {
    expect(smartLimitLabel(null, l10n), 'No limit');
    expect(smartLimitLabel(50, l10n), 'Up to 50 songs');
    expect(smartLimitLabel(1, l10n), 'Up to 1 song');
    expect(
      [for (final s in SmartSort.values) smartSortLabel(s, l10n)],
      [
        'Newest first',
        'Oldest first',
        'Title',
        'Artist',
        'Most played',
        'Least played',
        'Random',
      ],
    );
    expect(smartLimitChoices.first, isNull);
    expect(l10n.smartMatchCount(0), 'No songs match');
    expect(l10n.smartMatchCount(1), '1 song matches');
    expect(l10n.smartMatchCount(38), '38 songs match');
  });

  test('the Year and Plays sheets\' numbers', () {
    expect(
      smartYearsFrom('2010', ' 2019 '),
      const YearCondition(from: 2010, to: 2019),
    );
    expect(
      smartYearsFrom('1999', '1999'),
      const YearCondition(from: 1999, to: 1999),
    );
    for (final (a, b) in [
      ('2019', '2010'),
      ('', '2010'),
      ('0', '5'),
      ('1', '10000'),
      ('x', '1'),
    ]) {
      expect(smartYearsFrom(a, b), isNull, reason: '$a–$b');
    }
    expect(smartPlaysFrom('0'), 0);
    expect(smartPlaysFrom(' 12 '), 12);
    expect(smartPlaysFrom('99999'), 99999);
    for (final text in ['', '-1', '100000', '1.5', 'lots']) {
      expect(smartPlaysFrom(text), isNull, reason: text);
    }
  });
}
