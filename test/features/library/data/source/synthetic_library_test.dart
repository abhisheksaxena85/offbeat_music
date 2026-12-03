// WI-052: the synthetic 10 000-track library (integration_test/support/)
// keeps its shape, and the real scanner, listings and search run over it.
// Prints `PERF` lines (the desktop baseline in performance.md); no timing
// is asserted, so a loaded machine cannot fail it.
import 'dart:io';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/data/drift_library_listings.dart';
import 'package:offbeat_music/features/library/data/drift_search_index.dart';
import 'package:offbeat_music/features/library/data/source/artwork_cache.dart';
import 'package:offbeat_music/features/library/data/source/library_scanner.dart';
import 'package:offbeat_music/features/library/data/source/music_source.dart';
import 'package:offbeat_music/features/library/domain/library_sort.dart';
import 'package:offbeat_music/features/search/domain/library_search.dart';

import '../../../../../integration_test/support/synthetic_library.dart';

void _perf(String name, Duration elapsed, [String extra = '']) {
  // Evidence for performance.md.
  // ignore: avoid_print
  print('PERF $name ${elapsed.inMicroseconds / 1000} ms $extra');
}

Future<Duration> _time(Future<void> Function() work) async {
  final clock = Stopwatch()..start();
  await work();
  return clock.elapsed;
}

void main() {
  test('the synthetic library has the documented shape', () {
    final tracks = syntheticTracks();
    expect(tracks, hasLength(syntheticLibrarySize));
    expect(tracks.map((t) => t.id).toSet(), hasLength(syntheticLibrarySize));
    expect(tracks.map((t) => t.albumId).toSet(), hasLength(1000));
    expect(
      tracks.where((t) => t.albumArtist != 'Various Artists').map((t) {
        return t.albumArtist;
      }).toSet(),
      hasLength(200),
    );
    expect(tracks.where((t) => t.albumArtist == 'Various Artists'), isNotEmpty);
    expect(tracks.map((t) => t.genre).toSet(), hasLength(12));
    expect(
      tracks.every(
        (t) =>
            t.duration >= const Duration(minutes: 2) &&
            t.duration < const Duration(minutes: 8),
      ),
      isTrue,
    );
    // Deterministic: a second library is the same, track by track.
    expect(syntheticTracks(50), tracks.take(50).toList());
  });

  test('the scanner, listings and search run over 10 000 tracks', () async {
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    final folder = Directory.systemTemp.createTempSync('offbeat_synthetic');
    addTearDown(() async {
      await db.close();
      folder.deleteSync(recursive: true);
    });
    final scanner = LibraryScanner(
      db,
      SyntheticMusicSource(),
      artwork: ArtworkCache(folder),
    );

    ScanResult? first;
    final firstTime = await _time(() async {
      await for (final event in scanner.scan()) {
        if (event is ScanFinished) first = event.result;
      }
    });
    expect(first!.access, MusicAccess.granted);
    expect(first!.added, syntheticLibrarySize);
    _perf('first scan (10 000 tracks, Dart side)', firstTime);

    ScanResult? again;
    final againTime = await _time(() async {
      await for (final event in scanner.scan()) {
        if (event is ScanFinished) again = event.result;
      }
    });
    expect(again!.changed, isFalse);
    _perf('rescan, nothing changed', againTime);

    final listings = DriftLibraryListings(db);
    for (final sort in [LibrarySort.recent, LibrarySort.alphabetical]) {
      late int count;
      final elapsed = await _time(() async {
        count = (await listings.songs(sort).first).length;
      });
      expect(count, syntheticLibrarySize);
      _perf('songs list (${sort.name})', elapsed);
    }
    for (final sort in [LibrarySort.recent, LibrarySort.alphabetical]) {
      late int albums;
      _perf(
        'albums list (${sort.name})',
        await _time(() async {
          albums = (await listings.albums(sort).first).length;
        }),
      );
      expect(albums, 1000);
      late int artists;
      _perf(
        'artists list (${sort.name})',
        await _time(() async {
          artists = (await listings.artists(sort).first).length;
        }),
      );
      expect(artists, greaterThanOrEqualTo(200));
    }
    late int genres;
    _perf(
      'genres list',
      await _time(() async {
        genres = (await listings.genres().first).length;
      }),
    );
    expect(genres, 12);

    final search = LibrarySearch(DriftSearchIndex(db));
    for (final query in ['s', 'tide', 'salt harbour', 'cafe']) {
      await search.search(query); // warm-up
      final runs = <Duration>[];
      for (var i = 0; i < 5; i++) {
        runs.add(await _time(() => search.search(query)));
      }
      runs.sort();
      _perf('search "$query" (median of 5)', runs[runs.length ~/ 2]);
    }
    expect((await search.search('tide')).songs, isNotEmpty);
  });
}
