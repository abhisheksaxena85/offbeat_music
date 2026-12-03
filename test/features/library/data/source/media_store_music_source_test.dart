import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show ApplyInterceptor;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/data/drift_track_repository.dart';
import 'package:offbeat_music/features/library/data/source/artwork_cache.dart';
import 'package:offbeat_music/features/library/data/source/library_scanner.dart';
import 'package:offbeat_music/features/library/data/source/media_store_music_source.dart';
import 'package:offbeat_music/features/library/data/source/music_source.dart';
import 'package:offbeat_music/features/library/domain/lyrics_cache_entry.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/replay_gain.dart';
import 'package:offbeat_music/features/library/domain/track.dart';

import 'fake_music_source.dart' show WriteCounter;

/// The Kotlin plugin's side of `offbeat/music_library`, in memory, with
/// fictional rows shaped like the plugin's answers.
class FakeMediaStorePlatform {
  FakeMediaStorePlatform({this.apiLevel = 36});

  /// Which columns exist: volumes from 29, generations from 30.
  final int apiLevel;

  String access = 'granted';
  String? answerOnRequest;

  /// What `openSettings` answers (WI-026).
  bool settingsOpen = true;

  /// Rows by `_ID`, as `readItems` returns them.
  final Map<int, Map<String, Object?>> rows = {};
  final Map<int, int> generationOf = {};
  int generation = 0;
  String version = 'v1';

  /// When set, `listItems` / `readItems` fail with this error code.
  String? failWith;

  /// Ids deleted between `listItems` and `readItems`.
  final Set<int> vanishBeforeRead = {};

  /// The genre tag MediaMetadataRetriever reads from each file, by `_ID`.
  final Map<int, String> fileGenres = {};

  /// The year (or date) tag MediaMetadataRetriever reads, by `_ID`.
  final Map<int, String> fileYears = {};

  /// The ReplayGain tag texts read from each file's bytes, by `_ID`
  /// (WI-042).
  final Map<int, Map<String, String>> fileGains = {};

  /// The WAV tag texts read from each WAV file, by `_ID` (WI-057).
  final Map<int, Map<String, String>> fileWavTags = {};

  /// Ids whose file has an embedded picture ([pictureBytes]).
  final Set<int> pictures = {};

  /// Sidecar `.lrc` text, by `_ID`.
  final Map<int, String> sidecars = {};

  final List<MethodCall> calls = [];

  /// The picture of file [id] scaled to [edge], as the plugin would send it.
  static Uint8List pictureBytes(int id, int edge) =>
      Uint8List.fromList('picture $id @$edge'.codeUnits);

  void put(Map<String, Object?> row) {
    final id = row['id']! as int;
    rows[id] = row;
    generationOf[id] = ++generation;
  }

  Future<Object?> handle(MethodCall call) async {
    calls.add(call);
    switch (call.method) {
      case 'checkAccess':
        return access;
      case 'requestAccess':
        access = answerOnRequest ?? access;
        return access;
      case 'openSettings':
        if (failWith != null) throw PlatformException(code: failWith!);
        return settingsOpen;
      case 'listItems':
        if (failWith != null) throw PlatformException(code: failWith!);
        final ids = rows.keys.toList()..sort();
        return {
          'ids': Int64List.fromList(ids),
          'dateModified': Int64List.fromList([
            for (final id in ids) (rows[id]!['dateModified'] as int?) ?? 0,
          ]),
          if (apiLevel >= 29) ...{
            'volumes': ['external_primary'],
            'volumeIndex': Int32List(ids.length),
          },
          if (apiLevel >= 30) ...{
            'generations': Int64List.fromList([
              for (final id in ids) generationOf[id]!,
            ]),
            'marks': {
              'external_primary': {
                'version': version,
                'generation': generation,
              },
            },
          },
        };
      case 'readItems':
        if (failWith != null) throw PlatformException(code: failWith!);
        final ids = (call.arguments as Map)['ids'] as Int64List;
        return [
          for (final id in ids)
            if (rows[id] != null && !vanishBeforeRead.contains(id))
              // No GENRE column below API 30: the key is absent.
              apiLevel >= 30 ? rows[id] : ({...rows[id]!}..remove('genre')),
        ];
      case 'readFiles':
        final arguments = call.arguments as Map;
        final ids = arguments['ids'] as Int64List;
        final genre = (arguments['genre'] as Int64List).toSet();
        final year = (arguments['year'] as Int64List).toSet();
        final gain = (arguments['gain'] as Int64List).toSet();
        final wav = (arguments['wav'] as Int64List).toSet();
        final groups = arguments['artworkGroups'] as Int64List;
        final sizes = arguments['sizes'] as Int32List;
        final groupsDone = <int>{};
        final answers = <Map<String, Object?>>[];
        for (var i = 0; i < ids.length; i++) {
          final id = ids[i];
          final wantPicture = groups[i] >= 0 && !groupsDone.contains(groups[i]);
          final answer = <String, Object?>{
            if (genre.contains(id) && fileGenres[id] != null)
              'genre': fileGenres[id],
            if (year.contains(id) && fileYears[id] != null)
              'year': fileYears[id],
            if (gain.contains(id) && fileGains[id] != null)
              'gain': fileGains[id],
            if (wav.contains(id) && fileWavTags[id] != null)
              'wav': fileWavTags[id],
            if (wantPicture && pictures.contains(id))
              'artwork': [for (final edge in sizes) pictureBytes(id, edge)],
          };
          if (answer.containsKey('artwork')) groupsDone.add(groups[i]);
          if (answer.isNotEmpty) answers.add({'id': id, ...answer});
        }
        return answers;
      case 'readLyrics':
        return sidecars[(call.arguments as Map)['id']];
    }
    throw MissingPluginException(call.method);
  }

  List<List<int>> get readPages => [
    for (final call in calls)
      if (call.method == 'readItems')
        ((call.arguments as Map)['ids'] as Int64List).toList(),
  ];

  /// The ids whose ReplayGain tags each `readFiles` call asked for.
  List<List<int>> get gainReads => [
    for (final call in calls)
      if (call.method == 'readFiles')
        ((call.arguments as Map)['gain'] as Int64List).toList(),
  ];

  /// The ids each `readFiles` call asked to read as WAV files (WI-057).
  List<List<int>> get wavReads => [
    for (final call in calls)
      if (call.method == 'readFiles')
        ((call.arguments as Map)['wav'] as Int64List).toList(),
  ];

  /// The `readFiles` calls, each as `[ids, genre ids, year ids, artwork
  /// groups]`.
  List<List<List<int>>> get fileReads => [
    for (final call in calls)
      if (call.method == 'readFiles')
        [
          for (final key in const ['ids', 'genre', 'year', 'artworkGroups'])
            ((call.arguments as Map)[key] as Int64List).toList(),
        ],
  ];
}

/// A fictional row as the plugin sends it on API 36.
Map<String, Object?> mediaStoreRow(
  int id, {
  String title = 'Low Tide',
  String? artist = 'Mira Solanke',
  int albumId = 30,
  String? genre = 'Folk',
  int dateModified = 1780300000,
}) => {
  'id': id,
  'uri': 'content://media/external_primary/audio/media/$id',
  'title': title,
  'displayName': 'Low Tide $id.mp3',
  'artist': artist,
  'artistId': 3,
  'album': 'Harbour Lights',
  'albumId': albumId,
  'albumArtist': artist,
  'genre': genre,
  'track': 1000 + id,
  'discNumber': '1/1',
  'year': 2025,
  'duration': 183000,
  'volume': 'external_primary',
  'relativePath': 'Music/Mira Solanke/Harbour Lights/',
  'mimeType': 'audio/mpeg',
  'size': 4400000,
  'bitrate': 192000,
  'sampleRate': 44100,
  'bitsPerSample': 16,
  'dateAdded': 1780200000,
  'dateModified': dateModified,
};

/// A fictional WAV row as the plugin sends it on API 36 (WI-057): Android
/// reads no WAV tags, so the title is the file name, the artist unknown
/// (one artist id for all such files) and the album the folder.
Map<String, Object?> wavRow(
  int id, {
  String folder = 'Harbour Session',
  int albumId = 70,
  String mimeType = 'audio/x-wav',
  String displayName = '',
  int dateModified = 1780300000,
}) => {
  ...mediaStoreRow(id, dateModified: dateModified),
  'title': 'take_$id',
  'displayName': displayName.isEmpty ? 'take_$id.wav' : displayName,
  'artist': '<unknown>',
  'artistId': 99,
  'album': folder,
  'albumId': albumId,
  'albumArtist': null,
  'genre': null,
  'track': null,
  'discNumber': null,
  'year': null,
  'relativePath': 'Music/$folder/',
  'mimeType': mimeType,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(MediaStoreMusicSource.channelName);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late FakeMediaStorePlatform platform;
  late MediaStoreMusicSource source;

  void usePlatform(FakeMediaStorePlatform fake) {
    platform = fake;
    messenger.setMockMethodCallHandler(channel, fake.handle);
  }

  setUp(() {
    usePlatform(FakeMediaStorePlatform());
    source = MediaStoreMusicSource(pageSize: 2);
  });

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  List<Track> tracksOf(List<MusicSourceEvent> events) => [
    for (final event in events.whereType<SourceTracks>()) ...event.tracks,
  ];

  group('access', () {
    test(
      'openSettings asks the plugin and passes its answer on (WI-026)',
      () async {
        expect(await source.openSettings(), isTrue);
        platform.settingsOpen = false;
        expect(await source.openSettings(), isFalse);
        expect(platform.calls.map((c) => c.method), [
          'openSettings',
          'openSettings',
        ]);
        platform.failWith = 'noActivity';
        await expectLater(
          source.openSettings(),
          throwsA(isA<MusicSourceException>()),
        );
      },
    );

    test('maps the plugin answers', () async {
      expect(await source.checkAccess(), MusicAccess.granted);
      platform.access = 'denied';
      expect(await source.checkAccess(), MusicAccess.denied);
      platform.answerOnRequest = 'granted';
      expect(await source.requestAccess(), MusicAccess.granted);
      expect(platform.calls.map((c) => c.method), [
        'checkAccess',
        'checkAccess',
        'requestAccess',
      ]);
    });

    test('an unknown answer or a missing plugin is a source error', () async {
      platform.access = 'maybe';
      await expectLater(
        source.checkAccess(),
        throwsA(isA<MusicSourceException>()),
      );

      messenger.setMockMethodCallHandler(channel, null);
      await expectLater(
        source.checkAccess(),
        throwsA(isA<MusicSourceException>()),
      );
    });
  });

  group('scan', () {
    test('reads every item in pages, then lists them with the mark', () async {
      for (var id = 1; id <= 3; id++) {
        platform.put(mediaStoreRow(id));
      }

      final events = await source.scan().toList();

      expect(platform.readPages, [
        [1, 2],
        [3],
      ]);
      final batches = events.whereType<SourceTracks>().toList();
      expect(batches.map((b) => b.total), [3, 3]);
      expect(tracksOf(events).map((t) => t.id.sourceId), ['1', '2', '3']);
      final end = events.last as SourceScanEnd;
      expect(end.presentIds, {
        for (var id = 1; id <= 3; id++) MediaId.mediaStore(id),
      });
      expect(end.marks, {
        'external_primary': const VolumeMark(version: 'v1', generation: 3),
      });
    });

    test('reads only what the baseline says changed', () async {
      for (var id = 1; id <= 4; id++) {
        platform.put(mediaStoreRow(id));
      }
      final stored = DateTime.fromMillisecondsSinceEpoch(
        1780300000 * 1000,
        isUtc: true,
      );
      final baseline = ScanBaseline(
        dateModified: {
          for (var id = 1; id <= 3; id++) MediaId.mediaStore(id): stored,
        },
        marks: {
          'external_primary': const VolumeMark(version: 'v1', generation: 4),
        },
      );
      // 2: tags edited with a new date. 3: edited, date kept (generation).
      platform
        ..put(mediaStoreRow(2, title: 'Edited', dateModified: 1780400000))
        ..put(mediaStoreRow(3, title: 'Date kept'));

      final events = await source.scan(baseline: baseline).toList();

      expect(platform.readPages, [
        [2, 3],
        [4],
      ]);
      expect(tracksOf(events).map((t) => t.title), [
        'Edited',
        'Date kept',
        'Low Tide',
      ]);
    });

    test('below API 30 an edit with the same date is not read', () async {
      usePlatform(FakeMediaStorePlatform(apiLevel: 29));
      platform.put(mediaStoreRow(1, title: 'Date kept'));
      final baseline = ScanBaseline(
        dateModified: {
          MediaId.mediaStore(1): DateTime.fromMillisecondsSinceEpoch(
            1780300000 * 1000,
            isUtc: true,
          ),
        },
      );

      final events = await source.scan(baseline: baseline).toList();

      expect(platform.readPages, isEmpty);
      expect((events.single as SourceScanEnd).marks, isEmpty);
    });

    test('rows it cannot map, or deleted meanwhile, are skipped', () async {
      platform
        ..put(mediaStoreRow(1))
        ..put({...mediaStoreRow(2), 'albumId': null})
        ..put(mediaStoreRow(3))
        ..vanishBeforeRead.add(3);

      final events = await source.scan().toList();

      final batches = events.whereType<SourceTracks>().toList();
      expect(batches.map((b) => b.skipped).fold(0, (a, b) => a + b), 2);
      expect(tracksOf(events).map((t) => t.id.sourceId), ['1']);
      expect((events.last as SourceScanEnd).presentIds, hasLength(3));
    });

    test('platform errors and malformed listings are source errors', () async {
      platform.failWith = 'noAccess';
      await expectLater(
        source.scan().toList(),
        throwsA(
          isA<MusicSourceException>().having(
            (e) => e.message,
            'message',
            'No access to the music library',
          ),
        ),
      );

      messenger.setMockMethodCallHandler(
        channel,
        (call) async => {
          'ids': Int64List.fromList([1, 2]),
          'dateModified': Int64List.fromList([1]),
        },
      );
      await expectLater(
        source.scan().toList(),
        throwsA(isA<MusicSourceException>()),
      );
    });
  });

  group('with LibraryScanner', () {
    late AppDatabase db;
    late WriteCounter writes;
    late Directory temp;
    late ArtworkCache artwork;

    setUp(() async {
      writes = WriteCounter();
      db = AppDatabase(NativeDatabase.memory().interceptWith(writes));
      temp = await Directory.systemTemp.createTemp('media_store_source_test');
      artwork = ArtworkCache(temp);
    });

    tearDown(() async {
      await db.close();
      await temp.delete(recursive: true);
    });

    Future<ScanResult> scanWith(LibraryScanner scanner) async =>
        ((await scanner.scan().toList()).last as ScanFinished).result;

    for (final api in [29, 36]) {
      test('API $api: an edited track is picked up by the rescan', () async {
        usePlatform(FakeMediaStorePlatform(apiLevel: api));
        for (var id = 1; id <= 5; id++) {
          platform.put(mediaStoreRow(id));
        }
        final scanner = LibraryScanner(db, source, artwork: artwork);
        expect((await scanWith(scanner)).added, 5);
        writes.reset();

        final quiet = await scanWith(scanner);
        expect(quiet.changed, isFalse);
        expect(writes.statements, 0);

        platform.put(
          mediaStoreRow(4, title: 'Low Tide (edit)', dateModified: 1780500000),
        );
        platform.calls.clear();
        final result = await scanWith(scanner);

        expect(platform.readPages, [
          [4],
        ]);
        expect((result.updated, result.added, result.removed), (1, 0, 0));
        final stored = await DriftTrackRepository(db)
            .byId(MediaId.mediaStore(4));
        expect(stored!.title, 'Low Tide (edit)');
      });
    }

    test('WAV songs join their artists by name (ADR-015, WI-057)', () async {
      platform
        ..put(mediaStoreRow(1)) // An MP3 by Mira Solanke: artist ms:3.
        ..put(wavRow(5))
        ..put(wavRow(6))
        ..put(wavRow(7, folder: 'Salt Road', albumId: 71))
        ..put(wavRow(8)) // No tags.
        ..fileWavTags.addAll({
          5: {'artist': 'Mira Solanke', 'album': 'Harbour Session'},
          6: {'artist': 'Marrow & Pine', 'title': 'Glass Harbour'},
          7: {'artist': 'Marrow & Pine'},
        });
      final scanner = LibraryScanner(db, source, artwork: artwork);
      await scanWith(scanner);

      Future<Map<String, String>> artistIdsByTrack() async => {
        for (final row in await db.select(db.tracks).get())
          row.id: row.artistId,
      };
      expect(await artistIdsByTrack(), {
        'ms:1': 'ms:3',
        'ms:5': 'ms:3',
        'ms:6': 'wav:6',
        'ms:7': 'wav:6',
        'ms:8': 'ms:99',
      });
      final artists = {
        for (final row in await db.select(db.artists).get()) row.id: row,
      };
      expect(
        (artists['ms:3']!.name, artists['ms:3']!.trackCount),
        ('Mira Solanke', 2),
      );
      expect(
        (artists['wav:6']!.name, artists['wav:6']!.trackCount),
        ('Marrow & Pine', 2),
      );
      final glass = await DriftTrackRepository(db).byId(MediaId.mediaStore(6));
      expect(
        (glass!.title, glass.artist, glass.artistId),
        ('Glass Harbour', 'Marrow & Pine', MediaId(MediaSource.wav, '6')),
      );

      // A full rescan reads every file again and writes no track.
      final full =
          ((await scanner.scan(full: true).toList()).last as ScanFinished)
              .result;
      expect((full.added, full.updated, full.removed), (0, 0, 0));
      expect(await artistIdsByTrack(), containsPair('ms:7', 'wav:6'));

      // An MP3 by Marrow & Pine arrives: the WAV songs join its artist.
      platform.put({
        ...mediaStoreRow(9),
        'artist': 'Marrow & Pine',
        'artistId': 4,
        'albumArtist': 'Marrow & Pine',
      });
      await scanWith(scanner);
      expect(await artistIdsByTrack(), {
        'ms:1': 'ms:3',
        'ms:5': 'ms:3',
        'ms:6': 'ms:4',
        'ms:7': 'ms:4',
        'ms:8': 'ms:99',
        'ms:9': 'ms:4',
      });
    });

    test('API 29: stores genres from the files and album artwork', () async {
      usePlatform(FakeMediaStorePlatform(apiLevel: 29));
      for (var id = 1; id <= 3; id++) {
        platform.put(mediaStoreRow(id));
      }
      platform
        ..fileGenres.addAll({1: 'Folk', 2: 'Dub'})
        ..pictures.add(2);
      final scanner = LibraryScanner(db, source, artwork: artwork);

      final result = await scanWith(scanner);

      expect((result.added, result.artwork), (3, 1));
      final stored = await DriftTrackRepository(db).all();
      expect(
        {for (final t in stored) t.id.sourceId: t.genre},
        {'1': 'Folk', '2': 'Dub', '3': null},
      );
      final large = await artwork.find(
        MediaId.mediaStore(30),
        ArtworkSize.large,
      );
      expect(
        String.fromCharCodes(await large!.readAsBytes()),
        'picture 2 @1024',
      );

      // Nothing changed: no file is opened again, nothing written.
      platform.calls.clear();
      writes.reset();
      expect((await scanWith(scanner)).changed, isFalse);
      expect(platform.fileReads, isEmpty);
      expect(writes.statements, 0);
    });
  });

  group('per-file pass', () {
    String text(Uint8List bytes) => String.fromCharCodes(bytes);

    test('API 29: the genre comes from the file (no GENRE column)', () async {
      usePlatform(FakeMediaStorePlatform(apiLevel: 29));
      for (var id = 1; id <= 3; id++) {
        platform.put(mediaStoreRow(id));
      }
      platform.fileGenres.addAll({1: 'Folk', 2: ' Dub '});

      final tracks = tracksOf(await source.scan().toList());

      expect(tracks.map((t) => t.genre), ['Folk', 'Dub', null]);
      expect(platform.fileReads.map((r) => r[1]), [
        [1, 2],
        [3],
      ]);
    });

    test('API 30+: a missing genre is not read from the file', () async {
      platform
        ..put(mediaStoreRow(1, genre: null))
        ..put(mediaStoreRow(2))
        ..fileGenres[1] = 'Folk';

      final tracks = tracksOf(await source.scan().toList());

      expect(tracks.map((t) => t.genre), [null, 'Folk']);
      expect(platform.fileReads.expand((r) => r[1]), isEmpty);
    });

    test('the year comes from the file when MediaStore has none', () async {
      platform
        ..put({...mediaStoreRow(1), 'year': null})
        ..put({...mediaStoreRow(2), 'year': 0})
        ..put({...mediaStoreRow(3), 'year': null})
        ..put(mediaStoreRow(4))
        ..fileYears.addAll({
          1: '2001',
          2: '20030415T000000.000Z',
          3: '0000',
          4: '1999',
        });

      final tracks = tracksOf(await source.scan().toList());

      expect(tracks.map((t) => t.year), [2001, 2003, null, 2025]);
      expect(platform.fileReads.map((r) => r[2]), [
        [1, 2],
        [3],
      ]);
    });

    test('artwork: each album once per scan, from its first file with a '
        'picture', () async {
      // Album 30: 1 (no picture), 2, 3. Album 31: 4. Album 32: 5 (none).
      platform
        ..put(mediaStoreRow(1))
        ..put(mediaStoreRow(2))
        ..put(mediaStoreRow(3))
        ..put(mediaStoreRow(4, albumId: 31))
        ..put(mediaStoreRow(5, albumId: 32))
        ..pictures.addAll({2, 3, 4});

      final events = await source.scan().toList();

      final batches = events.whereType<SourceTracks>().toList();
      expect(batches.map((b) => b.albumArtwork.keys), [
        [MediaId.mediaStore(30)],
        [MediaId.mediaStore(31)],
        isEmpty,
      ]);
      final art = batches.first.albumArtwork.values.single;
      expect(text(art.small), 'picture 2 @256');
      expect(text(art.large), 'picture 2 @1024');
      // Page 2: track 3's album was found already, so its picture is not
      // asked for (-1); the file is still opened for its ReplayGain tags.
      expect(platform.fileReads, [
        [
          [1, 2],
          <int>[],
          <int>[],
          [30, 30],
        ],
        [
          [3, 4],
          <int>[],
          <int>[],
          [-1, 31],
        ],
        [
          [5],
          <int>[],
          <int>[],
          [32],
        ],
      ]);
    });

    test('files go in chunks; a later chunk does not ask for albums already '
        'found', () {
      source = MediaStoreMusicSource(pageSize: 10, fileChunk: 2);
      for (var id = 1; id <= 5; id++) {
        platform.put(mediaStoreRow(id, albumId: id <= 4 ? 30 : 31));
      }
      platform.pictures.addAll({1, 5});

      return source.scan().toList().then((events) {
        expect(platform.fileReads.map((r) => r[0]), [
          [1, 2],
          [3, 4],
          [5],
        ]);
        expect(platform.fileReads.map((r) => r[3]), [
          [30, 30],
          [-1, -1],
          [31],
        ]);
        expect(events.whereType<SourceTracks>().single.albumArtwork.keys, [
          MediaId.mediaStore(30),
          MediaId.mediaStore(31),
        ]);
      });
    });

    test('ReplayGain: every file read is asked for its tags, which become '
        'the track\'s replayGain (WI-042)', () async {
      platform
        ..put(mediaStoreRow(1))
        ..put(mediaStoreRow(2))
        ..put(mediaStoreRow(3))
        ..fileGains.addAll({
          1: {
            'trackGain': '-6.5 dB',
            'trackPeak': '0.95',
            'albumGain': '-7.25 dB',
            'albumPeak': '0.99',
          },
          2: {'r128TrackGain': '-1280'},
          3: {'trackGain': 'not a number'},
        });

      final tracks = tracksOf(await source.scan().toList());

      expect(platform.gainReads.expand((ids) => ids), [1, 2, 3]);
      expect(tracks.map((t) => t.replayGain), [
        const ReplayGain(
          trackGainDb: -6.5,
          trackPeak: 0.95,
          albumGainDb: -7.25,
          albumPeak: 0.99,
        ),
        const ReplayGain(trackGainDb: 0),
        ReplayGain.none,
      ]);
    });

    test('a malformed readFiles answer is a source error', () async {
      platform.put(mediaStoreRow(1));
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method != 'readFiles') return platform.handle(call);
        return [
          {
            'id': 1,
            'artwork': [Uint8List(1)],
          },
        ];
      });

      await expectLater(
        source.scan().toList(),
        throwsA(isA<MusicSourceException>()),
      );
    });

    test('artwork() reads one file on demand', () async {
      platform.pictures.add(7);

      final large = await source.artwork(
        MediaId.mediaStore(7),
        ArtworkSize.large,
      );

      expect(text(large!), 'picture 7 @1024');
      expect(platform.fileReads.single, [
        [7],
        <int>[],
        <int>[],
        [0],
      ]);
      expect(
        await source.artwork(MediaId.mediaStore(8), ArtworkSize.small),
        isNull,
      );
    });

    test('lyrics() reads the sidecar .lrc and classifies it', () async {
      platform.sidecars
        ..[1] = '[ti:Low Tide]\r\n[00:01.50] Salt on the rail\r\n'
        ..[2] = 'Salt on the rail';

      final synced = await source.lyrics(MediaId.mediaStore(1));
      expect(synced.kind, LyricsKind.synced);
      expect(synced.text, '[ti:Low Tide]\n[00:01.50] Salt on the rail');
      expect(
        (await source.lyrics(MediaId.mediaStore(2))).kind,
        LyricsKind.plain,
      );
      expect(await source.lyrics(MediaId.mediaStore(3)), SourceLyrics.none);
      expect(platform.calls.map((c) => [c.method, c.arguments]), [
        [
          'readLyrics',
          {'id': 1},
        ],
        [
          'readLyrics',
          {'id': 2},
        ],
        [
          'readLyrics',
          {'id': 3},
        ],
      ]);
    });

    test('emulateSdk is sent as maxSdk to the listing and the reads', () async {
      platform.put(mediaStoreRow(1));
      await source.scan().toList();
      expect(platform.calls.first.arguments, isEmpty);
      expect((platform.calls[1].arguments as Map).containsKey('maxSdk'), false);

      platform.calls.clear();
      source = MediaStoreMusicSource(emulateSdk: 29);
      await source.scan().toList();

      expect(platform.calls.first.method, 'listItems');
      expect(platform.calls.first.arguments, {'maxSdk': 29});
      expect((platform.calls[1].arguments as Map)['maxSdk'], 29);
    });
  });

  group('WAV tags (WI-057)', () {
    test("only WAV files are read as WAV; their tags go over MediaStore's "
        "and the retriever's values", () async {
      platform
        ..put(mediaStoreRow(1))
        ..put(wavRow(2))
        ..put(wavRow(3, mimeType: 'audio/wav'))
        ..put(
          wavRow(
            4,
            mimeType: 'application/octet-stream',
            displayName: 'TAKE_4.WAV',
          ),
        )
        // The retriever's year loses to the WAV tag.
        ..fileYears[2] = '1999'
        ..fileWavTags.addAll({
          2: {
            'title': 'Glass Harbour',
            'artist': 'The Quiet Lanterns',
            'album': 'Night Ferries',
            'albumArtist': 'Various Lanterns',
            'genre': 'Ambient',
            'year': '2019-04-02',
            'track': '3/9',
            'disc': '2/2',
          },
          3: {'title': '  ', 'album': 'Night Ferries'},
        });

      final tracks = tracksOf(await source.scan().toList());

      expect(platform.wavReads.expand((ids) => ids), [2, 3, 4]);
      final byId = {for (final t in tracks) t.id: t};
      final tagged = byId[MediaId.mediaStore(2)]!;
      expect(
        (
          tagged.title,
          tagged.artist,
          tagged.album,
          tagged.albumArtist,
          tagged.genre,
          tagged.year,
          tagged.trackNumber,
          tagged.discNumber,
        ),
        (
          'Glass Harbour',
          'The Quiet Lanterns',
          'Night Ferries',
          'Various Lanterns',
          'Ambient',
          2019,
          3,
          2,
        ),
      );
      // A provisional artist, regrouped by the scanner (ADR-015); the
      // album stays MediaStore's (one per folder).
      expect(tagged.artistId, MediaId(MediaSource.wav, '2'));
      expect(tagged.albumId, MediaId.mediaStore(70));

      // A blank title keeps MediaStore's; no artist tag keeps its artist.
      final partial = byId[MediaId.mediaStore(3)]!;
      expect(
        (partial.title, partial.artist, partial.artistId, partial.album),
        ('take_3', '', MediaId.mediaStore(99), 'Night Ferries'),
      );
      // No tags: as before WI-057.
      final untagged = byId[MediaId.mediaStore(4)]!;
      expect(
        (untagged.title, untagged.artist, untagged.album),
        ('take_4', '', 'Harbour Session'),
      );
      final mp3 = byId[MediaId.mediaStore(1)]!;
      expect((mp3.title, mp3.artistId), ('Low Tide', MediaId.mediaStore(3)));
    });

    test("an artist MediaStore already gives keeps MediaStore's id; zero "
        'and blank numbers are left out', () async {
      platform
        ..put({...wavRow(5), 'artist': 'Mira Solanke', 'artistId': 3})
        ..fileWavTags[5] = {
          'artist': 'Mira Solanke',
          'albumArtist': 'Mira Solanke',
          'track': '0',
          'disc': '',
          'year': '0000',
        };

      final track = tracksOf(await source.scan().toList()).single;

      expect(
        (
          track.artistId,
          track.albumArtist,
          track.trackNumber,
          track.discNumber,
          track.year,
        ),
        (MediaId.mediaStore(3), null, null, null, null),
      );
    });

    test('isWavFile: by MIME type, else by file name', () {
      Track track(String? mime, String? name) => trackFromMediaStore({
        ...mediaStoreRow(1),
        'mimeType': mime,
        'displayName': name,
      })!;
      expect(isWavFile(track('audio/x-wav', 'a.bin')), isTrue);
      expect(isWavFile(track('AUDIO/WAV', null)), isTrue);
      expect(isWavFile(track('audio/vnd.wave', null)), isTrue);
      expect(isWavFile(track(null, 'Take 1.Wav')), isTrue);
      expect(isWavFile(track('audio/mpeg', 'a.mp3')), isFalse);
      expect(isWavFile(track(null, 'wav')), isFalse);
    });

    test('artwork() also asks the file as a WAV file', () async {
      await source.artwork(MediaId.mediaStore(7), ArtworkSize.small);
      expect(platform.wavReads.single, [7]);
    });
  });

  group('trackFromMediaStore', () {
    test('maps a full row (API 36)', () {
      final track = trackFromMediaStore(
        mediaStoreRow(7)..['albumArtist'] = 'Various',
      )!;

      expect(track.id, MediaId.mediaStore(7));
      expect(track.uri, 'content://media/external_primary/audio/media/7');
      expect(track.title, 'Low Tide');
      expect(track.artist, 'Mira Solanke');
      expect(track.artistId, MediaId.mediaStore(3));
      expect(track.album, 'Harbour Lights');
      expect(track.albumId, MediaId.mediaStore(30));
      expect(track.albumArtist, 'Various');
      expect(track.genre, 'Folk');
      expect((track.discNumber, track.trackNumber), (1, 7));
      expect(track.year, 2025);
      expect(track.duration, const Duration(milliseconds: 183000));
      expect(
        track.folderPath,
        'external_primary/Music/Mira Solanke/Harbour Lights',
      );
      expect(track.fileName, 'Low Tide 7.mp3');
      expect(track.mimeType, 'audio/mpeg');
      expect(
        (track.sizeBytes, track.bitrate, track.sampleRate, track.bitsPerSample),
        (4400000, 192000, 44100, 16),
      );
      expect(track.dateAdded, DateTime.utc(2026, 5, 31, 4));
      expect(track.dateAdded.isUtc, isTrue);
      expect(track.dateModified, DateTime.utc(2026, 6, 1, 7, 46, 40));
    });

    test('maps an API 24 row: file path, no API 29+ columns', () {
      final track = trackFromMediaStore({
        'id': 12,
        'uri': 'content://media/external/audio/media/12',
        'title': 'Paper Lanterns',
        'displayName': 'Paper Lanterns.mp3',
        'artist': 'Mira Solanke',
        'artistId': 3,
        'album': 'Harbour Lights',
        'albumId': 30,
        'track': 4,
        'year': 0,
        'duration': null,
        'data': '/storage/emulated/0/Music/Mira Solanke/Paper Lanterns.mp3',
        'dateAdded': 1780200000,
        'dateModified': 1780200000,
      })!;

      expect(track.folderPath, 'external_primary/Music/Mira Solanke');
      expect((track.discNumber, track.trackNumber), (null, 4));
      expect(track.year, isNull);
      expect(track.duration, Duration.zero);
      expect(
        (track.genre, track.albumArtist, track.bitrate, track.sampleRate),
        (null, null, null, null),
      );
    });

    test('unknown or blank values', () {
      final track = trackFromMediaStore({
        ...mediaStoreRow(8),
        'title': '  ',
        'artist': '<unknown>',
        'album': null,
        'albumArtist': null,
        'genre': '',
        'track': 0,
        'discNumber': null,
        'size': 0,
      })!;

      expect(track.title, 'Low Tide 8');
      expect(track.artist, '');
      expect(track.album, '');
      expect(
        (track.genre, track.trackNumber, track.discNumber),
        (null, null, null),
      );
      expect(track.sizeBytes, isNull);
    });

    test('an album artist equal to the artist is left out', () {
      expect(trackFromMediaStore(mediaStoreRow(1))!.albumArtist, isNull);
    });

    test('rows without an id, uri, artist or album id, or name are null', () {
      for (final key in ['id', 'uri', 'artistId', 'albumId']) {
        expect(
          trackFromMediaStore({...mediaStoreRow(1), key: null}),
          isNull,
          reason: key,
        );
      }
      expect(
        trackFromMediaStore({
          ...mediaStoreRow(1),
          'title': null,
          'displayName': null,
        }),
        isNull,
      );
      expect(trackFromMediaStore({...mediaStoreRow(1), 'id': 'x'}), isNull);
    });
  });

  group('folders', () {
    test('from the volume and RELATIVE_PATH: the volume is the top', () {
      expect(
        folderOnVolume('external_primary', 'Music/A/B/'),
        'external_primary/Music/A/B',
      );
      expect(folderOnVolume('1234-abcd', 'Music/A/B/'), '1234-abcd/Music/A/B');
      expect(folderOnVolume('1234-abcd', '/'), '1234-abcd');
      expect(folderOnVolume('1234-abcd', ''), '1234-abcd');
      expect(folderOnVolume('1234-abcd', null), '1234-abcd');
      expect(folderOnVolume(null, 'Music/'), 'external_primary/Music');
    });

    test('from a file path (API 28 and older)', () {
      expect(
        folderFromFilePath('/storage/emulated/0/Music/A/B/x.mp3'),
        'external_primary/Music/A/B',
      );
      // A card's volume is named by its id in lower case, as MediaStore does.
      expect(
        folderFromFilePath('/storage/1A2B-3C4D/Albums/x.flac'),
        '1a2b-3c4d/Albums',
      );
      expect(
        folderFromFilePath('/sdcard/Download/x.mp3'),
        'external_primary/Download',
      );
      expect(
        folderFromFilePath('/storage/emulated/0/x.mp3'),
        'external_primary',
      );
      expect(folderFromFilePath('/storage/1A2B-3C4D/x.mp3'), '1a2b-3c4d');
      expect(folderFromFilePath('/data/local/x.mp3'), isNull);
      expect(folderFromFilePath(null), isNull);
    });

    test('a row on a memory card keeps its volume', () {
      final track = trackFromMediaStore({
        ...mediaStoreRow(1),
        'volume': '1234-abcd',
        'relativePath': 'Music/Mira Solanke/Harbour Lights/',
      })!;
      expect(track.folderPath, '1234-abcd/Music/Mira Solanke/Harbour Lights');
      final top = trackFromMediaStore({
        ...mediaStoreRow(2),
        'volume': '1234-abcd',
        'relativePath': '',
      })!;
      expect(top.folderPath, '1234-abcd');
    });
  });
}
