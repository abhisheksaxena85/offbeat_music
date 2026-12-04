import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/data/drift_album_repository.dart';
import 'package:offbeat_music/features/library/data/drift_artist_repository.dart';
import 'package:offbeat_music/features/library/data/drift_folder_repository.dart';
import 'package:offbeat_music/features/library/data/drift_genre_repository.dart';
import 'package:offbeat_music/features/library/data/drift_lyrics_cache_repository.dart';
import 'package:offbeat_music/features/library/data/drift_track_repository.dart';
import 'package:offbeat_music/features/library/data/source/artwork_cache.dart';
import 'package:offbeat_music/features/library/data/source/library_scanner.dart';
import 'package:offbeat_music/features/library/data/source/music_source.dart';
import 'package:offbeat_music/features/library/domain/artist.dart';
import 'package:offbeat_music/features/library/domain/folder.dart';
import 'package:offbeat_music/features/library/domain/genre.dart';
import 'package:offbeat_music/features/library/domain/lyrics_cache_entry.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/replay_gain.dart';
import 'package:offbeat_music/features/library/domain/tag_override.dart';
import 'package:offbeat_music/features/library/domain/track.dart';

import 'fake_music_source.dart';

void main() {
  late WriteCounter writes;
  late AppDatabase db;
  late FakeMusicSource source;
  late LibraryScanner scanner;
  late DriftTrackRepository tracks;
  late Directory temp;
  late ArtworkCache artwork;

  setUp(() async {
    writes = WriteCounter();
    db = AppDatabase(NativeDatabase.memory().interceptWith(writes));
    source = FakeMusicSource();
    temp = await Directory.systemTemp.createTemp('library_scanner_test');
    artwork = ArtworkCache(temp);
    scanner = LibraryScanner(db, source, artwork: artwork, writeBatchSize: 100);
    tracks = DriftTrackRepository(db);
  });

  tearDown(() async {
    await db.close();
    await temp.delete(recursive: true);
  });

  Future<List<ScanEvent>> scan({bool full = false}) =>
      scanner.scan(full: full).toList();

  Future<ScanResult> scanResult({bool full = false}) async =>
      (((await scan(full: full)).last) as ScanFinished).result;

  Future<List<Track>> storedTracks() async =>
      (await tracks.all())..sort((a, b) => a.id.value.compareTo(b.id.value));

  List<Track> sorted(Iterable<Track> list) =>
      list.toList()..sort((a, b) => a.id.value.compareTo(b.id.value));

  Future<Set<int>> storedIds() async => {
    for (final t in await tracks.all()) int.parse(t.id.sourceId),
  };

  group('first scan', () {
    test('stores every track exactly as the source delivered it', () async {
      sourceLibrary(25).forEach(source.put);

      final result = await scanResult();

      expect(await storedTracks(), sorted(source.tracks));
      expect(result.access, MusicAccess.granted);
      expect(result.full, isTrue);
      expect(result.added, 25);
      expect(result.updated + result.removed + result.unchanged, 0);
      expect(result.changed, isTrue);
      expect(source.baselines.single.isEmpty, isTrue);
    });

    test('derives albums, artists, genres and folders', () async {
      sourceLibrary(25).forEach(source.put);
      await scan();

      final albums = await DriftAlbumRepository(db).all();
      expect(albums.map((a) => (a.id, a.trackCount)).toSet(), {
        (MediaId.mediaStore(10), 10),
        (MediaId.mediaStore(11), 10),
        (MediaId.mediaStore(12), 5),
      });
      expect(await DriftArtistRepository(db).all(), [
        Artist(
          id: MediaId.mediaStore(1),
          name: 'Artist 1',
          albumCount: 3,
          trackCount: 25,
        ),
      ]);
      expect(await DriftGenreRepository(db).all(), [
        const Genre(name: 'Indie', trackCount: 25),
      ]);
      expect((await DriftFolderRepository(db).all()).toSet(), {
        const Folder(path: 'external_primary', trackCount: 0),
        const Folder(path: 'external_primary/Music', trackCount: 0),
        const Folder(path: 'external_primary/Music/Artist 1', trackCount: 0),
        const Folder(
          path: 'external_primary/Music/Artist 1/Album 10',
          trackCount: 10,
        ),
        const Folder(
          path: 'external_primary/Music/Artist 1/Album 11',
          trackCount: 10,
        ),
        const Folder(
          path: 'external_primary/Music/Artist 1/Album 12',
          trackCount: 5,
        ),
      });
    });

    test('writes in batches of writeBatchSize, one transaction each', () async {
      sourceLibrary(250).forEach(source.put);

      await scan();

      // 100 + 100 + 50 tracks, then one batch for the collections.
      expect(writes.batches, 4);
      expect(await storedIds(), hasLength(250));
    });

    test('reports progress after every source batch, then finishes', () async {
      sourceLibrary(100).forEach(source.put);
      source.batchSize = 40;

      final events = await scan();

      final progress = events.whereType<ScanProgress>().toList();
      expect(progress.map((p) => p.read), [40, 80, 100]);
      expect(progress.map((p) => p.total).toSet(), {100});
      expect(progress.last.written, 100);
      expect(events.last, isA<ScanFinished>());
      expect(events.whereType<ScanFinished>(), hasLength(1));
    });

    test(
      'counts items the source could not read, and stores the rest',
      () async {
        sourceLibrary(10).forEach(source.put);
        source.unreadable.addAll([
          MediaId.mediaStore(900),
          MediaId.mediaStore(901),
        ]);

        final result = await scanResult();

        expect(result.skipped, 2);
        expect(result.added, 10);
        expect(await storedIds(), hasLength(10));
      },
    );

    test('an empty library finishes with nothing written', () async {
      final result = await scanResult();

      expect(result.added + result.removed, 0);
      expect(writes.statements, 0);
    });
  });

  group('rescan (AC2)', () {
    setUp(() async {
      sourceLibrary(25).forEach(source.put);
      await scan();
      writes.reset();
    });

    test('with no changes writes nothing', () async {
      final result = await scanResult();

      expect(writes.statements, 0);
      expect(writes.batches, 0);
      expect(result.changed, isFalse);
      expect(result.full, isFalse);
      expect(await storedTracks(), sorted(source.tracks));
    });

    test(
      'reads only new items and items whose DATE_MODIFIED changed',
      () async {
        source.put(sourceTrack(26, album: 12));
        source.put(
          sourceTrack(
            3,
            title: 'Paper Lanterns',
          ).copyWith(dateModified: libraryStart.add(const Duration(days: 2))),
        );

        final result = await scanResult();

        expect(source.baselines.last.dateModified, hasLength(25));
        expect(source.delivered.last.map((id) => id.sourceId), ['3', '26']);
        expect(
          (result.added, result.updated, result.unchanged, result.removed),
          (1, 1, 0, 0),
        );
        expect(result.full, isFalse);
        expect(
          (await tracks.byId(MediaId.mediaStore(3)))!.title,
          'Paper Lanterns',
        );
        expect(await storedTracks(), sorted(source.tracks));
      },
    );

    test(
      'an existing track whose tags were edited is picked up (owner review)',
      () async {
        // A tag editor rewrote the file: DATE_ADDED stays (the oldest track
        // in the library), DATE_MODIFIED moves on.
        final before = source.tracks.firstWhere((t) => t.id.sourceId == '1');
        final edited = sourceTrack(
          1,
          title: 'Harbour Lights (2026 edit)',
          artistName: 'Mira Solanke',
          genre: 'Folk',
          year: 2026,
          dateModified: before.dateModified.add(const Duration(days: 30)),
        );
        expect(edited.dateAdded, before.dateAdded);
        source.put(edited);

        final result = await scanResult();

        expect(source.delivered.last, [edited.id]);
        expect((result.updated, result.added, result.removed), (1, 0, 0));
        expect(await tracks.byId(edited.id), edited);
        expect((await DriftGenreRepository(db).all()).toSet(), {
          const Genre(name: 'Folk', trackCount: 1),
          const Genre(name: 'Indie', trackCount: 24),
        });
        // And the scan after that has nothing left to read.
        writes.reset();
        final again = await scanResult();
        expect(source.delivered.last, isEmpty);
        expect(again.changed, isFalse);
        expect(writes.statements, 0);
      },
    );

    test('a value the file no longer has is cleared', () async {
      source.put(
        sourceTrack(
          5,
          genre: null,
          year: null,
        ).copyWith(dateModified: libraryStart.add(const Duration(days: 1))),
      );

      await scan();

      final stored = (await tracks.byId(MediaId.mediaStore(5)))!;
      expect(stored.genre, isNull);
      expect(stored.year, isNull);
    });

    test(
      'a deleted file disappears, and its album and folder with it',
      () async {
        for (var id = 21; id <= 25; id++) {
          source.remove(MediaId.mediaStore(id));
        }

        final result = await scanResult();

        expect(result.removed, 5);
        expect(await storedIds(), {for (var id = 1; id <= 20; id++) id});
        expect(
          await DriftAlbumRepository(db).byId(MediaId.mediaStore(12)),
          isNull,
        );
        expect(
          await DriftFolderRepository(db)
              .byPath('external_primary/Music/Artist 1/Album 12'),
          isNull,
        );
        expect(
          (await DriftArtistRepository(db).byId(MediaId.mediaStore(1)))!
              .albumCount,
          2,
        );
      },
    );

    test(
      'a removed track keeps its edits and lyrics, and gets them back',
      () async {
        final id = MediaId.mediaStore(7);
        final edited = DateTime.utc(2026, 11, 1);
        await tracks.saveOverride(
          TagOverride(trackId: id, title: 'Edited title', updatedAt: edited),
        );
        final lyrics = DriftLyricsCacheRepository(db);
        final entry = LyricsCacheEntry(
          trackId: id,
          kind: LyricsKind.plain,
          text: 'la la',
          trackModifiedAt: libraryStart,
          cachedAt: edited,
        );
        await lyrics.save(entry);
        final original = source.tracks.firstWhere((t) => t.id == id);

        source.remove(id);
        await scan();
        expect(await tracks.byId(id), isNull);
        expect(await tracks.overrideFor(id), isNotNull);
        expect(await lyrics.forTrack(id), entry);

        source.put(original);
        await scan();
        expect((await tracks.byId(id))!.title, 'Edited title');
      },
    );

    test('an item back with its old dates is found', () async {
      // A memory card taken out (its tracks removed by a scan), then put
      // back: the items return with the dates they had.
      final card = [
        for (final t in source.tracks)
          if (t.id.sourceId == '4') t,
      ];
      source.remove(card.single.id);
      await scan();
      source.put(card.single);
      writes.reset();

      final result = await scanResult();

      expect(source.delivered.last, [card.single.id]);
      expect(result.full, isFalse);
      expect(result.added, 1);
      expect(await storedTracks(), sorted(source.tracks));
    });

    test('full: true reads every item and still writes nothing', () async {
      final result = await scanResult(full: true);

      expect(source.baselines.last.isEmpty, isTrue);
      expect(result.full, isTrue);
      expect(result.unchanged, 25);
      expect(writes.statements, 0);
    });

    // WI-052: a scan that changes no track keeps the collections as they
    // are, unless a scan stopped between writing tracks and rebuilding
    // them (it leaves the `#collections-pending` mark).
    test('collections left behind by a stopped scan are repaired even when '
        'no track changed', () async {
      await db.delete(db.albums).go();
      await db
          .into(db.libraryScanMarks)
          .insert(
            const LibraryScanMarkRow(
              volume: '#collections-pending',
              version: '',
              generation: 0,
            ),
          );
      writes.reset();

      final result = await scanResult();

      expect(result.changed, isFalse);
      expect(await DriftAlbumRepository(db).all(), hasLength(3));
      expect(writes.batches, 1);
      expect(await db.select(db.libraryScanMarks).get(), isEmpty);
    });

    test('a scan that changes no track does not rebuild the collections '
        '(WI-052)', () async {
      await db.delete(db.albums).go();
      writes.reset();

      final result = await scanResult();

      expect(result.changed, isFalse);
      expect(await DriftAlbumRepository(db).all(), isEmpty);
      expect(writes.statements, 0);
    });

    test('a scan stopped after writing tracks leaves the collections '
        'pending; the next scan rebuilds them (WI-052)', () async {
      for (var i = 26; i <= 40; i++) {
        source.put(sourceTrack(i));
      }
      source
        ..batchSize = 5
        ..failBeforeBatch = 2;
      scanner = LibraryScanner(db, source, artwork: artwork, writeBatchSize: 5);
      await expectLater(scan(), throwsA(isA<MusicSourceException>()));
      expect(
        [for (final m in await db.select(db.libraryScanMarks).get()) m.volume],
        ['#collections-pending'],
      );

      source.failBeforeBatch = null;
      final result = await scanResult();

      expect(result.added, 5);
      expect(await db.select(db.libraryScanMarks).get(), isEmpty);
      expect(
        await DriftAlbumRepository(db).all(),
        hasLength({for (final t in source.tracks) t.albumId}.length),
      );
    });
  });

  test('dates are compared per item, so a wrong clock hides nothing', () async {
    // A file dated in the future, later replaced by a copy dated earlier.
    final future = DateTime.utc(2031, 1, 1);
    source
      ..put(sourceTrack(1))
      ..put(sourceTrack(2, dateAdded: future));
    await scan();
    source.put(sourceTrack(2, title: 'Older copy', dateAdded: libraryStart));

    final result = await scanResult();

    expect(source.delivered.last.map((id) => id.sourceId), ['2']);
    expect(result.updated, 1);
    expect((await tracks.byId(MediaId.mediaStore(2)))!.title, 'Older copy');
  });

  group('generations (Android 11+)', () {
    Future<List<LibraryScanMarkRow>> marks() =>
        db.select(db.libraryScanMarks).get();

    setUp(() async {
      source.generations = true;
      sourceLibrary(25).forEach(source.put);
      await scan();
      writes.reset();
    });

    test('a completed scan keeps the volume mark', () async {
      expect(await marks(), [
        const LibraryScanMarkRow(
          volume: FakeMusicSource.volume,
          version: 'v1',
          generation: 25,
        ),
      ]);
    });

    test('a rescan with no changes reads and writes nothing', () async {
      final result = await scanResult();

      expect(source.delivered.last, isEmpty);
      expect(result.changed, isFalse);
      expect(writes.statements, 0);
    });

    test('an edit that keeps the file date is picked up', () async {
      final kept = source.tracks.firstWhere((t) => t.id.sourceId == '4');
      source.put(sourceTrack(4, title: 'Same date, new title'));
      expect(
        source.tracks.firstWhere((t) => t.id == kept.id).dateModified,
        kept.dateModified,
      );

      final result = await scanResult();

      expect(source.delivered.last, [kept.id]);
      expect(result.updated, 1);
      expect((await tracks.byId(kept.id))!.title, 'Same date, new title');
      expect((await marks()).single.generation, 26);
    });

    test('without generations, that edit waits for a full scan', () async {
      source.generations = false;
      source.put(sourceTrack(4, title: 'Same date, new title'));

      expect((await scanResult()).updated, 0);
      expect((await scanResult(full: true)).updated, 1);
    });

    test('a moved file (new folder, same date) is picked up', () async {
      source.put(sourceTrack(9, folderPath: 'external_primary/Music/Moved'));

      await scan();

      expect(
        (await tracks.byId(MediaId.mediaStore(9)))!.folderPath,
        'external_primary/Music/Moved',
      );
      expect(
        await DriftFolderRepository(db).byPath('external_primary/Music/Moved'),
        const Folder(path: 'external_primary/Music/Moved', trackCount: 1),
      );
    });

    test(
      'a rebuilt index compares dates only (WI-052) and writes only the mark',
      () async {
        source.version = 'v2';

        final result = await scanResult();

        expect(source.delivered.last, isEmpty);
        expect(result.changed, isFalse);
        expect(writes.statements, 1);
        expect((await marks()).single.version, 'v2');
      },
    );

    test(
      'a failed scan keeps the old mark; the next scan reads the change',
      () async {
        source
          ..put(sourceTrack(4, title: 'Same date, new title'))
          ..sendEnd = false;
        scanner = LibraryScanner(
          db,
          source,
          artwork: artwork,
          writeBatchSize: 100,
        );

        await expectLater(scan(), throwsA(isA<MusicSourceException>()));
        // WI-052: beside the old mark, the stopped scan (it wrote the
        // track) left the collections pending.
        expect(
          {for (final m in await marks()) m.volume: m.generation},
          {FakeMusicSource.volume: 25, '#collections-pending': 0},
        );

        source.sendEnd = true;
        await scan();
        expect((await marks()).single.generation, 26);
        expect(
          (await tracks.byId(MediaId.mediaStore(4)))!.title,
          'Same date, new title',
        );
      },
    );

    test('a volume no longer reported loses its mark', () async {
      source.generations = false;

      await scan();

      expect(await marks(), isEmpty);
    });
  });

  group('ReplayGain (WI-042)', () {
    const gain = ReplayGain(
      trackGainDb: -6.5,
      trackPeak: 0.95,
      albumGainDb: -7.25,
      albumPeak: 0.99,
    );

    test('the gain a track comes with is stored and read back', () async {
      final library = sourceLibrary(3);
      source
        ..put(library[0].copyWith(replayGain: gain))
        ..put(library[1])
        ..put(
          library[2].copyWith(replayGain: const ReplayGain(trackGainDb: 2)),
        );

      await scan();

      expect((await storedTracks()).map((t) => t.replayGain), [
        gain,
        ReplayGain.none,
        const ReplayGain(trackGainDb: 2),
      ]);
      final rows = await db.select(db.tracks).get();
      expect(rows.every((r) => r.replayGainRead), isTrue);
    });

    test('after the v6 migration, the next scan reads every unchanged track '
        'once for its tags, then never again', () async {
      final library = sourceLibrary(4);
      library.forEach(source.put);
      await scan();
      // What the v6 migration leaves: the tracks stored before, tags unread.
      await db.customStatement('UPDATE tracks SET replay_gain_read = 0');
      // The files did not change; the scan now finds their tags.
      for (final track in library) {
        source.put(track.copyWith(replayGain: gain));
      }

      final first = await scanResult();

      expect(source.delivered.last, [for (final t in library) t.id]);
      expect(first.updated, 4);
      expect(
        (await storedTracks()).map((t) => t.replayGain),
        List.filled(4, gain),
      );
      expect(
        (await db.select(db.tracks).get()).every((r) => r.replayGainRead),
        isTrue,
      );

      writes.reset();
      final second = await scanResult();
      expect(source.delivered.last, isEmpty);
      expect(second.changed, isFalse);
      expect(writes.statements, 0);
    });

    test('a track whose tags were read is not read again for them', () async {
      final library = sourceLibrary(2);
      library.forEach(source.put);
      await scan();
      await db.customStatement(
        "UPDATE tracks SET replay_gain_read = 0 WHERE id = '${library[1].id.value}'",
      );

      await scan();

      expect(source.delivered.last, [library[1].id]);
      expect(source.baselines.last.gainUnread, {library[1].id});
    });
  });

  group('permission (AC3)', () {
    test('limited: scans what it can see and reports limited', () async {
      sourceLibrary(5).forEach(source.put);
      source.access = MusicAccess.limited;

      final result = await scanResult();

      expect(result.access, MusicAccess.limited);
      expect(await storedIds(), hasLength(5));
    });

    test('denied on an empty library: nothing read or written', () async {
      sourceLibrary(5).forEach(source.put);
      source.access = MusicAccess.denied;

      final events = await scan();

      expect(events, hasLength(1));
      expect((events.single as ScanFinished).result.access, MusicAccess.denied);
      expect(source.baselines, isEmpty);
      expect(writes.statements, 0);
    });

    test(
      'denied after an earlier scan is revoked, and the library is kept',
      () async {
        sourceLibrary(5).forEach(source.put);
        await scan();
        source.access = MusicAccess.denied;
        writes.reset();

        final result = await scanResult();

        expect(result.access, MusicAccess.revoked);
        expect(result.changed, isFalse);
        expect(source.baselines, hasLength(1));
        expect(writes.statements, 0);
        expect(await storedIds(), hasLength(5));
      },
    );

    test('a source that reports revoked itself is passed through', () async {
      source.access = MusicAccess.revoked;

      expect(await scanner.checkAccess(), MusicAccess.revoked);
      expect((await scanResult()).access, MusicAccess.revoked);
    });

    test(
      'access given back after revoked: the rescan changes nothing',
      () async {
        sourceLibrary(5).forEach(source.put);
        await scan();
        source.access = MusicAccess.denied;
        await scan();
        source.access = MusicAccess.granted;
        writes.reset();

        final result = await scanResult();

        expect(result.access, MusicAccess.granted);
        expect(result.changed, isFalse);
        expect(writes.statements, 0);
      },
    );

    test('checkAccess reports the four results as distinct values', () async {
      final seen = <MusicAccess>{};
      source.access = MusicAccess.granted;
      seen.add(await scanner.checkAccess());
      source.access = MusicAccess.limited;
      seen.add(await scanner.checkAccess());
      source.access = MusicAccess.denied;
      seen.add(await scanner.checkAccess());
      source
        ..access = MusicAccess.granted
        ..put(sourceTrack(1));
      await scan();
      source.access = MusicAccess.denied;
      seen.add(await scanner.checkAccess());

      expect(seen, MusicAccess.values.toSet());
    });

    test(
      'requestAccess asks the source and maps its answer the same way',
      () async {
        source
          ..access = MusicAccess.denied
          ..answerOnRequest = MusicAccess.granted;
        expect(await scanner.requestAccess(), MusicAccess.granted);
        expect(source.requestCount, 1);

        source.put(sourceTrack(1));
        await scan();
        source.answerOnRequest = MusicAccess.denied;
        expect(await scanner.requestAccess(), MusicAccess.revoked);
      },
    );
  });

  group('failures', () {
    test(
      'a source error keeps the batches written and removes nothing',
      () async {
        sourceLibrary(30).forEach(source.put);
        await scan();
        for (var id = 1; id <= 5; id++) {
          source.remove(MediaId.mediaStore(id));
        }
        sourceLibrary(200, first: 100).forEach(source.put);
        source
          ..batchSize = 50
          ..failBeforeBatch = 2;
        scanner = LibraryScanner(
          db,
          source,
          artwork: artwork,
          writeBatchSize: 50,
        );

        await expectLater(scan(), throwsA(isA<MusicSourceException>()));

        final ids = await storedIds();
        final added = ids.where((id) => id >= 100).toList()..sort();
        expect(ids.containsAll([for (var id = 1; id <= 30; id++) id]), isTrue);
        // A prefix of the delivery order (ascending id).
        expect(added, isNotEmpty);
        expect(added, [for (var id = 100; id < 100 + added.length; id++) id]);

        source.failBeforeBatch = null;
        final result = await scanResult();
        expect(result.removed, 5);
        expect(await storedTracks(), sorted(source.tracks));
      },
    );

    test(
      'a scan that ends without listing its items removes nothing',
      () async {
        sourceLibrary(10).forEach(source.put);
        await scan();
        source
          ..remove(MediaId.mediaStore(1))
          ..sendEnd = false;

        await expectLater(scan(), throwsA(isA<MusicSourceException>()));

        expect(await storedIds(), hasLength(10));
      },
    );

    test(
      'cancelling part-way keeps what was written; the next scan finishes',
      () async {
        sourceLibrary(300).forEach(source.put);
        source.batchSize = 50;
        scanner = LibraryScanner(
          db,
          source,
          artwork: artwork,
          writeBatchSize: 50,
        );

        final events = <ScanEvent>[];
        final stopped = Completer<void>();
        late StreamSubscription<ScanEvent> subscription;
        subscription = scanner.scan().listen((event) {
          events.add(event);
          if (events.length == 3) stopped.complete(subscription.cancel());
        });
        await stopped.future;

        expect(await storedIds(), {for (var id = 1; id <= 150; id++) id});
        expect(await DriftAlbumRepository(db).all(), isEmpty);

        final result = await scanResult();
        expect(result.full, isFalse);
        expect(await storedTracks(), sorted(source.tracks));
        expect(await DriftAlbumRepository(db).all(), hasLength(30));
      },
    );

    test('a second scan while one runs is refused', () async {
      sourceLibrary(10).forEach(source.put);
      final gate = Completer<void>();
      source.beforeBatch = (_) => gate.future;

      final first = scan();
      await expectLater(scan(), throwsStateError);
      gate.complete();

      expect(((await first).last as ScanFinished).result.added, 10);
      source.beforeBatch = null;
      expect(await scan(), isNotEmpty);
    });
  });

  group('artwork', () {
    final album10 = MediaId.mediaStore(10);
    final album11 = MediaId.mediaStore(11);
    final album12 = MediaId.mediaStore(12);

    Future<String?> stored(MediaId album, ArtworkSize size) async {
      final file = await artwork.find(album, size);
      return file == null
          ? null
          : String.fromCharCodes(await file.readAsBytes());
    }

    // Library of 25 tracks: albums 10 (1–10), 11 (11–20), 12 (21–25).
    // Pictures in track 3 (album 10) and tracks 15, 16 (album 11).
    void library() {
      sourceLibrary(25).forEach(source.put);
      source.pictures
        ..[MediaId.mediaStore(3)] = picture('Ten')
        ..[MediaId.mediaStore(15)] = picture('Eleven')
        ..[MediaId.mediaStore(16)] = picture('Eleven, other file');
    }

    // Changes track [id]'s file: a new date, so the next scan reads it.
    void touch(int id) => source.put(
      sourceTrack(
        id,
        album: 10 + (id - 1) ~/ 10,
        dateModified: DateTime.utc(2026, 9, 1, 0, id),
      ),
    );

    test('stores each album artwork in both sizes (AC1)', () async {
      library();

      final result = await scanResult();

      expect(result.artwork, 2);
      // BUG-017: the albums whose covers screens load again.
      expect(result.artworkChanged, {album10.value, album11.value});
      expect(await stored(album10, ArtworkSize.small), 'Ten small');
      expect(await stored(album10, ArtworkSize.large), 'Ten large');
      // The album's first file with a picture.
      expect(await stored(album11, ArtworkSize.large), 'Eleven large');
      expect(await artwork.find(album12, ArtworkSize.small), isNull);
    });

    test('storage full (WI-052): the scan goes on without artwork and '
        'counts it', () async {
      library();
      final taken = File('${temp.path}/full');
      await taken.writeAsString('not a folder');
      scanner = LibraryScanner(
        db,
        source,
        artwork: ArtworkCache(Directory(taken.path)),
      );

      final result = await scanResult();

      expect(result.added, 25);
      expect((result.artwork, result.artworkNotStored), (0, 2));
      expect(await storedTracks(), sorted(source.tracks));
    });

    test('artwork is stored before the tracks of its batch', () async {
      library();
      final spy = _SpyArtworkCache(temp, db);
      scanner = LibraryScanner(db, source, artwork: spy, writeBatchSize: 1);

      await scan();

      expect(spy.tracksStoredAtPut, {album10: 0, album11: 0});
    });

    test('a rescan with no changes stores no artwork (AC2)', () async {
      library();
      await scan();
      final spy = _SpyArtworkCache(temp, db);
      scanner = LibraryScanner(db, source, artwork: spy);
      writes.reset();

      final result = await scanResult();

      expect(result.artwork, 0);
      expect(result.artworkChanged, isEmpty);
      expect(spy.tracksStoredAtPut, isEmpty);
      expect(writes.statements, 0);
      expect(await stored(album10, ArtworkSize.small), 'Ten small');
    });

    test('an edited file brings its album new artwork', () async {
      library();
      await scan();
      source.pictures[MediaId.mediaStore(3)] = picture('Ten, new');
      touch(3);

      final result = await scanResult();

      expect((result.updated, result.artwork), (1, 1));
      expect(result.artworkChanged, {album10.value});
      expect(await stored(album10, ArtworkSize.large), 'Ten, new large');
    });

    test('an incremental scan keeps artwork the files it read lack; '
        'a full scan removes it', () async {
      library();
      await scan();
      source.pictures.remove(MediaId.mediaStore(3));
      touch(3);

      expect((await scanResult()).artwork, 0);
      // Only track 3 was read; the album's other files may have a picture.
      expect(await stored(album10, ArtworkSize.small), 'Ten small');

      final full = await scanResult(full: true);

      expect(full.artwork, 1);
      // Album 11's stored again; album 10's removed (BUG-017); album 12
      // never had any.
      expect(full.artworkChanged, {album10.value, album11.value});
      expect(await artwork.find(album10, ArtworkSize.small), isNull);
      expect(await artwork.find(album10, ArtworkSize.large), isNull);
      expect(await stored(album11, ArtworkSize.small), 'Eleven small');
    });

    test('the artwork of an album that is gone is removed', () async {
      library();
      await scan();
      for (var id = 11; id <= 20; id++) {
        source.remove(MediaId.mediaStore(id));
      }

      final result = await scanResult();

      expect(result.removed, 10);
      expect(result.artworkChanged, {album11.value});
      expect(await artwork.find(album11, ArtworkSize.small), isNull);
      expect(await artwork.find(album11, ArtworkSize.large), isNull);
      expect(await stored(album10, ArtworkSize.small), 'Ten small');
    });

    test('a scan stopped part-way keeps the artwork it stored; the next '
        'scan stores the rest', () async {
      library();
      source
        ..batchSize = 10
        ..failBeforeBatch = 1;
      // Batch 0's tracks are written before the failure.
      scanner = LibraryScanner(
        db,
        source,
        artwork: artwork,
        writeBatchSize: 10,
      );

      await expectLater(scan(), throwsA(isA<MusicSourceException>()));
      expect(await stored(album10, ArtworkSize.small), 'Ten small');
      expect(await artwork.find(album11, ArtworkSize.small), isNull);

      source.failBeforeBatch = null;
      final result = await scanResult();

      // Only tracks 11–25 are read again.
      expect((result.added, result.artwork), (15, 1));
      expect(await stored(album11, ArtworkSize.small), 'Eleven small');
    });

    test('without access nothing is stored or removed', () async {
      library();
      await scan();
      source.access = MusicAccess.denied;

      final result = await scanResult(full: true);

      expect(result.access, MusicAccess.revoked);
      expect(await stored(album10, ArtworkSize.small), 'Ten small');
    });
  });
}

/// Records, for every album it stores artwork for, how many of the album's
/// tracks the database held at that moment.
class _SpyArtworkCache extends ArtworkCache {
  _SpyArtworkCache(super.root, this._db);

  final AppDatabase _db;
  final Map<MediaId, int> tracksStoredAtPut = {};

  @override
  Future<bool> put(MediaId albumId, SourceArtwork artwork) async {
    final rows = await (_db.select(
      _db.tracks,
    )..where((t) => t.albumId.equals(albumId.value))).get();
    tracksStoredAtPut[albumId] = rows.length;
    return super.put(albumId, artwork);
  }
}
