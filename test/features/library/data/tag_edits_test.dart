import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/data/drift_collection_queries.dart';
import 'package:offbeat_music/features/library/data/drift_library_listings.dart';
import 'package:offbeat_music/features/library/data/drift_search_index.dart';
import 'package:offbeat_music/features/library/data/drift_track_repository.dart';
import 'package:offbeat_music/features/library/data/source/artwork_cache.dart';
import 'package:offbeat_music/features/library/data/source/library_collections_sync.dart';
import 'package:offbeat_music/features/library/data/source/library_scanner.dart';
import 'package:offbeat_music/features/library/data/source/music_source.dart';
import 'package:offbeat_music/features/library/data/tag_edits.dart';
import 'package:offbeat_music/features/library/domain/library_sort.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/tag_override.dart';
import 'package:offbeat_music/features/library/domain/track.dart';
import 'package:offbeat_music/features/playlists/data/like_providers.dart';

import 'source/fake_music_source.dart';

// WI-046 session 2 (AC1): tag edits made in the tag editor (S-53) show in
// lists and search, move songs between albums and artists (ADR-010), keep
// across rescans and go with "Reset to file tags".
void main() {
  late AppDatabase db;
  late FakeMusicSource source;
  late Directory temp;
  late ArtworkCache artwork;
  late LibraryScanner scanner;
  late DriftTrackRepository tracks;
  late DriftLibraryListings listings;
  late DriftCollectionQueries collections;
  late DriftSearchIndex search;
  late TagEdits edits;

  const ms = MediaId.mediaStore;
  MediaId tag(int n) => MediaId(MediaSource.tag, '$n');
  final editedAt = DateTime.utc(2026, 12, 2, 18);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    temp = await Directory.systemTemp.createTemp('tag_edits_test');
    artwork = ArtworkCache(Directory('${temp.path}/artwork'));
    source = FakeMusicSource();
    scanner = LibraryScanner(db, source, artwork: artwork);
    tracks = DriftTrackRepository(db);
    listings = DriftLibraryListings(db);
    collections = DriftCollectionQueries(db);
    search = DriftSearchIndex(db);
    edits = TagEdits(
      tracks,
      LibraryCollectionsSync(db, () async => artwork),
      PlaylistCoverStore(() async => temp, folder: TagEdits.artworkFolderName),
    );
    // Album 10 "Album 10" by Artist 1 (songs 1–3), album 20 "Album 20" by
    // Artist 2 (songs 4–6); albums 10 and 20 have artwork.
    for (var id = 1; id <= 6; id++) {
      source.put(sourceTrack(id, album: id <= 3 ? 10 : 20));
    }
    source.pictures[ms(1)] = picture('album 10');
    source.pictures[ms(4)] = picture('album 20');
    await scanner.scan().drain<void>();
  });

  tearDown(() async {
    await db.close();
    await temp.delete(recursive: true);
  });

  Future<Track> file(int id) async => (await tracks.fileTrack(ms(id)))!;

  /// Saves the edits that make song [id] read the given values.
  Future<Track?> edit(
    int id, {
    String? title,
    String? artist,
    String? album,
    int? year,
    int? trackNumber,
    String? pickedArtwork,
  }) async {
    final f = await file(id);
    final current = await tracks.byId(ms(id));
    return edits.save(
      TagOverride.between(
        f,
        updatedAt: editedAt,
        title: title ?? current!.title,
        artist: artist ?? current!.artist,
        album: album ?? current!.album,
        year: year ?? current!.year,
        trackNumber: trackNumber ?? current!.trackNumber,
        artworkPath: current!.artworkPath,
      ),
      pickedArtwork: pickedArtwork,
    );
  }

  Future<List<String>> titlesOf(Stream<List<Track>> list) async => [
    for (final t in await list.first) t.title,
  ];

  Future<Set<String>> songIds(List<String> words) async => {
    for (final song in await search.songsByTitle(words)) song.id.value,
  };

  Future<AlbumRow?> albumRow(MediaId id) => (db.select(
    db.albums,
  )..where((a) => a.id.equals(id.value))).getSingleOrNull();

  Future<ArtistRow?> artistRow(MediaId id) => (db.select(
    db.artists,
  )..where((a) => a.id.equals(id.value))).getSingleOrNull();

  Future<String?> artworkText(MediaId album) async {
    final found = await artwork.find(album, ArtworkSize.small);
    return found == null
        ? null
        : String.fromCharCodes(await found.readAsBytes());
  }

  group('lists and search', () {
    test('an edited title shows in the Songs list, on the album and in '
        'search; the old title no longer matches', () async {
      await edit(2, title: 'Chai at Midnight');

      expect(
        await titlesOf(listings.songs(LibrarySort.alphabetical)),
        contains('Chai at Midnight'),
      );
      expect(await titlesOf(collections.albumTracks(ms(10))), [
        'Track 1',
        'Chai at Midnight',
        'Track 3',
      ]);
      expect(await songIds(['chai', 'mid']), {'ms:2'});
      expect(await songIds(['track', '2']), isEmpty);
    });

    test('an edited track number reorders the album; an edited year shows '
        "on the song and as the album's year", () async {
      await edit(1, trackNumber: 9, year: 2031);

      expect(await titlesOf(collections.albumTracks(ms(10))), [
        'Track 2',
        'Track 3',
        'Track 1',
      ]);
      expect((await tracks.byId(ms(1)))!.year, 2031);
      expect((await albumRow(ms(10)))!.year, 2031);
    });

    test('an edited artist or album is found by search', () async {
      await edit(5, artist: 'Kavya Meridian', album: 'Marine Drive');

      final byArtist = await search.songsByArtistOrAlbum(['kavya']);
      final byAlbum = await search.songsByArtistOrAlbum(['marine', 'drive']);
      expect([for (final s in byArtist) s.id], [ms(5)]);
      expect([for (final s in byAlbum) s.id], [ms(5)]);
    });

    test('saving the file values back is no edit', () async {
      await edit(3, title: 'Something else');
      await edit(3, title: 'Track 3');

      expect(await tracks.overrideFor(ms(3)), isNull);
      expect(await tracks.byId(ms(3)), await file(3));
    });
  });

  group('albums and artists (ADR-010)', () {
    test(
      'a song given an existing album and its artist moves into it',
      () async {
        final moved = await edit(1, album: 'Album 20', artist: 'Artist 2');

        expect(moved!.albumId, ms(20));
        expect(moved.artistId, ms(2));
        expect(await titlesOf(collections.albumTracks(ms(20))), [
          'Track 1',
          'Track 4',
          'Track 5',
          'Track 6',
        ]);
        expect(await titlesOf(collections.albumTracks(ms(10))), [
          'Track 2',
          'Track 3',
        ]);
        expect((await albumRow(ms(20)))!.trackCount, 4);
        expect((await albumRow(ms(10)))!.trackCount, 2);
        expect((await artistRow(ms(2)))!.trackCount, 4);
        expect((await artistRow(ms(1)))!.trackCount, 2);
        expect([
          for (final t in await collections.artistTracks(ms(2)).first) t.id,
        ], contains(ms(1)));
      },
    );

    test('a song given a new album forms an album of its own, with the '
        "artwork of its file's album; a second song joins it", () async {
      await edit(2, album: 'Demos');

      expect((await tracks.byId(ms(2)))!.albumId, tag(2));
      final demos = (await albumRow(tag(2)))!;
      expect(demos.title, 'Demos');
      expect(demos.artist, 'Artist 1');
      expect(demos.trackCount, 1);
      expect(await artworkText(tag(2)), 'album 10 small');
      expect(
        [
          for (final a in await listings.albums(LibrarySort.alphabetical).first)
            a.title,
        ],
        ['Album 10', 'Album 20', 'Demos'],
      );

      await edit(5, album: 'Demos', artist: 'Artist 1');

      expect((await tracks.byId(ms(5)))!.albumId, tag(2));
      expect((await albumRow(tag(2)))!.trackCount, 2);
      expect(await titlesOf(collections.albumTracks(tag(2))), [
        'Track 2',
        'Track 5',
      ]);
    });

    test(
      'the same album title by another artist stays a separate album',
      () async {
        await edit(1, album: 'Album 20');

        expect((await tracks.byId(ms(1)))!.albumId, tag(1));
        expect((await albumRow(tag(1)))!.artist, 'Artist 1');
        expect((await albumRow(ms(20)))!.trackCount, 3);
      },
    );

    test('editing every song of an album renames the album', () async {
      for (final id in [1, 2, 3]) {
        await edit(id, album: 'Album Ten');
      }

      expect(await albumRow(ms(10)), isNull);
      final renamed = (await albumRow(tag(1)))!;
      expect(renamed.title, 'Album Ten');
      expect(renamed.trackCount, 3);
      expect(await artworkText(tag(1)), 'album 10 small');
      // Kept while the songs' files name it, for a reset.
      expect(await artworkText(ms(10)), 'album 10 small');

      for (final id in [1, 2, 3]) {
        await edits.reset(ms(id));
      }
      expect((await albumRow(ms(10)))!.title, 'Album 10');
      expect(await albumRow(tag(1)), isNull);
      expect(await artworkText(tag(1)), isNull);
    });

    test('an artist edit moves the song to the artist with that name and '
        'keeps it in its album', () async {
      final moved = await edit(1, artist: 'Artist 2');

      expect(moved!.artistId, ms(2));
      expect(moved.albumId, ms(10));
      expect((await artistRow(ms(1)))!.trackCount, 2);
      expect((await artistRow(ms(2)))!.trackCount, 4);
      expect([
        for (final a in await collections.artistAlbums(ms(2)).first) a.id,
      ], unorderedEquals([ms(10), ms(20)]));
    });

    test('a new artist name forms an artist of its own; renaming every '
        "song renames the artist", () async {
      for (final id in [4, 5, 6]) {
        await edit(id, artist: 'Kavya Meridian');
      }

      expect(await artistRow(ms(2)), isNull);
      final renamed = (await artistRow(tag(4)))!;
      expect(renamed.name, 'Kavya Meridian');
      expect(renamed.trackCount, 3);
      expect((await albumRow(ms(20)))!.artist, 'Kavya Meridian');
    });

    test('reset puts the song back in its file album and artist and removes '
        'the albums the edit made', () async {
      await edit(2, album: 'Demos', artist: 'Someone');

      final reset = await edits.reset(ms(2));

      expect(reset, await file(2));
      expect(await tracks.overrideFor(ms(2)), isNull);
      expect(await albumRow(tag(2)), isNull);
      expect(await artistRow(tag(2)), isNull);
      expect(await artworkText(tag(2)), isNull);
      expect((await albumRow(ms(10)))!.trackCount, 3);
      expect(await songIds(['track', '2']), {'ms:2'});
    });
  });

  group('rescans', () {
    test('a changed file keeps its edits and its album; the file tags it '
        'changed show after a reset', () async {
      await edit(2, title: 'Chai at Midnight', album: 'Demos');
      source.put(
        sourceTrack(
          2,
          title: 'Track 2 (remaster)',
          dateModified: DateTime.utc(2026, 12, 2, 19),
        ),
      );

      final result = ((await scanner.scan().last) as ScanFinished).result;

      expect(result.updated, 1);
      expect((await file(2)).title, 'Track 2 (remaster)');
      final read = (await tracks.byId(ms(2)))!;
      expect(read.title, 'Chai at Midnight');
      expect(read.albumId, tag(2));
      expect((await albumRow(tag(2)))!.title, 'Demos');
      expect(await songIds(['chai']), {'ms:2'});

      await edits.reset(ms(2));
      expect((await tracks.byId(ms(2)))!.title, 'Track 2 (remaster)');
      expect((await tracks.byId(ms(2)))!.albumId, ms(10));
    });

    test(
      'a full rescan keeps albums made by edits and their artwork',
      () async {
        await edit(2, album: 'Demos');

        await scanner.scan(full: true).drain<void>();

        expect((await albumRow(tag(2)))!.title, 'Demos');
        expect(await artworkText(tag(2)), 'album 10 small');
        expect((await albumRow(ms(10)))!.trackCount, 2);
      },
    );

    test('a song whose file is removed keeps its edits for when it comes '
        'back', () async {
      await edit(3, title: 'Lost and found');
      source.remove(ms(3));
      await scanner.scan().drain<void>();
      expect(await tracks.byId(ms(3)), isNull);

      source.put(sourceTrack(3, album: 10));
      await scanner.scan().drain<void>();

      expect((await tracks.byId(ms(3)))!.title, 'Lost and found');
    });
  });

  group('artwork', () {
    test('a picked picture is copied into the app and becomes the song\'s '
        'artwork; a new pick or a reset deletes the old copy', () async {
      final picked = File('${temp.path}/picked.jpg')
        ..writeAsBytesSync([1, 2, 3]);

      final first = await edit(1, pickedArtwork: picked.path);
      final kept = first!.artworkPath!;
      expect(kept, startsWith('${temp.path}/${TagEdits.artworkFolderName}/'));
      expect(File(kept).readAsBytesSync(), [1, 2, 3]);
      expect((await tracks.overrideFor(ms(1)))!.artworkPath, kept);

      final second = await edit(1, pickedArtwork: picked.path);
      expect(second!.artworkPath, isNot(kept));
      expect(File(kept).existsSync(), isFalse);

      await edits.reset(ms(1));
      expect(File(second.artworkPath!).existsSync(), isFalse);
      expect((await tracks.byId(ms(1)))!.artworkPath, isNull);
    });

    test('a title edit keeps the chosen picture', () async {
      final picked = File('${temp.path}/picked.png')..writeAsBytesSync([9]);
      final chosen = (await edit(4, pickedArtwork: picked.path))!.artworkPath;

      final renamed = await edit(4, title: 'New name');

      expect(renamed!.artworkPath, chosen);
      expect(File(chosen!).existsSync(), isTrue);
    });
  });
}
