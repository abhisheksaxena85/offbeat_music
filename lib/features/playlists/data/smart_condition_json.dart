import '../domain/smart_playlist_rule.dart';

/// [conditions] as the JSON array stored in
/// `smart_playlist_rules.conditions_json` (see [decodeSmartConditions]).
List<Map<String, Object>> encodeSmartConditions(
  List<SmartCondition> conditions,
) => [for (final condition in conditions) _encode(condition)];

/// The conditions stored by [encodeSmartConditions].
///
/// Throws [FormatException] for an unknown condition type or missing or
/// mistyped fields.
List<SmartCondition> decodeSmartConditions(Object? json) {
  if (json is! List) {
    throw FormatException('Smart conditions must be a JSON array', json);
  }
  return [for (final item in json) _decode(item)];
}

Map<String, Object> _encode(SmartCondition condition) => switch (condition) {
  GenreCondition(:final genre, :final exclude) => {
    'type': 'genre',
    'genre': genre,
    'exclude': exclude,
  },
  YearCondition(:final from, :final to) => {
    'type': 'year',
    'from': from,
    'to': to,
  },
  PlayCountCondition(:final comparison, :final count) => {
    'type': 'plays',
    'comparison': comparison.name,
    'count': count,
  },
  AddedWithinCondition(:final amount, :final unit) => {
    'type': 'addedWithin',
    'amount': amount,
    'unit': unit.name,
  },
  LikedCondition(:final liked) => {'type': 'liked', 'liked': liked},
};

SmartCondition _decode(Object? item) => switch (item) {
  {'type': 'genre', 'genre': final String genre, 'exclude': final bool exclude}
      when genre.isNotEmpty =>
    GenreCondition(genre, exclude: exclude),
  {'type': 'year', 'from': final int from, 'to': final int to}
      when from <= to =>
    YearCondition(from: from, to: to),
  {
    'type': 'plays',
    'comparison': final String comparison,
    'count': final int count,
  }
      when count >= 0 =>
    PlayCountCondition(_byName(CountComparison.values, comparison), count),
  {'type': 'addedWithin', 'amount': final int amount, 'unit': final String unit}
      when amount > 0 =>
    AddedWithinCondition(amount, _byName(PeriodUnit.values, unit)),
  {'type': 'liked', 'liked': final bool liked} => LikedCondition(liked: liked),
  _ => throw FormatException('Not a smart playlist condition', item),
};

T _byName<T extends Enum>(List<T> values, String name) {
  for (final value in values) {
    if (value.name == name) return value;
  }
  throw FormatException('Unknown value', name);
}
