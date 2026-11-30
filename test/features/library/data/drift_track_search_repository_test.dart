// FTS5 search (AC4) on an in-memory database: the index follows tracks,
// tag overrides and lyrics through the triggers in search.drift.
// Fictional titles and lyrics.
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/data/drift_lyrics_cache_repository.dart';
import 'package:offbeat_music/features/library/data/drift_track_repository.dart';
import 'package:offbeat_music/features/library/data/drift_track_search_repository.dart';
import 'package:offbeat_music/features/library/domain/lyrics_cache_entry.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/tag_override.dart';

import '../domain/fixtures.dart';

void main() {
  late AppDatabase db;
  late DriftTrackRepository tracks;
  late DriftLyricsCacheRepository lyrics;
  late DriftTrackSearchRepository search;

  final cached = DateTime.utc(2026, 11, 30, 18);

  // Title, artist, album, lyrics: each word appears in one field only.
  final salt =
      sampleTrack(); // Salt in the Wiring · Mira Solanke · Low Tide Radio
  final lanterns = sampleTrack().copyWith(
    id: MediaId.mediaStore(102),
    title: 'Paper Lanterns',
    artist: 'The Quiet Coast',
    album: 'Harbour Lights',
  );
  final cafe = sampleTrack().copyWith(
    id: MediaId.mediaStore(103),
    title: 'Café Nocturne',
    artist: 'Ödön & Friends',
    album: 'Night Ferry',
  );

  LyricsCacheEntry lyricsFor(MediaId trackId, String text) => LyricsCacheEntry(
    trackId: trackId,
    kind: LyricsKind.plain,
    text: text,
    trackModifiedAt: modified,
    cachedAt: cached,
  );

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    tracks = DriftTrackRepository(db);
    lyrics = DriftLyricsCacheRepository(db);
    search = DriftTrackSearchRepository(db);
    for (final track in [salt, lanterns, cafe]) {
      await tracks.save(track);
    }
    await lyrics.save(
      lyricsFor(cafe.id, 'A lighthouse hums\nover the slow grey water'),
    );
  });

  tearDown(() => db.close());

  group('AC4: finds a track by a word in', () {
    test('its title', () async {
      expect(await search.search('wiring'), [salt.id]);
      expect(await search.search('lanterns'), [lanterns.id]);
    });

    test('its artist', () async {
      expect(await search.search('solanke'), [salt.id]);
      expect(await search.search('quiet'), [lanterns.id]);
    });

    test('its album', () async {
      expect(await search.search('tide'), [salt.id]);
      expect(await search.search('harbour'), [lanterns.id]);
    });

    test('its lyrics', () async {
      expect(await search.search('lighthouse'), [cafe.id]);
      expect(await search.search('grey'), [cafe.id]);
    });
  });

  group('matching', () {
    test('ignores case and accents', () async {
      expect(await search.search('WIRING'), [salt.id]);
      expect(await search.search('cafe'), [cafe.id]);
      expect(await search.search('odon'), [cafe.id]);
      expect(await search.search('Café'), [cafe.id]);
    });

    test('needs every word, across fields', () async {
      expect(await search.search('mira tide'), [salt.id]);
      expect(await search.search('nocturne lighthouse'), [cafe.id]);
      expect(await search.search('mira lanterns'), isEmpty);
    });

    test('matches whole words only (prefixes are WI-023)', () async {
      expect(await search.search('wir'), isEmpty);
    });

    test('returns nothing for no words', () async {
      expect(await search.search(''), isEmpty);
      expect(await search.search('   \n\t'), isEmpty);
    });

    test('treats FTS5 syntax as plain text and never throws', () async {
      expect(await search.search('"salt'), [salt.id]);
      expect(await search.search('salt"'), [salt.id]);
      expect(await search.search('title:salt'), isEmpty);
      expect(await search.search('wiring*'), [salt.id]);
      expect(await search.search('(paper)'), [lanterns.id]);
      for (final input in [
        'AND',
        'OR NOT',
        'NEAR(salt wiring)',
        '-',
        '* ^ :',
        '""',
        "rock'n'roll",
        '{title}: salt',
      ]) {
        await expectLater(search.search(input), completes, reason: input);
      }
      expect(await search.search('salt OR paper'), isEmpty);
    });
  });

  group('the index follows', () {
    test(
      'a tag override: the edited title is found, the file tag not',
      () async {
        await tracks.saveOverride(
          TagOverride(
            trackId: salt.id,
            title: 'Static Bloom',
            updatedAt: cached,
          ),
        );
        expect(await search.search('bloom'), [salt.id]);
        expect(await search.search('wiring'), isEmpty);
        // Fields the override leaves null still come from the file.
        expect(await search.search('solanke'), [salt.id]);

        await tracks.saveOverride(
          TagOverride(
            trackId: salt.id,
            artist: 'Nadia Varga',
            updatedAt: cached,
          ),
        );
        expect(await search.search('wiring'), [salt.id]);
        expect(await search.search('varga'), [salt.id]);
        expect(await search.search('bloom'), isEmpty);

        await tracks.deleteOverride(salt.id);
        expect(await search.search('varga'), isEmpty);
        expect(await search.search('solanke'), [salt.id]);
      },
    );

    test('a rescan that changes the file tags, keeping the override', () async {
      await tracks.saveOverride(
        TagOverride(trackId: salt.id, album: 'Edited Album', updatedAt: cached),
      );
      await tracks.save(salt.copyWith(title: 'Salt in the Copper'));

      expect(await search.search('copper'), [salt.id]);
      expect(await search.search('wiring'), isEmpty);
      expect(await search.search('edited'), [salt.id]);
      expect(await search.search('tide'), isEmpty);
    });

    test('lyrics being added, changed and removed', () async {
      await lyrics.save(lyricsFor(salt.id, 'copper wires in the rain'));
      expect(await search.search('rain'), [salt.id]);

      await lyrics.save(lyricsFor(salt.id, 'static on the radio'));
      expect(await search.search('rain'), isEmpty);
      expect(await search.search('static'), [salt.id]);

      await lyrics.delete(salt.id);
      expect(await search.search('static'), isEmpty);
      expect(await search.search('wiring'), [salt.id]);
    });

    test('a deleted track, and its return in a later scan', () async {
      await tracks.saveOverride(
        TagOverride(trackId: cafe.id, title: 'Ferry Song', updatedAt: cached),
      );
      await tracks.delete(cafe.id);
      expect(await search.search('ferry'), isEmpty);
      expect(await search.search('lighthouse'), isEmpty);

      // Lyrics and overrides of a missing track are kept but not indexed.
      await lyrics.save(lyricsFor(cafe.id, 'harbour lighthouse'));
      expect(await search.search('lighthouse'), isEmpty);

      await tracks.save(cafe);
      expect(await search.search('song'), [cafe.id]);
      expect(await search.search('lighthouse'), [cafe.id]);
    });

    test('many tracks matching one word', () async {
      for (var i = 0; i < 50; i++) {
        await tracks.save(
          salt.copyWith(id: MediaId.mediaStore(1000 + i), title: 'Tide $i'),
        );
      }
      expect(await search.search('tide'), hasLength(51));
      expect(await search.search('tide 7'), [MediaId.mediaStore(1007)]);
    });
  });

  test('rebuild restores an index that went out of step', () async {
    await db.clearTrackSearch();
    expect(await search.search('wiring'), isEmpty);

    await search.rebuild();

    expect(await search.search('wiring'), [salt.id]);
    expect(await search.search('lighthouse'), [cafe.id]);
    final rows = await db.customSelect('SELECT rowid FROM track_search').get();
    expect(rows, hasLength(3));
  });

  test('a stale index row never surfaces as a result', () async {
    // A row whose rowid no longer belongs to its track (as after a VACUUM
    // renumbered tracks) is filtered out by the join on rowid and id.
    await db.customStatement(
      "INSERT INTO track_search (rowid, track_id, title, artist, album, lyrics) "
      "VALUES (9999, 'ms:101', 'ghost', '', '', '')",
    );
    expect(await search.search('ghost'), isEmpty);
  });

  group('ftsQueryFor', () {
    test('quotes each word and doubles inner quotes', () {
      expect(ftsQueryFor('salt wiring'), '"salt" "wiring"');
      expect(ftsQueryFor('  salt \n wiring  '), '"salt" "wiring"');
      expect(ftsQueryFor('say "hi"'), '"say" """hi"""');
      expect(ftsQueryFor('NEAR(a b)'), '"NEAR(a" "b)"');
    });

    test('is null without words', () {
      expect(ftsQueryFor(''), isNull);
      expect(ftsQueryFor(' \t\n'), isNull);
    });
  });
}
