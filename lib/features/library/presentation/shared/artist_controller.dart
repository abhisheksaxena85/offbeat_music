import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../history/domain/play_source.dart';
import '../../../player/data/queue_providers.dart';
import '../../data/library_providers.dart';
import '../../domain/album.dart';
import '../../domain/artist.dart';
import '../../domain/media_id.dart';
import '../../domain/pin.dart';
import '../../domain/track.dart';
import 'collection_player.dart';
import 'library_controller.dart';
import 'similar_artists.dart';

part 'artist_controller.g.dart';

// The shared Artist controller (S-22; WI-034): Simple's Artist and
// Studio's show the same artist, popular songs and albums from this
// controller; Studio adds Follow (= pin, WI-023) and "Fans also like"
// (artists sharing genres). Only their layouts differ (ADR-001). All lists
// are WI-023's watched queries, so the screen follows plays and rescans.

/// How many popular songs the Artist lists (most played first, WI-023).
const int artistPopularLimit = 5;

/// What the Artist screen shows.
final class ArtistContent {
  const ArtistContent({
    required this.artist,
    required this.tracks,
    required this.popular,
    required this.albums,
  });

  final Artist artist;

  /// Every song by the artist, by album, disc and track number: what Play
  /// and Shuffle play.
  final List<Track> tracks;

  /// The [artistPopularLimit] most played songs.
  final List<Track> popular;

  /// Every album with a song by the artist, newest year first.
  final List<Album> albums;

  @override
  bool operator ==(Object other) =>
      other is ArtistContent &&
      other.artist == artist &&
      _same(other.tracks, tracks) &&
      _same(other.popular, popular) &&
      _same(other.albums, albums);

  @override
  int get hashCode => Object.hash(
    artist,
    Object.hashAll(tracks),
    Object.hashAll(popular),
    Object.hashAll(albums),
  );

  static bool _same<T>(List<T> a, List<T> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// The artist [artistId] with its songs, popular songs and albums; null
/// when the artist is not in the library. Play, Shuffle and a popular song
/// start a queue with the artist as its source (WI-055).
@riverpod
class ArtistController extends _$ArtistController {
  @override
  Future<ArtistContent?> build(MediaId artistId) async {
    // All watched before the first await: a change to any rebuilds.
    final artist = ref.watch(artistProvider(artistId).future);
    final tracks = ref.watch(artistTracksProvider(artistId).future);
    final popular = ref.watch(
      artistPopularTracksProvider(artistId, limit: artistPopularLimit).future,
    );
    final albums = ref.watch(artistAlbumsProvider(artistId).future);
    await Future.wait([artist, tracks, popular, albums]);
    final found = await artist;
    if (found == null) return null;
    return ArtistContent(
      artist: found,
      tracks: await tracks,
      popular: await popular,
      albums: await albums,
    );
  }

  PlaySource get _source => ArtistPlaySource(artistId);

  ArtistContent? get _content => state.value;

  /// Plays every song by the artist, in album order (shuffle off).
  Future<void> play() => ref
      .read(collectionPlayerProvider)
      .play(_content?.tracks ?? const [], _source);

  /// Plays every song by the artist shuffled (shuffle on).
  Future<void> shuffle() => ref
      .read(collectionPlayerProvider)
      .shuffle(_content?.tracks ?? const [], _source);

  /// Plays the popular songs from [track], keeping the shuffle setting.
  Future<void> playPopular(Track track) => ref
      .read(collectionPlayerProvider)
      .playFrom(_content?.popular ?? const [], track, _source);

  /// Studio's Follow: pins the artist to the Library's Pinned row, or
  /// unpins it (WI-023's pins); returns whether it is followed now. Read
  /// the state from `isPinnedProvider(ArtistPin(artistId))`.
  Future<bool> toggleFollow() => ref
      .read(libraryControllerProvider.notifier)
      .togglePin(ArtistPin(artistId));

  /// "More options" (WI-039): puts every song by the artist right after
  /// the current song, in album order (starts them when nothing is
  /// queued).
  Future<void> playNext() async {
    final tracks = _content?.tracks ?? const <Track>[];
    if (tracks.isEmpty) return;
    await ref.read(queueControlsProvider).playNext(tracks);
  }

  /// "More options": puts every song by the artist at the end of the queue.
  Future<void> addToQueue() async {
    final tracks = _content?.tracks ?? const <Track>[];
    if (tracks.isEmpty) return;
    await ref.read(queueControlsProvider).addToQueue(tracks);
  }
}

/// One of "Fans also like": an artist and its newest album (its card's
/// picture), if any.
final class SimilarArtist {
  const SimilarArtist(this.artist, this.newestAlbumId);

  final Artist artist;
  final MediaId? newestAlbumId;

  @override
  bool operator ==(Object other) =>
      other is SimilarArtist &&
      other.artist == artist &&
      other.newestAlbumId == newestAlbumId;

  @override
  int get hashCode => Object.hash(artist, newestAlbumId);
}

/// Studio's "Fans also like" for [artistId] ([similarArtists]: the artists
/// sharing its genres), each with its newest album.
@riverpod
Future<List<SimilarArtist>> similarArtistsOf(Ref ref, MediaId artistId) async {
  final genres = genresOf(
    await ref.watch(artistTracksProvider(artistId).future),
  );
  final byGenre = <String, List<Artist>>{};
  final lists = [
    for (final (genre, _) in genres)
      ref.watch(genreArtistsProvider(genre).future),
  ];
  for (final (i, list) in lists.indexed) {
    byGenre[genres[i].$1] = await list;
  }
  final similar = similarArtists(artistId, genres, byGenre);
  final albums = [
    for (final other in similar)
      ref.watch(artistAlbumsProvider(other.id).future),
  ];
  return [
    for (final (i, other) in similar.indexed)
      SimilarArtist(other, switch (await albums[i]) {
        [final newest, ...] => newest.id,
        _ => null,
      }),
  ];
}
