import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/album.dart';
import '../domain/artist.dart';
import '../domain/collection_queries.dart';
import '../domain/genre.dart';
import '../domain/library_sort.dart';
import '../domain/media_id.dart';
import '../domain/track.dart';
import 'drift_album_repository.dart';
import 'drift_artist_repository.dart';
import 'library_query_support.dart';

/// [CollectionQueries] on the library and history tables.
class DriftCollectionQueries implements CollectionQueries {
  DriftCollectionQueries(this._db);

  final AppDatabase _db;

  @override
  Stream<Album?> album(MediaId id) =>
      (_db.select(_db.albums)..where((a) => a.id.equals(id.value)))
          .watchSingleOrNull()
          .map((row) => row == null ? null : albumFromRow(row));

  @override
  Stream<List<Track>> albumTracks(MediaId albumId) => _tracksWhere(
    inAlbumSql('t', 'o', '?1'),
    albumId.value,
  ).map((tracks) => sortedTracks(tracks, albumOrder(TextOrder())));

  @override
  Stream<Artist?> artist(MediaId id) =>
      (_db.select(_db.artists)..where((a) => a.id.equals(id.value)))
          .watchSingleOrNull()
          .map((row) => row == null ? null : artistFromRow(row));

  @override
  Stream<List<Album>> artistAlbums(MediaId artistId) => _db
      .customSelect(
        'SELECT a.* FROM albums a WHERE a.id IN '
        '(SELECT ${effectiveAlbumIdSql('t', 'o')} FROM tracks t '
        'LEFT JOIN tag_overrides o ON o.track_id = t.id '
        'WHERE ${byArtistSql('t', 'o', '?1')})',
        variables: [Variable.withString(artistId.value)],
        readsFrom: {_db.albums, _db.tracks, _db.tagOverrides},
      )
      .watch()
      .map((rows) {
        final text = TextOrder();
        return [for (final row in rows) albumFromRow(_db.albums.map(row.data))]
          ..sort(
            (a, b) => thenBy([
              () => largestFirst(a.year, b.year),
              () => text(a.title, b.title),
              () => a.id.value.compareTo(b.id.value),
            ]),
          );
      });

  @override
  Stream<List<Track>> artistPopularTracks(MediaId artistId, {int limit = 5}) {
    checkLimit(limit);
    return _tracksWhere(byArtistSql('t', 'o', '?1'), artistId.value).map((
      tracks,
    ) {
      final text = TextOrder();
      return sortedTracks(
        tracks,
        (a, b) => popularOrder(a, b, text),
        limit: limit,
      );
    });
  }

  @override
  Stream<List<Track>> artistTracks(MediaId artistId) =>
      _tracksWhere(byArtistSql('t', 'o', '?1'), artistId.value).map((tracks) {
        final text = TextOrder();
        final inAlbum = albumOrder(text);
        return sortedTracks(
          tracks,
          (a, b) => thenBy([
            () => text(a.track.album, b.track.album),
            () => a.track.albumId.value.compareTo(b.track.albumId.value),
            () => inAlbum(a, b),
          ]),
        );
      });

  @override
  Stream<List<Track>> genreTracks(String genre) => _tracksWhere(
    't.genre = ?1',
    genre,
  ).map((tracks) => sortedTracks(tracks, artistOrder(TextOrder())));

  @override
  Stream<List<Track>> genrePopularTracks(String genre, {int limit = 5}) =>
      genreGroupPopularTracks(GenreGroup.single(genre), limit: limit);

  @override
  Stream<List<Album>> genreNewAlbums(String genre, {int limit = 10}) =>
      genreGroupNewAlbums(GenreGroup.single(genre), limit: limit);

  @override
  Stream<List<Artist>> genreArtists(String genre) =>
      genreGroupArtists(GenreGroup.single(genre));

  @override
  Stream<List<Track>> genreGroupPopularTracks(
    GenreGroup genres, {
    int limit = 5,
  }) {
    checkLimit(limit);
    if (genres.isEmpty) return Stream.value(const []);
    return watchListedTracks(
      _db,
      where: 'WHERE t.genre IN (${_placeholders(genres)})',
      variables: _genreVariables(genres),
    ).map((tracks) {
      final text = TextOrder();
      return sortedTracks(
        tracks,
        (a, b) => popularOrder(a, b, text),
        limit: limit,
      );
    });
  }

  @override
  Stream<List<Album>> genreGroupNewAlbums(GenreGroup genres, {int limit = 10}) {
    checkLimit(limit);
    if (genres.isEmpty) return Stream.value(const []);
    return _db
        .customSelect(
          'SELECT a.*, MAX(t.date_added) AS newest_added FROM albums a '
          'INNER JOIN (${_effectiveTracksSql()}) t ON t.eff_album_id = a.id '
          'WHERE t.genre IN (${_placeholders(genres)}) '
          'GROUP BY a.id',
          variables: _genreVariables(genres),
          readsFrom: {_db.albums, _db.tracks, _db.tagOverrides},
        )
        .watch()
        .map((rows) {
          final listed = [
            for (final row in rows)
              (
                album: albumFromRow(_db.albums.map(row.data)),
                newestAdded: row.read<DateTime>('newest_added'),
              ),
          ];
          final text = TextOrder();
          listed.sort(
            (a, b) => thenBy([
              () => newestFirst(a.newestAdded, b.newestAdded),
              () => text(a.album.title, b.album.title),
              () => a.album.id.value.compareTo(b.album.id.value),
            ]),
          );
          return [for (final item in listed.take(limit)) item.album];
        });
  }

  @override
  Stream<List<Artist>> genreGroupArtists(GenreGroup genres) {
    if (genres.isEmpty) return Stream.value(const []);
    return _db
        .customSelect(
          'SELECT ar.*, COUNT(*) AS genre_tracks FROM artists ar '
          'INNER JOIN (${_effectiveTracksSql()}) t ON t.eff_artist_id = ar.id '
          'WHERE t.genre IN (${_placeholders(genres)}) '
          'GROUP BY ar.id',
          variables: _genreVariables(genres),
          readsFrom: {_db.artists, _db.tracks, _db.tagOverrides},
        )
        .watch()
        .map((rows) {
          final listed = [
            for (final row in rows)
              (
                artist: artistFromRow(_db.artists.map(row.data)),
                count: row.read<int>('genre_tracks'),
              ),
          ];
          final text = TextOrder();
          listed.sort(
            (a, b) => thenBy([
              () => b.count.compareTo(a.count),
              () => text(a.artist.name, b.artist.name),
              () => a.artist.id.value.compareTo(b.artist.id.value),
            ]),
          );
          return [for (final item in listed) item.artist];
        });
  }

  // `?1, ?2, …`: one numbered variable per genre of the group.
  static String _placeholders(GenreGroup genres) =>
      [for (var i = 1; i <= genres.names.length; i++) '?$i'].join(', ');

  static List<Variable<Object>> _genreVariables(GenreGroup genres) => [
    for (final name in genres.names) Variable.withString(name),
  ];

  // Each track's date added, genre and effective album and artist ids
  // (ADR-010).
  static String _effectiveTracksSql() =>
      'SELECT t.date_added, t.genre, '
      '${effectiveAlbumIdSql('t', 'o')} AS eff_album_id, '
      '${effectiveArtistIdSql('t', 'o')} AS eff_artist_id '
      'FROM tracks t LEFT JOIN tag_overrides o ON o.track_id = t.id';

  // [condition] is one of the fixed conditions above (on `t`, `o` and
  // `?1`), never input.
  Stream<List<ListedTrack>> _tracksWhere(String condition, String value) =>
      watchListedTracks(
        _db,
        where: 'WHERE $condition',
        variables: [Variable.withString(value)],
      );
}
