import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../app/routes/route_table.dart';
import '../../../../design/accent/accent_palette.dart';
import '../../../history/domain/play_source.dart';
import '../../../home/presentation/shared/home_moods.dart';
import '../../../player/data/accent_providers.dart';
import '../../../settings/data/settings_providers.dart';
import '../../../settings/domain/settings_values.dart';
import '../../data/library_providers.dart';
import '../../domain/album.dart';
import '../../domain/artist.dart';
import '../../domain/genre.dart';
import '../../domain/media_id.dart';
import '../../domain/track.dart';
import 'collection_player.dart';

part 'genre_controller.g.dart';

// Genre and mood (S-23, Studio only; WI-045). The route's `genre` is a
// genre tag ("Jazz") or a mood (`mood:unwind`, ShellScreens.moodGenreId:
// Studio Home's chips). A mood is shown as the library's genres that fit it
// (`genresForMood`, WI-031's table), together. Everything comes from local
// tags and plays (WI-023's queries): the design's editorial playlists are
// left out (ADR-008).

/// Popular songs shown with no chip on, and under the Popular chip.
const int genrePopularLimit = 5;
const int genrePopularMore = 20;

/// Albums in "New albums" (newest added first).
const int genreAlbumsLimit = 20;

/// What a genre route opens.
sealed class GenreSubject {
  const GenreSubject();
}

/// One genre tag, exactly as tagged.
final class GenreTagSubject extends GenreSubject {
  const GenreTagSubject(this.name);

  final String name;

  @override
  bool operator ==(Object other) =>
      other is GenreTagSubject && other.name == name;

  @override
  int get hashCode => name.hashCode;
}

/// A mood of Studio Home: the genres that fit it.
final class GenreMoodSubject extends GenreSubject {
  const GenreMoodSubject(this.mood);

  final HomeMood mood;

  @override
  bool operator ==(Object other) =>
      other is GenreMoodSubject && other.mood == mood;

  @override
  int get hashCode => mood.hashCode;
}

/// The subject of the route's [genreId]: `mood:<mood>` is a mood (null for
/// a mood that does not exist), anything else not blank a genre tag.
GenreSubject? genreSubjectOf(String genreId) {
  final moodPrefix = ShellScreens.moodGenreId('');
  if (genreId.startsWith(moodPrefix)) {
    final name = genreId.substring(moodPrefix.length);
    for (final mood in HomeMood.values) {
      if (mood.name == name) return GenreMoodSubject(mood);
    }
    return null;
  }
  return genreId.trim().isEmpty ? null : GenreTagSubject(genreId);
}

/// The chips under the title (the design's "Playlists" chip is left out
/// with the editorial playlists, ADR-008). None on shows the page as
/// drawn: new albums, then the top [genrePopularLimit] popular songs.
enum GenreFilter { newAlbums, popular, artists }

/// What the Genre screen shows.
final class GenreContent {
  const GenreContent({
    required this.subject,
    required this.genres,
    required this.songCount,
    required this.albums,
    required this.popular,
    required this.artists,
  });

  final GenreSubject subject;

  /// The genre tags shown: the one genre, or the mood's (may be empty).
  final GenreGroup genres;

  /// Songs tagged one of [genres].
  final int songCount;

  /// Up to [genreAlbumsLimit] albums, the one with a song added last first.
  final List<Album> albums;

  /// The [genrePopularMore] most played songs.
  final List<Track> popular;

  /// Every artist with such a song, most songs first.
  final List<Artist> artists;

  bool get isEmpty => albums.isEmpty && popular.isEmpty && artists.isEmpty;

  @override
  bool operator ==(Object other) =>
      other is GenreContent &&
      other.subject == subject &&
      other.genres == genres &&
      other.songCount == songCount &&
      _same(other.albums, albums) &&
      _same(other.popular, popular) &&
      _same(other.artists, artists);

  @override
  int get hashCode => Object.hash(
    subject,
    genres,
    songCount,
    Object.hashAll(albums),
    Object.hashAll(popular),
    Object.hashAll(artists),
  );

  static bool _same<T>(List<T> a, List<T> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// The genre or mood [genreId] (as the route carries it), null when it is
/// not in the library (a genre no song is tagged with any more, or an
/// unknown mood). A mood whose genres the library lacks is shown empty.
@riverpod
class GenreController extends _$GenreController {
  @override
  Future<GenreContent?> build(String genreId) async {
    final subject = genreSubjectOf(genreId);
    if (subject == null) return null;
    final library = await ref.watch(libraryGenresProvider.future);
    final List<Genre> genres = switch (subject) {
      GenreTagSubject(:final name) => [
        for (final genre in library)
          if (genre.name == name && genre.trackCount > 0) genre,
      ],
      GenreMoodSubject(:final mood) => [
        for (final genre in library)
          if (genre.trackCount > 0 && genreFitsMood(genre.name, mood)) genre,
      ],
    };
    if (subject is GenreTagSubject && genres.isEmpty) return null;
    final group = GenreGroup([for (final genre in genres) genre.name]);
    // All watched before the next await: a change to any rebuilds.
    final albums = ref.watch(
      genreGroupNewAlbumsProvider(group, limit: genreAlbumsLimit).future,
    );
    final popular = ref.watch(
      genreGroupPopularTracksProvider(group, limit: genrePopularMore).future,
    );
    final artists = ref.watch(genreGroupArtistsProvider(group).future);
    await Future.wait([albums, popular, artists]);
    return GenreContent(
      subject: subject,
      genres: group,
      songCount: genres.fold(0, (sum, genre) => sum + genre.trackCount),
      albums: await albums,
      popular: await popular,
      artists: await artists,
    );
  }

  /// Plays the popular songs from [track] (as the Artist's popular songs),
  /// keeping the shuffle setting. The queue has no collection source.
  Future<void> playPopular(Track track) => ref
      .read(collectionPlayerProvider)
      .playFrom(state.value?.popular ?? const [], track, PlaySource.other);
}

/// The genre's colour (S-23 "header with genre colour"): the palette of
/// [albumId]'s artwork (the genre's newest album), computed and cached as
/// the playing track's (WI-016). Null when the album has no artwork or grey
/// artwork, or when "One fixed colour" is chosen (S-61): the page then
/// keeps the app's glow.
@riverpod
Future<AccentPalette?> genreGlow(Ref ref, MediaId albumId) async {
  if (ref.watch(accentSourceSettingProvider) == AccentSource.fixed) {
    return null;
  }
  final engine = ref.watch(accentEngineProvider);
  final AccentPalette palette;
  // The same key as the album's queue items (`OffbeatMediaItems`), so a
  // palette computed for one serves the other.
  if (engine.isCached(albumId.value)) {
    palette = await engine.paletteFor(albumId.value, null);
  } else {
    final file = await ref.watch(albumArtworkFinderProvider)(albumId);
    if (file == null) return null;
    final bytes = await ref.watch(artworkReaderProvider)(file.uri);
    if (bytes == null || bytes.isEmpty) return null;
    palette = await engine.paletteFor(albumId.value, bytes);
  }
  return palette == AccentPalette.fallback ? null : palette;
}
