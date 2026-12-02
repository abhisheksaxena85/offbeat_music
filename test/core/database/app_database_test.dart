import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';

// SQLite extended result codes for the broken constraint.
const _foreignKey = 787; // SQLITE_CONSTRAINT_FOREIGNKEY
const _primaryKey = 1555; // SQLITE_CONSTRAINT_PRIMARYKEY
const _unique = 2067; // SQLITE_CONSTRAINT_UNIQUE

Matcher _violates(int code) => throwsA(
  isA<SqliteException>().having((e) => e.extendedResultCode, 'code', code),
);

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() => db.close());

  Future<Set<String>> namesOf(String type) async {
    final rows = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = ? AND name NOT LIKE 'sqlite_%'",
          variables: [Variable.withString(type)],
        )
        .get();
    return {for (final row in rows) row.read<String>('name')};
  }

  test('an in-memory database opens with every object of schema v6', () async {
    expect(db.schemaVersion, 6);
    expect(await namesOf('table'), {
      'tracks',
      'albums',
      'artists',
      'genres',
      'folders',
      'library_scan_marks',
      'tag_overrides',
      'lyrics_cache',
      'recent_searches',
      'pins',
      'playlists',
      'playlist_entries',
      'smart_playlist_rules',
      'likes',
      'play_events',
      'eq_presets',
      'saved_queues',
      'saved_queue_entries',
      'playback_sessions',
      // The FTS5 search table and the shadow tables SQLite keeps for it.
      'track_search',
      'track_search_data',
      'track_search_idx',
      'track_search_content',
      'track_search_docsize',
      'track_search_config',
    });
    expect(await namesOf('view'), {'search_source'});
    expect(await namesOf('trigger'), {
      for (final table in ['track', 'override', 'lyrics'])
        for (final event in ['insert', 'update', 'delete'])
          'search_sync_${table}_$event',
    });
    expect(await namesOf('index'), {
      'tracks_album_id',
      'tracks_artist_id',
      'tracks_genre',
      'tracks_folder_path',
      'tracks_date_added',
      'albums_artist_id',
      'recent_searches_searched_at',
      'playlist_entries_playlist_position',
      'playlist_entries_track_id',
      'likes_liked_at',
      'play_events_played_at',
      'play_events_track_id',
    });
  });

  test('foreign keys are enforced on every connection', () async {
    final row = await db.customSelect('PRAGMA foreign_keys').getSingle();
    expect(row.read<int>('foreign_keys'), 1);
  });

  group('dates are stored as ISO-8601 text', () {
    test('a UTC DateTime with milliseconds survives a round trip', () async {
      final searchedAt = DateTime.utc(2026, 11, 30, 21, 4, 9, 487);
      await db
          .into(db.recentSearches)
          .insert(
            RecentSearchesCompanion.insert(
              query: 'low tide',
              searchedAt: searchedAt,
            ),
          );

      final read = await db.select(db.recentSearches).getSingle();
      expect(read.searchedAt, searchedAt);
      expect(read.searchedAt.isUtc, isTrue);
      expect(read.searchedAt.millisecond, 487);

      final raw = await db
          .customSelect(
            'SELECT typeof(searched_at) AS kind, searched_at FROM recent_searches',
          )
          .getSingle();
      expect(raw.read<String>('kind'), 'text');
      expect(raw.read<String>('searched_at'), '2026-11-30T21:04:09.487Z');
    });

    test('a local DateTime with milliseconds survives a round trip', () async {
      final likedAt = DateTime(2026, 11, 30, 8, 15, 2, 61);
      await db
          .into(db.likes)
          .insert(LikesCompanion.insert(trackId: 'ms:101', likedAt: likedAt));

      final read = await db.select(db.likes).getSingle();
      expect(read.likedAt, likedAt);
      expect(read.likedAt.isUtc, isFalse);
      expect(read.likedAt.millisecond, 61);
    });
  });

  group('playlists', () {
    final created = DateTime.utc(2026, 11, 30, 12);

    Future<int> addPlaylist() => db
        .into(db.playlists)
        .insert(
          PlaylistsCompanion.insert(
            name: 'Night drive',
            createdAt: created,
            updatedAt: created,
          ),
        );

    Future<int> addEntry(int playlistId, String trackId, int position) => db
        .into(db.playlistEntries)
        .insert(
          PlaylistEntriesCompanion.insert(
            playlistId: playlistId,
            trackId: trackId,
            position: position,
            addedAt: created,
          ),
        );

    test('deleting a playlist deletes its entries and rule', () async {
      final playlistId = await addPlaylist();
      await addEntry(playlistId, 'ms:101', 0);
      await addEntry(playlistId, 'ms:102', 1);
      await db
          .into(db.smartPlaylistRules)
          .insert(
            SmartPlaylistRulesCompanion.insert(
              playlistId: Value(playlistId),
              match: 'all',
              conditionsJson: '[]',
              sort: 'newestFirst',
            ),
          );

      await (db.delete(
        db.playlists,
      )..where((p) => p.id.equals(playlistId))).go();

      expect(await db.select(db.playlistEntries).get(), isEmpty);
      expect(await db.select(db.smartPlaylistRules).get(), isEmpty);
    });

    test('an entry needs an existing playlist', () async {
      await expectLater(addEntry(999, 'ms:101', 0), _violates(_foreignKey));
    });

    test('two entries of one playlist cannot share a position', () async {
      final first = await addPlaylist();
      final second = await addPlaylist();
      await addEntry(first, 'ms:101', 0);
      // The same track may appear twice, at another position or elsewhere.
      await addEntry(first, 'ms:101', 1);
      await addEntry(second, 'ms:101', 0);

      await expectLater(addEntry(first, 'ms:102', 1), _violates(_unique));
    });

    test('a new playlist is not smart by default', () async {
      final id = await addPlaylist();
      final row = await (db.select(
        db.playlists,
      )..where((p) => p.id.equals(id))).getSingle();
      expect(row.isSmart, isFalse);
    });
  });

  test('a track row keeps its media id text as the primary key', () async {
    final at = DateTime.utc(2026, 3, 14, 9, 30);
    TracksCompanion track(String uri) => TracksCompanion.insert(
      id: 'ms:101',
      uri: uri,
      title: 'Salt in the Wiring',
      artist: 'Mira Solanke',
      artistId: 'ms:7',
      album: 'Low Tide Radio',
      albumId: 'ms:31',
      durationMs: 222000,
      dateAdded: at,
      dateModified: at,
    );

    await db
        .into(db.tracks)
        .insert(track('content://media/external/audio/media/101'));
    await expectLater(
      db.into(db.tracks).insert(track('content://other')),
      _violates(_primaryKey),
    );

    final read = await db.select(db.tracks).getSingle();
    expect(read.id, 'ms:101');
    expect(read.durationMs, 222000);
    expect(read.dateAdded, at);
  });
}
