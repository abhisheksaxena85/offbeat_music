import '../../domain/artist.dart';
import '../../domain/media_id.dart';
import '../../domain/track.dart';

// Studio's "Fans also like" on the Artist (S-22 `B-S22-Artist`; WI-034):
// with no service to ask, the artists who share genres with this one in
// the library. Pure Dart.

/// How many similar artists the Artist shows.
const int similarArtistLimit = 10;

/// The genres of [tracks] (exact tags, blanks left out), the most tracks
/// first, then A to Z; each with its number of tracks.
List<(String, int)> genresOf(List<Track> tracks) {
  final counts = <String, int>{};
  for (final track in tracks) {
    final genre = track.genre?.trim();
    if (genre == null || genre.isEmpty) continue;
    counts[genre] = (counts[genre] ?? 0) + 1;
  }
  final genres = [for (final e in counts.entries) (e.key, e.value)]
    ..sort((a, b) {
      final byCount = b.$2.compareTo(a.$2);
      return byCount != 0 ? byCount : a.$1.compareTo(b.$1);
    });
  return genres;
}

/// The artists like [artistId]: every other artist in [artistsByGenre]
/// (each genre of [genres] with its artists, most tracks in it first),
/// scored by the share of this artist's tracks in the genres they share
/// (the sum of those genres' counts), highest first; ties keep the order
/// they were first met in (the artist's main genre first, then that
/// genre's busiest artists). At most [limit].
List<Artist> similarArtists(
  MediaId artistId,
  List<(String, int)> genres,
  Map<String, List<Artist>> artistsByGenre, {
  int limit = similarArtistLimit,
}) {
  final scores = <MediaId, int>{};
  final found = <MediaId, Artist>{};
  for (final (genre, count) in genres) {
    for (final other in artistsByGenre[genre] ?? const <Artist>[]) {
      if (other.id == artistId) continue;
      found.putIfAbsent(other.id, () => other);
      scores[other.id] = (scores[other.id] ?? 0) + count;
    }
  }
  final order = found.keys.toList();
  final ranked = [...order]
    ..sort((a, b) {
      final byScore = scores[b]!.compareTo(scores[a]!);
      return byScore != 0 ? byScore : order.indexOf(a) - order.indexOf(b);
    });
  return [for (final id in ranked.take(limit)) found[id]!];
}
