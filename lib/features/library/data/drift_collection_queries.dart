import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/album.dart';
import '../domain/artist.dart';
import '../domain/collection_queries.dart';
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
    't.album_id',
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
        '(SELECT t.album_id FROM tracks t WHERE t.artist_id = ?1)',
        variables: [Variable.withString(artistId.value)],
        readsFrom: {_db.albums, _db.tracks},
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
    return _tracksWhere('t.artist_id', artistId.value).map((tracks) {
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
      _tracksWhere('t.artist_id', artistId.value).map((tracks) {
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
    't.genre',
    genre,
  ).map((tracks) => sortedTracks(tracks, artistOrder(TextOrder())));

  @override
  Stream<List<Track>> genrePopularTracks(String genre, {int limit = 5}) {
    checkLimit(limit);
    return _tracksWhere('t.genre', genre).map((tracks) {
      final text = TextOrder();
      return sortedTracks(
        tracks,
        (a, b) => popularOrder(a, b, text),
        limit: limit,
      );
    });
  }

  @override
  Stream<List<Album>> genreNewAlbums(String genre, {int limit = 10}) {
    checkLimit(limit);
    return _db
        .customSelect(
          'SELECT a.*, MAX(t.date_added) AS newest_added FROM albums a '
          'INNER JOIN tracks t ON t.album_id = a.id WHERE t.genre = ?1 '
          'GROUP BY a.id',
          variables: [Variable.withString(genre)],
          readsFrom: {_db.albums, _db.tracks},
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
  Stream<List<Artist>> genreArtists(String genre) => _db
      .customSelect(
        'SELECT ar.*, COUNT(*) AS genre_tracks FROM artists ar '
        'INNER JOIN tracks t ON t.artist_id = ar.id WHERE t.genre = ?1 '
        'GROUP BY ar.id',
        variables: [Variable.withString(genre)],
        readsFrom: {_db.artists, _db.tracks},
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

  // [column] is one of the fixed column names above, never input.
  Stream<List<ListedTrack>> _tracksWhere(String column, String value) =>
      watchListedTracks(
        _db,
        where: 'WHERE $column = ?1',
        variables: [Variable.withString(value)],
      );
}
