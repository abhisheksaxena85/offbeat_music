import '../../../../l10n/app_localizations.dart';
import '../../../playlists/domain/smart_playlist_rule.dart';

// The Smart playlist screen's rules, without a widget (S-52; WI-047): the
// rules being edited ([SmartDraft]), what each part of a rule row says and
// offers, and the defaults a new rule starts with. `smart_playlist_page.dart`
// wires it; `studio/studio_smart_playlist_view.dart` draws it.

/// The first part of a rule row: what the rule looks at.
enum SmartField { genre, year, plays, added, liked }

/// The second part of a rule row.
enum SmartOperator { isEqual, isNot, between, fewerThan, moreThan, within }

/// The field [condition] looks at.
SmartField smartFieldOf(SmartCondition condition) => switch (condition) {
  GenreCondition() => SmartField.genre,
  YearCondition() => SmartField.year,
  PlayCountCondition() => SmartField.plays,
  AddedWithinCondition() => SmartField.added,
  LikedCondition() => SmartField.liked,
};

/// The operators [field] offers, the first its default. "Liked" reads "is
/// Yes / No", so its one operator is "is".
List<SmartOperator> smartOperatorsOf(SmartField field) => switch (field) {
  SmartField.genre => const [SmartOperator.isEqual, SmartOperator.isNot],
  SmartField.year => const [SmartOperator.between],
  SmartField.plays => const [SmartOperator.fewerThan, SmartOperator.moreThan],
  SmartField.added => const [SmartOperator.within],
  SmartField.liked => const [SmartOperator.isEqual],
};

/// The operator [condition] uses.
SmartOperator smartOperatorOf(SmartCondition condition) => switch (condition) {
  GenreCondition(exclude: false) => SmartOperator.isEqual,
  GenreCondition(exclude: true) => SmartOperator.isNot,
  YearCondition() => SmartOperator.between,
  PlayCountCondition(comparison: CountComparison.fewerThan) =>
    SmartOperator.fewerThan,
  PlayCountCondition(comparison: CountComparison.moreThan) =>
    SmartOperator.moreThan,
  AddedWithinCondition() => SmartOperator.within,
  LikedCondition() => SmartOperator.isEqual,
};

/// [condition] with [operator] (one [smartOperatorsOf] its field offers;
/// any other leaves it as it is).
SmartCondition smartWithOperator(
  SmartCondition condition,
  SmartOperator operator,
) => switch ((condition, operator)) {
  (GenreCondition(:final genre), SmartOperator.isEqual) => GenreCondition(
    genre,
  ),
  (GenreCondition(:final genre), SmartOperator.isNot) => GenreCondition(
    genre,
    exclude: true,
  ),
  (PlayCountCondition(:final count), SmartOperator.fewerThan) =>
    PlayCountCondition(CountComparison.fewerThan, count),
  (PlayCountCondition(:final count), SmartOperator.moreThan) =>
    PlayCountCondition(CountComparison.moreThan, count),
  _ => condition,
};

/// What a new rule on [field] starts as: the library's biggest genre
/// ([genres], most songs first; Genre is not offered without one), this
/// decade (from [now]), fewer than 5 plays, added within 6 months, liked.
SmartCondition smartDefaultFor(
  SmartField field, {
  required List<String> genres,
  required DateTime now,
}) => switch (field) {
  SmartField.genre => GenreCondition(genres.first),
  SmartField.year => YearCondition(
    from: now.year - now.year % 10,
    to: now.year - now.year % 10 + 9,
  ),
  SmartField.plays => const PlayCountCondition(CountComparison.fewerThan, 5),
  SmartField.added => const AddedWithinCondition(6, PeriodUnit.months),
  SmartField.liked => const LikedCondition(),
};

/// The fields "Add a rule" and a rule's first part offer: Genre only when
/// the library has genres.
List<SmartField> smartFieldsOffered({required bool hasGenres}) => [
  for (final field in SmartField.values)
    if (field != SmartField.genre || hasGenres) field,
];

/// The periods "Added within" offers (plus the rule's own, if another).
const List<(int, PeriodUnit)> smartAddedChoices = [
  (1, PeriodUnit.weeks),
  (2, PeriodUnit.weeks),
  (1, PeriodUnit.months),
  (3, PeriodUnit.months),
  (6, PeriodUnit.months),
  (12, PeriodUnit.months),
];

/// The limits offered, null for "No limit" (plus the rule's own, if
/// another).
const List<int?> smartLimitChoices = [null, 25, 50, 100, 250, 500];

/// The largest play count a rule takes.
const int smartMaxPlays = 99999;

/// The rules being edited on S-52: how they combine, the rules in order,
/// the limit and the sort. The name is the page's text field.
final class SmartDraft {
  SmartDraft({
    this.match = SmartMatch.all,
    List<SmartCondition> conditions = const [],
    this.limit,
    this.sort = SmartSort.newestFirst,
  }) : conditions = List.unmodifiable(conditions);

  /// The draft of a stored [rule].
  factory SmartDraft.of(SmartPlaylistRule rule) => SmartDraft(
    match: rule.match,
    conditions: rule.conditions,
    limit: rule.limit,
    sort: rule.sort,
  );

  final SmartMatch match;
  final List<SmartCondition> conditions;
  final int? limit;
  final SmartSort sort;

  /// The rule of the playlist [playlistId] (0 for one not made yet: only
  /// the random order reads it).
  SmartPlaylistRule ruleFor(int playlistId) => SmartPlaylistRule(
    playlistId: playlistId,
    match: match,
    conditions: conditions,
    limit: limit,
    sort: sort,
  );

  SmartDraft _copy({
    SmartMatch? match,
    List<SmartCondition>? conditions,
    int? Function()? limit,
    SmartSort? sort,
  }) => SmartDraft(
    match: match ?? this.match,
    conditions: conditions ?? this.conditions,
    limit: limit == null ? this.limit : limit(),
    sort: sort ?? this.sort,
  );

  SmartDraft withMatch(SmartMatch match) => _copy(match: match);

  /// [condition] added at the end.
  SmartDraft adding(SmartCondition condition) =>
      _copy(conditions: [...conditions, condition]);

  /// The rule at [index] replaced by [condition].
  SmartDraft replacing(int index, SmartCondition condition) =>
      _copy(conditions: [...conditions]..[index] = condition);

  /// The rule at [index] taken out.
  SmartDraft removing(int index) =>
      _copy(conditions: [...conditions]..removeAt(index));

  /// [limit] null: no limit.
  SmartDraft withLimit(int? limit) => _copy(limit: () => limit);

  SmartDraft withSort(SmartSort sort) => _copy(sort: sort);

  @override
  bool operator ==(Object other) =>
      other is SmartDraft &&
      other.match == match &&
      other.limit == limit &&
      other.sort == sort &&
      other.conditions.length == conditions.length &&
      [
        for (var i = 0; i < conditions.length; i++)
          other.conditions[i] == conditions[i],
      ].every((same) => same);

  @override
  int get hashCode =>
      Object.hash(match, Object.hashAll(conditions), limit, sort);
}

/// A rule's first part ("Genre").
String smartFieldLabel(SmartField field, AppLocalizations l10n) =>
    switch (field) {
      SmartField.genre => l10n.smartFieldGenre,
      SmartField.year => l10n.smartFieldYear,
      SmartField.plays => l10n.smartFieldPlays,
      SmartField.added => l10n.smartFieldAdded,
      SmartField.liked => l10n.smartFieldLiked,
    };

/// A rule's second part ("is").
String smartOperatorLabel(SmartOperator operator, AppLocalizations l10n) =>
    switch (operator) {
      SmartOperator.isEqual => l10n.smartOperatorIs,
      SmartOperator.isNot => l10n.smartOperatorIsNot,
      SmartOperator.between => l10n.smartOperatorBetween,
      SmartOperator.fewerThan => l10n.smartOperatorFewerThan,
      SmartOperator.moreThan => l10n.smartOperatorMoreThan,
      SmartOperator.within => l10n.smartOperatorWithin,
    };

/// "6 months", "2 weeks", "1 day".
String smartPeriodLabel(int amount, PeriodUnit unit, AppLocalizations l10n) =>
    switch (unit) {
      PeriodUnit.days => l10n.smartDays(amount),
      PeriodUnit.weeks => l10n.smartWeeks(amount),
      PeriodUnit.months => l10n.smartMonths(amount),
    };

/// A rule's third part ("Indie", "2010–2019", "5", "6 months", "Yes").
String smartValueLabel(SmartCondition condition, AppLocalizations l10n) =>
    switch (condition) {
      GenreCondition(:final genre) => genre,
      YearCondition(:final from, :final to) =>
        from == to ? '$from' : l10n.smartYearRange('$from', '$to'),
      PlayCountCondition(:final count) => '$count',
      AddedWithinCondition(:final amount, :final unit) => smartPeriodLabel(
        amount,
        unit,
        l10n,
      ),
      LikedCondition(:final liked) =>
        liked ? l10n.smartLikedYes : l10n.smartLikedNo,
    };

/// "Up to 50 songs", "No limit".
String smartLimitLabel(int? limit, AppLocalizations l10n) =>
    limit == null ? l10n.smartNoLimit : l10n.smartLimit(limit);

/// "Newest first" and the other orders.
String smartSortLabel(SmartSort sort, AppLocalizations l10n) => switch (sort) {
  SmartSort.newestFirst => l10n.smartSortNewestFirst,
  SmartSort.oldestFirst => l10n.smartSortOldestFirst,
  SmartSort.title => l10n.smartSortTitle,
  SmartSort.artist => l10n.smartSortArtist,
  SmartSort.mostPlayed => l10n.smartSortMostPlayed,
  SmartSort.leastPlayed => l10n.smartSortLeastPlayed,
  SmartSort.random => l10n.smartSortRandom,
};

/// A rule read as one line ("Genre is Indie"), for screen readers.
String smartRuleLabel(SmartCondition condition, AppLocalizations l10n) =>
    l10n.smartRule(
      smartFieldLabel(smartFieldOf(condition), l10n),
      smartOperatorLabel(smartOperatorOf(condition), l10n),
      smartValueLabel(condition, l10n),
    );

/// The years typed in the Year sheet as a rule, or null when they are not
/// whole years from 1 to 9999 with the first not after the second.
YearCondition? smartYearsFrom(String from, String to) {
  final a = int.tryParse(from.trim());
  final b = int.tryParse(to.trim());
  if (a == null || b == null) return null;
  if (a < 1 || b > 9999 || a > b) return null;
  return YearCondition(from: a, to: b);
}

/// The count typed in the Plays sheet, or null when it is not a whole
/// number from 0 to [smartMaxPlays].
int? smartPlaysFrom(String text) {
  final count = int.tryParse(text.trim());
  if (count == null || count < 0 || count > smartMaxPlays) return null;
  return count;
}
