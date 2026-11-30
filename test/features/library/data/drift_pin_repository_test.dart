// Pins on the seeded library (WI-023, AC1; schema v3).
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/data/drift_pin_repository.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/pin.dart';

import 'seeded_library.dart';

void main() {
  late AppDatabase db;
  late DriftPinRepository pins;
  final at = DateTime.utc(2026, 7, 1, 9);

  setUp(() async {
    db = await openSeededLibrary();
    pins = DriftPinRepository(db);
  });

  tearDown(() => db.close());

  // Pins Liked songs, album 0, the "Long drive" playlist (id 2) and artist
  // 5, a minute apart.
  Future<void> pinFour() async {
    await pins.pin(const LikedSongsPin(), at: at);
    await pins.pin(AlbumPin(seedAlbumId(0)), at: at.add(_minute));
    await pins.pin(const PlaylistPin(2), at: at.add(_minute * 2));
    await pins.pin(ArtistPin(seedArtistId(5)), at: at.add(_minute * 3));
  }

  test('nothing is pinned at first', () async {
    expect(await pins.pinned().first, isEmpty);
  });

  test('pins come oldest first, with what they point at', () async {
    await pinFour();

    final items = await pins.pinned().first;

    expect(
      [for (final i in items) i.target],
      [
        const LikedSongsPin(),
        AlbumPin(seedAlbumId(0)),
        const PlaylistPin(2),
        ArtistPin(seedArtistId(5)),
      ],
    );
    // Four liked tracks are in the library (one like points elsewhere).
    expect((items[0] as PinnedLikedSongs).trackCount, 4);
    expect((items[1] as PinnedAlbum).album.title, 'Low Tide Radio');
    final playlist = (items[2] as PinnedPlaylist).playlist;
    expect((playlist.playlist.name, playlist.trackCount), ('Long drive', 2));
    expect((items[3] as PinnedArtist).artist.name, 'Élan Vital');
  });

  test('pinning again keeps the place; unpinning removes it', () async {
    await pinFour();
    await pins.pin(const LikedSongsPin(), at: at.add(_minute * 10));

    var items = await pins.pinned().first;
    expect(items.first.target, const LikedSongsPin());

    expect(await pins.unpin(AlbumPin(seedAlbumId(0))), isTrue);
    expect(await pins.unpin(AlbumPin(seedAlbumId(0))), isFalse);
    items = await pins.pinned().first;
    expect(items, hasLength(3));
    expect(
      items.map((i) => i.target),
      isNot(contains(AlbumPin(seedAlbumId(0)))),
    );
  });

  test('a pin whose target is missing is kept but not listed', () async {
    final gone = AlbumPin(MediaId.mediaStore(999));
    await pins.pin(gone, at: at);
    await pins.pin(const PlaylistPin(77), at: at);

    expect(await pins.pinned().first, isEmpty);
    expect(await pins.isPinned(gone).first, isTrue);
  });

  test('stored pins that do not parse are skipped', () async {
    await db
        .into(db.pins)
        .insert(
          PinsCompanion.insert(kind: 'genre', targetId: 'Jazz', pinnedAt: at),
        );
    await pins.pin(const LikedSongsPin(), at: at.add(_minute));

    expect(
      [for (final i in await pins.pinned().first) i.target],
      [const LikedSongsPin()],
    );
  });

  test('the row updates when a target changes', () async {
    await pinFour();
    final names = pins.pinned().map(
      (items) => [
        for (final i in items)
          if (i is PinnedPlaylist) i.playlist.playlist.name,
      ],
    );
    final expectation = expectLater(
      names,
      emitsInOrder([
        ['Long drive'],
        ['Longer drive'],
      ]),
    );
    await Future<void>.delayed(Duration.zero);
    await (db.update(db.playlists)..where((p) => p.id.equals(2))).write(
      const PlaylistsCompanion(name: Value('Longer drive')),
    );
    await expectation;
  });

  test('isPinned follows pin and unpin', () async {
    final target = ArtistPin(seedArtistId(1));
    final expectation = expectLater(
      pins.isPinned(target),
      emitsInOrder([false, true, false]),
    );
    await Future<void>.delayed(Duration.zero);
    await pins.pin(target, at: at);
    await Future<void>.delayed(Duration.zero);
    await pins.unpin(target);
    await expectation;
  });
}

const Duration _minute = Duration(minutes: 1);
