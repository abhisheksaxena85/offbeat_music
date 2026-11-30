// AC3 benchmark (WI-023): search over 10 000 tracks returns in under 50 ms
// on a desktop test run. Fictional library: 10 000 tracks on 1 000 albums
// by 200 artists, lyrics for 2 000 of them, 5 000 plays, 30 playlists.
// Each query runs once to warm up, then 7 times; the median must stay under
// the budget. The numbers are printed for the WI's "After" section.
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/data/drift_search_index.dart';
import 'package:offbeat_music/features/library/data/source/library_rows.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/track.dart';
import 'package:offbeat_music/features/search/domain/library_search.dart';

const int _trackCount = 10000;
const Duration _budget = Duration(milliseconds: 50);

const List<String> _words = [
  'salt',
  'harbour',
  'ember',
  'static',
  'drift',
  'lantern',
  'rain',
  'copper',
  'velvet',
  'arcade',
  'zephyr',
  'quay',
  'tide',
  'radio',
  'midnight',
  'paper',
  'glass',
  'summer',
  'monsoon',
  'kettle',
  'window',
  'sunlight',
  'marine',
  'quiet',
  'hours',
  'small',
  'loose',
  'change',
  'tin',
  'roof',
  'chai',
  'night',
  'bus',
  'second',
  'letters',
  'moons',
  'elevator',
  'field',
  'demo',
  'café',
];

String _phrase(int seed, int words) => [
  for (var i = 0; i < words; i++)
    _words[(seed * 7 + i * 13 + seed ~/ 3) % _words.length],
].join(' ');

String _title(String phrase) => phrase[0].toUpperCase() + phrase.substring(1);

Track _track(int i) {
  final album = i ~/ 10;
  final artist = album ~/ 5;
  final added = DateTime.utc(2024, 1, 1).add(Duration(minutes: i));
  return Track(
    id: MediaId.mediaStore(i + 1),
    uri: 'content://media/external/audio/media/${i + 1}',
    title: '${_title(_phrase(i, 2 + i % 3))} ${i % 7 == 0 ? 'No. $i' : ''}'
        .trim(),
    artist: '${_title(_phrase(artist * 11, 2))} $artist',
    artistId: MediaId.mediaStore(100000 + artist),
    album: '${_title(_phrase(album * 5, 2))} $album',
    albumId: MediaId.mediaStore(200000 + album),
    genre: const ['Indie', 'Jazz', 'Ambient', 'Folk'][album % 4],
    trackNumber: i % 10 + 1,
    year: 1990 + album % 35,
    duration: Duration(seconds: 120 + i % 200),
    folderPath: 'external_primary/Music/$artist/$album',
    fileName: '${i % 10 + 1} track $i.flac',
    dateAdded: added,
    dateModified: added,
  );
}

Future<AppDatabase> _openLargeLibrary() async {
  final db = AppDatabase(NativeDatabase.memory());
  final rows = [for (var i = 0; i < _trackCount; i++) trackRowFor(_track(i))];
  final collections = LibraryCollections.of(rows);
  final at = DateTime.utc(2026, 6, 1);
  await db.batch((batch) {
    batch.insertAll(db.tracks, rows);
    batch.insertAll(db.albums, collections.albums.values);
    batch.insertAll(db.artists, collections.artists.values);
    batch.insertAll(db.genres, collections.genres.values);
    batch.insertAll(db.folders, collections.folders.values);
    for (var i = 0; i < 2000; i++) {
      final track = i * 5;
      batch.insert(
        db.lyricsCache,
        LyricsCacheCompanion.insert(
          trackId: rows[track].id,
          kind: 'synced',
          lyricsText: [
            for (var line = 0; line < 30; line++)
              '[00:${(line * 2).toString().padLeft(2, '0')}.00]'
                  '${_title(_phrase(track + line, 6))}',
          ].join('\n'),
          trackModifiedAt: rows[track].dateModified,
          cachedAt: at,
        ),
      );
    }
    for (var i = 0; i < 5000; i++) {
      batch.insert(
        db.playEvents,
        PlayEventsCompanion.insert(
          trackId: rows[(i * 37) % _trackCount].id,
          playedAt: at.add(Duration(minutes: i)),
          listenedMs: 60000,
        ),
      );
    }
    for (var i = 0; i < 30; i++) {
      batch.insert(
        db.playlists,
        PlaylistsCompanion.insert(
          name: _title(_phrase(i * 3, 2)),
          isSmart: Value(i % 10 == 0),
          createdAt: at,
          updatedAt: at,
        ),
      );
    }
  });
  return db;
}

void main() {
  test('AC3: search over 10 000 tracks returns in under 50 ms', () async {
    final db = await _openLargeLibrary();
    addTearDown(db.close);
    expect(await db.select(db.tracks).get(), hasLength(_trackCount));
    final search = LibrarySearch(DriftSearchIndex(db));

    // From the broadest (one letter: thousands of candidates) to a phrase
    // that only lyrics hold.
    const queries = [
      's',
      'a',
      'tide',
      'low tide',
      'salt harbour',
      'café',
      'radio midnight paper',
      'quiet hours small loose',
    ];
    final medians = <String, Duration>{};
    for (final query in queries) {
      final first = await search.search(query); // warm-up
      final runs = <Duration>[];
      for (var i = 0; i < 7; i++) {
        final clock = Stopwatch()..start();
        await search.search(query);
        runs.add(clock.elapsed);
      }
      runs.sort();
      medians[query] = runs[runs.length ~/ 2];
      if (query == 's') expect(first.songs, hasLength(50));
    }

    // Evidence for the WI's "After" section.
    // ignore: avoid_print
    print(
      'AC3: median of 7 searches over $_trackCount tracks: '
      '${[for (final MapEntry(:key, :value) in medians.entries) '"$key" ${value.inMicroseconds / 1000} ms'].join(', ')}',
    );
    for (final MapEntry(key: query, value: median) in medians.entries) {
      expect(median, lessThan(_budget), reason: '"$query"');
    }
  });
}
