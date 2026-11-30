/// A search the person ran, listed under "Recent searches" (S-11) with a
/// remove button.
final class RecentSearch {
  const RecentSearch({required this.query, required this.searchedAt})
    : assert(query != '');

  final String query;
  final DateTime searchedAt;

  @override
  bool operator ==(Object other) =>
      other is RecentSearch &&
      other.query == query &&
      other.searchedAt == searchedAt;

  @override
  int get hashCode => Object.hash(query, searchedAt);

  @override
  String toString() => 'RecentSearch("$query")';
}
