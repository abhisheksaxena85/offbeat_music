import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/stored_date_time.dart';
import '../../history/domain/play_source.dart';
import '../../playlists/domain/playlist.dart';
import '../domain/album.dart';
import '../domain/artist.dart';
import '../domain/genre.dart';
import '../domain/library_listings.dart';
import '../domain/library_sort.dart';
import '../domain/media_id.dart';
import '../domain/playlist_summary.dart';
import '../domain/track.dart';
import 'drift_album_repository.dart';
import 'drift_artist_repository.dart';
import 'drift_genre_repository.dart';
import 'library_query_support.dart';

/// [LibraryListings] on the library, history and playlist tables.
///
/// Each list is one SQL query watched by drift (re-run when a table it reads
/// changes); text order is applied in Dart (`TextOrder`).
class DriftLibraryListings implements LibraryListings {
  DriftLibraryListings(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Track>> songs(LibrarySort sort) {
    LibraryList.songs.checkSort(sort);
    return watchListedTracks(_db).map((tracks) {
      final text = TextOrder();
      int byId(ListedTrack a, ListedTrack b) =>
          a.track.id.value.compareTo(b.track.id.value);
      final int Function(ListedTrack, ListedTrack) compare = switch (sort) {
        LibrarySort.recent => (a, b) => thenBy([
          () => newestFirst(a.lastPlayed, b.lastPlayed),
          () => newestFirst(a.track.dateAdded, b.track.dateAdded),
          () => text(a.track.title, b.track.title),
          () => byId(a, b),
        ]),
        LibrarySort.alphabetical => (a, b) => thenBy([
          () => text(a.track.title, b.track.title),
          () => text(a.track.artist, b.track.artist),
          () => byId(a, b),
        ]),
        LibrarySort.artist => artistOrder(text),
        LibrarySort.dateAdded => (a, b) => thenBy([
          () => newestFirst(a.track.dateAdded, b.track.dateAdded),
          () => text(a.track.title, b.track.title),
          () => byId(a, b),
        ]),
      };
      return sortedTracks(tracks, compare);
    });
  }

  @override
  Stream<List<Album>> albums(LibrarySort sort) {
    LibraryList.albums.checkSort(sort);
    return _db
        .customSelect(
          '''
SELECT a.*,
  (SELECT MAX(e.played_at) FROM play_events e
     INNER JOIN tracks t ON t.id = e.track_id
     LEFT JOIN tag_overrides o ON o.track_id = t.id
     WHERE ${inAlbumSql('t', 'o', 'a.id')}) AS last_played,
  (SELECT MAX(t.date_added) FROM tracks t
     LEFT JOIN tag_overrides o ON o.track_id = t.id
     WHERE ${inAlbumSql('t', 'o', 'a.id')}) AS newest_added
FROM albums a''',
          readsFrom: {_db.albums, _db.tracks, _db.tagOverrides, _db.playEvents},
        )
        .watch()
        .map((rows) {
          final listed = [
            for (final row in rows)
              (
                album: albumFromRow(_db.albums.map(row.data)),
                lastPlayed: row.readNullable<DateTime>('last_played'),
                newestAdded: row.readNullable<DateTime>('newest_added'),
              ),
          ];
          final text = TextOrder();
          listed.sort(
            (a, b) => thenBy([
              ...switch (sort) {
                LibrarySort.recent => [
                  () => newestFirst(a.lastPlayed, b.lastPlayed),
                  () => newestFirst(a.newestAdded, b.newestAdded),
                  () => text(a.album.title, b.album.title),
                ],
                LibrarySort.alphabetical => [
                  () => text(a.album.title, b.album.title),
                  () => text(a.album.artist, b.album.artist),
                ],
                LibrarySort.artist => [
                  () => text(a.album.artist, b.album.artist),
                  () => text(a.album.title, b.album.title),
                ],
                LibrarySort.dateAdded => [
                  () => newestFirst(a.newestAdded, b.newestAdded),
                  () => text(a.album.title, b.album.title),
                ],
              },
              () => a.album.id.value.compareTo(b.album.id.value),
            ]),
          );
          return [for (final item in listed) item.album];
        });
  }

  @override
  Stream<List<Artist>> artists(LibrarySort sort) {
    LibraryList.artists.checkSort(sort);
    return _db
        .customSelect(
          '''
SELECT ar.*,
  (SELECT MAX(e.played_at) FROM play_events e
     INNER JOIN tracks t ON t.id = e.track_id
     LEFT JOIN tag_overrides o ON o.track_id = t.id
     WHERE ${byArtistSql('t', 'o', 'ar.id')}) AS last_played,
  (SELECT MAX(t.date_added) FROM tracks t
     LEFT JOIN tag_overrides o ON o.track_id = t.id
     WHERE ${byArtistSql('t', 'o', 'ar.id')}) AS newest_added
FROM artists ar''',
          readsFrom: {
            _db.artists,
            _db.tracks,
            _db.tagOverrides,
            _db.playEvents,
          },
        )
        .watch()
        .map((rows) {
          final listed = [
            for (final row in rows)
              (
                artist: artistFromRow(_db.artists.map(row.data)),
                lastPlayed: row.readNullable<DateTime>('last_played'),
                newestAdded: row.readNullable<DateTime>('newest_added'),
              ),
          ];
          final text = TextOrder();
          listed.sort(
            (a, b) => thenBy([
              ...switch (sort) {
                LibrarySort.recent => [
                  () => newestFirst(a.lastPlayed, b.lastPlayed),
                  () => newestFirst(a.newestAdded, b.newestAdded),
                ],
                LibrarySort.dateAdded => [
                  () => newestFirst(a.newestAdded, b.newestAdded),
                ],
                LibrarySort.alphabetical || LibrarySort.artist => [],
              },
              () => text(a.artist.name, b.artist.name),
              () => a.artist.id.value.compareTo(b.artist.id.value),
            ]),
          );
          return [for (final item in listed) item.artist];
        });
  }

  @override
  Stream<List<PlaylistSummary>> playlists(LibrarySort sort) {
    LibraryList.playlists.checkSort(sort);
    return _db
        .customSelect(
          '''
SELECT p.*,
  (SELECT COUNT(*) FROM playlist_entries e WHERE e.playlist_id = p.id)
    AS entry_count
FROM playlists p''',
          readsFrom: {_db.playlists, _db.playlistEntries},
        )
        .watch()
        .map((rows) {
          final listed = [
            for (final row in rows)
              playlistSummaryFromRow(
                _db.playlists.map(row.data),
                row.read<int>('entry_count'),
              ),
          ];
          final text = TextOrder();
          listed.sort((a, b) {
            final pa = a.playlist, pb = b.playlist;
            return thenBy([
              ...switch (sort) {
                LibrarySort.recent => [
                  () => newestFirst(pa.updatedAt, pb.updatedAt),
                ],
                LibrarySort.dateAdded => [
                  () => newestFirst(pa.createdAt, pb.createdAt),
                ],
                LibrarySort.alphabetical || LibrarySort.artist => [],
              },
              () => text(pa.name, pb.name),
              () => pa.id.compareTo(pb.id),
            ]);
          });
          return listed;
        });
  }

  @override
  Stream<List<Genre>> genres() => _db.select(_db.genres).watch().map((rows) {
    final text = TextOrder();
    return [for (final row in rows) genreFromRow(row)]
      ..sort((a, b) => text(a.name, b.name));
  });

  @override
  Stream<List<Track>> recentlyAdded({int limit = 20}) {
    checkLimit(limit);
    // Only the newest rows are read; the order is completed in Dart.
    return watchListedTracks(
      _db,
      where: 'ORDER BY t.date_added DESC, t.id LIMIT ?1',
      variables: [Variable.withInt(limit)],
    ).map((tracks) {
      final text = TextOrder();
      return sortedTracks(
        tracks,
        (a, b) => thenBy([
          () => newestFirst(a.track.dateAdded, b.track.dateAdded),
          () => text(a.track.title, b.track.title),
          () => a.track.id.value.compareTo(b.track.id.value),
        ]),
      );
    });
  }

  @override
  Stream<List<Album>> recentlyAddedAlbums({int limit = 10}) {
    checkLimit(limit);
    // Every album is ordered in Dart, so a tie at the limit is broken by
    // title as in the Library's date-added order (a folder copied at once
    // gives its albums the same date added).
    return _db
        .customSelect(
          '''
SELECT a.*,
  (SELECT MAX(t.date_added) FROM tracks t
     LEFT JOIN tag_overrides o ON o.track_id = t.id
     WHERE ${inAlbumSql('t', 'o', 'a.id')}) AS newest_added
FROM albums a''',
          readsFrom: {_db.albums, _db.tracks, _db.tagOverrides},
        )
        .watch()
        .map((rows) {
          final listed = [
            for (final row in rows)
              (
                album: albumFromRow(_db.albums.map(row.data)),
                newestAdded: row.readNullable<DateTime>('newest_added'),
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
  Stream<List<PlayedTrack>> playHistory({int limit = 500}) {
    checkLimit(limit);
    // [trackSelectSql] (the track with its overrides) once per play.
    final select = trackSelectSql.replaceFirst(
      'SELECT t.*,',
      'SELECT e.id AS history_id, e.played_at AS history_played_at, t.*,',
    );
    return _db
        .customSelect(
          '$select INNER JOIN play_events e ON e.track_id = t.id '
          'ORDER BY e.played_at DESC, e.id DESC LIMIT ?1',
          variables: [Variable.withInt(limit)],
          readsFrom: {_db.tracks, _db.tagOverrides, _db.playEvents},
        )
        .watch()
        .map(
          (rows) => [
            for (final row in rows)
              PlayedTrack(
                playId: row.read<int>('history_id'),
                track: readListedTrack(_db, row).track,
                playedAt: row.read<DateTime>('history_played_at'),
              ),
          ],
        );
  }

  @override
  Stream<List<Track>> recentlyPlayed({int limit = 20}) {
    checkLimit(limit);
    return watchListedTracks(
      _db,
      where:
          'WHERE t.id IN (SELECT track_id FROM play_events) '
          'ORDER BY last_played DESC, t.id LIMIT ?1',
      variables: [Variable.withInt(limit)],
    ).map((tracks) => [for (final listed in tracks) listed.track]);
  }

  @override
  Stream<List<RecentSource>> recentSources({int limit = 10}) {
    checkLimit(limit);
    // Sources that no longer exist are left out in SQL, so they do not
    // take a place under the limit; the items are then read one by one (a
    // source deleted in between is skipped).
    final keys = _db.customSelect(
      '''
SELECT e.source_kind, e.source_id, MAX(e.played_at) AS last_played
FROM play_events e
WHERE (e.source_kind = 'album' AND e.source_id IN (SELECT id FROM albums))
  OR (e.source_kind = 'artist' AND e.source_id IN (SELECT id FROM artists))
  OR (e.source_kind = 'playlist'
    AND e.source_id IN (SELECT CAST(id AS TEXT) FROM playlists))
  OR (e.source_kind = 'liked' AND e.source_id IS NULL)
GROUP BY e.source_kind, e.source_id
ORDER BY last_played DESC, e.source_kind, e.source_id
LIMIT ?1''',
      variables: [Variable.withInt(limit)],
      readsFrom: {
        _db.playEvents,
        _db.albums,
        _db.artists,
        _db.playlists,
        _db.playlistEntries,
      },
    );
    return keys.watch().asyncMap((rows) async {
      final sources = <RecentSource>[];
      for (final row in rows) {
        final source = PlaySource.fromStored(
          row.readNullable<String>('source_kind'),
          row.readNullable<String>('source_id'),
        );
        final item = await _recentSource(
          source,
          row.read<DateTime>('last_played'),
        );
        if (item != null) sources.add(item);
      }
      return sources;
    });
  }

  Future<RecentSource?> _recentSource(PlaySource source, DateTime at) async {
    switch (source) {
      case AlbumPlaySource(:final albumId):
        final row = await (_db.select(
          _db.albums,
        )..where((a) => a.id.equals(albumId.value))).getSingleOrNull();
        return row == null ? null : RecentAlbumSource(albumFromRow(row), at);
      case ArtistPlaySource(:final artistId):
        final row = await (_db.select(
          _db.artists,
        )..where((a) => a.id.equals(artistId.value))).getSingleOrNull();
        return row == null ? null : RecentArtistSource(artistFromRow(row), at);
      case PlaylistPlaySource(:final playlistId):
        final row = await _db
            .customSelect(
              'SELECT p.*, (SELECT COUNT(*) FROM playlist_entries e '
              'WHERE e.playlist_id = p.id) AS entry_count '
              'FROM playlists p WHERE p.id = ?1',
              variables: [Variable.withInt(playlistId)],
            )
            .getSingleOrNull();
        return row == null
            ? null
            : RecentPlaylistSource(
                playlistSummaryFromRow(
                  _db.playlists.map(row.data),
                  row.read<int>('entry_count'),
                ),
                at,
              );
      case DailyMixPlaySource():
        // Not reached: the query keeps only ids of stored playlists. A mix
        // is remade every day, so "Jump back in" leaves it out (WI-035).
        return null;
      case LikedSongsPlaySource():
        return RecentLikedSongsSource(at);
      case OtherPlaySource():
        return null;
    }
  }

  @override
  Stream<List<PlayedAlbum>> recentlyPlayedAlbums({int limit = 10}) {
    checkLimit(limit);
    return _db
        .customSelect(
          '''
SELECT a.*, MAX(p.played_at) AS last_played
FROM albums a
  INNER JOIN (
    SELECT ${effectiveAlbumIdSql('t', 'o')} AS album_id, e.played_at
    FROM play_events e
      INNER JOIN tracks t ON t.id = e.track_id
      LEFT JOIN tag_overrides o ON o.track_id = t.id
    WHERE e.source_kind IS NULL
  ) p ON p.album_id = a.id
GROUP BY a.id
ORDER BY last_played DESC, a.id
LIMIT ?1''',
          variables: [Variable.withInt(limit)],
          readsFrom: {_db.albums, _db.tracks, _db.tagOverrides, _db.playEvents},
        )
        .watch()
        .map(
          (rows) => [
            for (final row in rows)
              PlayedAlbum(
                albumFromRow(_db.albums.map(row.data)),
                row.read<DateTime>('last_played'),
              ),
          ],
        );
  }

  @override
  Stream<DateTime?> likedSongsLastPlayed() => _db
      .customSelect(
        '''
SELECT MAX(e.played_at) AS last_played
FROM play_events e
  INNER JOIN likes l ON l.track_id = e.track_id
  INNER JOIN tracks t ON t.id = e.track_id
WHERE e.source_kind IS NULL''',
        readsFrom: {_db.playEvents, _db.likes, _db.tracks},
      )
      .watchSingle()
      .map((row) => row.readNullable<DateTime>('last_played'));

  @override
  Stream<List<TrackPlays>> trackPlays({required DateTime before}) => _db
      .customSelect(
        '''
SELECT $trackColumnsSql,
  (SELECT COUNT(*) FROM play_events e
    WHERE e.track_id = t.id AND e.played_at < ?1) AS plays
FROM tracks t
  LEFT JOIN tag_overrides o ON o.track_id = t.id
ORDER BY t.id''',
        variables: [Variable<DateTime>(storedDateTime(before))],
        readsFrom: {_db.tracks, _db.tagOverrides, _db.playEvents},
      )
      .watch()
      .map(
        (rows) => [
          for (final row in rows)
            TrackPlays(readSelectedTrack(_db, row), row.read<int>('plays')),
        ],
      );

  @override
  Stream<ListeningSummary> listeningSince(DateTime since) => _db
      .customSelect(
        '''
SELECT
  (SELECT COALESCE(SUM(e.listened_ms), 0) FROM play_events e
    WHERE e.played_at >= ?1) AS listened_ms,
  (SELECT COALESCE(o.artist, t.artist) AS name
    FROM play_events e
      INNER JOIN tracks t ON t.id = e.track_id
      LEFT JOIN tag_overrides o ON o.track_id = t.id
    WHERE e.played_at >= ?1
    GROUP BY name
    ORDER BY SUM(e.listened_ms) DESC, name
    LIMIT 1) AS top_artist''',
        variables: [Variable<DateTime>(storedDateTime(since))],
        readsFrom: {_db.playEvents, _db.tracks, _db.tagOverrides},
      )
      .watchSingle()
      .map(
        (row) => ListeningSummary(
          Duration(milliseconds: row.read<int>('listened_ms')),
          row.readNullable<String>('top_artist'),
        ),
      );

  @override
  Stream<List<Duration>> listeningPerDay(DateTime from, {required int days}) {
    if (days <= 0) {
      throw ArgumentError.value(days, 'days', 'Must be positive');
    }
    final local = from.toLocal();
    final starts = [
      for (var i = 0; i <= days; i++)
        DateTime(local.year, local.month, local.day + i),
    ];
    final events = _db.playEvents;
    final query = _db.selectOnly(events)
      ..addColumns([events.playedAt, events.listenedMs])
      ..where(
        events.playedAt.isBiggerOrEqualValue(storedDateTime(starts.first)) &
            events.playedAt.isSmallerThanValue(storedDateTime(starts.last)),
      );
    return query.watch().map((rows) {
      final ms = List<int>.filled(days, 0);
      for (final row in rows) {
        final at = row.read(events.playedAt)!;
        // The last day that starts at or before the play.
        var day = days - 1;
        while (day > 0 && at.isBefore(starts[day])) {
          day--;
        }
        ms[day] += row.read(events.listenedMs)!;
      }
      return [for (final value in ms) Duration(milliseconds: value)];
    });
  }

  @override
  Stream<List<ListenedPlay>> listenedPlays({
    required DateTime from,
    required DateTime until,
  }) {
    if (until.isBefore(from)) {
      throw ArgumentError.value(until, 'until', 'Must not be before from');
    }
    return _db
        .customSelect(
          '''
SELECT e.track_id AS play_track_id, e.played_at AS play_played_at,
  e.listened_ms AS play_listened_ms, $trackColumnsSql
FROM play_events e
  LEFT JOIN tracks t ON t.id = e.track_id
  LEFT JOIN tag_overrides o ON o.track_id = t.id
WHERE e.played_at >= ?1 AND e.played_at < ?2
ORDER BY e.played_at, e.id''',
          variables: [
            Variable<DateTime>(storedDateTime(from)),
            Variable<DateTime>(storedDateTime(until)),
          ],
          readsFrom: {_db.playEvents, _db.tracks, _db.tagOverrides},
        )
        .watch()
        .map(
          (rows) => [
            for (final row in rows)
              ListenedPlay(
                trackId: MediaId.parse(row.read<String>('play_track_id')),
                playedAt: row.read<DateTime>('play_played_at'),
                listened: Duration(
                  milliseconds: row.read<int>('play_listened_ms'),
                ),
                track: row.data['id'] == null
                    ? null
                    : readSelectedTrack(_db, row),
              ),
          ],
        );
  }
}

/// A playlist row as the Library lists it: smart playlists have no entry
/// count (their songs come from rules).
PlaylistSummary playlistSummaryFromRow(PlaylistRow row, int entryCount) =>
    PlaylistSummary(
      playlist: Playlist(
        id: row.id,
        name: row.name,
        description: row.description,
        coverPath: row.coverPath,
        isSmart: row.isSmart,
        createdAt: row.createdAt,
        updatedAt: row.updatedAt,
      ),
      trackCount: row.isSmart ? null : entryCount,
    );
