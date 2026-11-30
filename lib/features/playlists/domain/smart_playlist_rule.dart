/// Whether a track must match every condition or at least one (S-52
/// "Include songs that match All / Any").
enum SmartMatch { all, any }

/// Order of a smart playlist's tracks (S-52, e.g. "Newest first").
enum SmartSort {
  /// Date added, newest first.
  newestFirst,

  /// Date added, oldest first.
  oldestFirst,
  title,
  artist,
  mostPlayed,
  leastPlayed,
  random,
}

/// Comparison for counts (S-52 "Plays fewer than 5").
enum CountComparison { fewerThan, moreThan }

/// Calendar unit for "Added within 6 months".
enum PeriodUnit { days, weeks, months }

/// One condition of a smart playlist (S-52; WI-047 turns them into SQL).
sealed class SmartCondition {
  const SmartCondition();
}

/// Genre is (or, with [exclude], is not) [genre].
final class GenreCondition extends SmartCondition {
  const GenreCondition(this.genre, {this.exclude = false})
    : assert(genre != '');

  final String genre;
  final bool exclude;

  @override
  bool operator ==(Object other) =>
      other is GenreCondition &&
      other.genre == genre &&
      other.exclude == exclude;

  @override
  int get hashCode => Object.hash(GenreCondition, genre, exclude);

  @override
  String toString() => 'Genre ${exclude ? 'is not' : 'is'} "$genre"';
}

/// Year between [from] and [to], both included.
final class YearCondition extends SmartCondition {
  const YearCondition({required this.from, required this.to})
    : assert(from <= to);

  final int from;
  final int to;

  @override
  bool operator ==(Object other) =>
      other is YearCondition && other.from == from && other.to == to;

  @override
  int get hashCode => Object.hash(YearCondition, from, to);

  @override
  String toString() => 'Year $from–$to';
}

/// Play count compared with [count].
final class PlayCountCondition extends SmartCondition {
  const PlayCountCondition(this.comparison, this.count) : assert(count >= 0);

  final CountComparison comparison;
  final int count;

  @override
  bool operator ==(Object other) =>
      other is PlayCountCondition &&
      other.comparison == comparison &&
      other.count == count;

  @override
  int get hashCode => Object.hash(PlayCountCondition, comparison, count);

  @override
  String toString() => 'Plays ${comparison.name} $count';
}

/// Added to the library within the last [amount] [unit]s.
final class AddedWithinCondition extends SmartCondition {
  const AddedWithinCondition(this.amount, this.unit) : assert(amount > 0);

  final int amount;
  final PeriodUnit unit;

  @override
  bool operator ==(Object other) =>
      other is AddedWithinCondition &&
      other.amount == amount &&
      other.unit == unit;

  @override
  int get hashCode => Object.hash(AddedWithinCondition, amount, unit);

  @override
  String toString() => 'Added within $amount ${unit.name}';
}

/// Track is liked ([liked] true) or not liked.
final class LikedCondition extends SmartCondition {
  const LikedCondition({this.liked = true});

  final bool liked;

  @override
  bool operator ==(Object other) =>
      other is LikedCondition && other.liked == liked;

  @override
  int get hashCode => Object.hash(LikedCondition, liked);

  @override
  String toString() => liked ? 'Liked' : 'Not liked';
}

/// The rules of one smart playlist (S-52): how conditions combine, the
/// conditions in the order shown, an optional song limit and the sort.
final class SmartPlaylistRule {
  /// Throws [ArgumentError] when [limit] is not positive.
  SmartPlaylistRule({
    required this.playlistId,
    required List<SmartCondition> conditions,
    this.match = SmartMatch.all,
    this.limit,
    this.sort = SmartSort.newestFirst,
  }) : conditions = List.unmodifiable(conditions) {
    if (limit case final limit? when limit <= 0) {
      throw ArgumentError.value(limit, 'limit', 'Must be positive');
    }
  }

  final int playlistId;
  final SmartMatch match;

  /// Unmodifiable; an empty list matches every track.
  final List<SmartCondition> conditions;

  /// "Up to N songs"; null means no limit.
  final int? limit;
  final SmartSort sort;

  @override
  bool operator ==(Object other) =>
      other is SmartPlaylistRule &&
      other.playlistId == playlistId &&
      other.match == match &&
      _listEquals(other.conditions, conditions) &&
      other.limit == limit &&
      other.sort == sort;

  @override
  int get hashCode =>
      Object.hash(playlistId, match, Object.hashAll(conditions), limit, sort);

  @override
  String toString() =>
      'SmartPlaylistRule($playlistId, ${match.name}: $conditions)';
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
