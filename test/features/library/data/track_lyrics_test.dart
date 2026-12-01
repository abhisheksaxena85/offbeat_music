// TrackLyricsReader (WI-036): a track's lyrics read once from the file and
// kept in lyrics_cache while the file is unchanged. Seeded library,
// fictional lyrics, the fake music source.
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/data/drift_lyrics_cache_repository.dart';
import 'package:offbeat_music/features/library/data/drift_track_repository.dart';
import 'package:offbeat_music/features/library/data/source/music_source.dart';
import 'package:offbeat_music/features/library/data/track_lyrics.dart';
import 'package:offbeat_music/features/library/domain/lyrics_cache_entry.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';

import 'seeded_library.dart';
import 'source/fake_music_source.dart';

/// Counts the lyrics the source is asked for.
final class CountingSource extends FakeMusicSource {
  final asked = <MediaId>[];

  @override
  Future<SourceLyrics> lyrics(MediaId trackId) {
    asked.add(trackId);
    return super.lyrics(trackId);
  }
}

void main() {
  late AppDatabase db;
  late CountingSource source;
  late TrackLyricsReader reader;
  final now = DateTime.utc(2026, 12, 2, 10);

  setUp(() async {
    db = await openSeededLibrary();
    source = CountingSource();
    reader = TrackLyricsReader(
      cache: DriftLyricsCacheRepository(db),
      tracks: DriftTrackRepository(db),
      source: source,
      clock: () => now,
    );
  });

  tearDown(() => db.close());

  test('reads the file once, then the cache', () async {
    final id = seedTrackId(3, 1);
    source.lyricsText[id] = '[00:01]Hello\n[00:04]Again';

    final first = await reader.read(id);
    expect(first.kind, LyricsKind.synced);
    expect(first.text, '[00:01]Hello\n[00:04]Again');
    final second = await reader.read(id);
    expect(second, first);
    expect(source.asked, [id], reason: 'the file is read once');

    final cached = await DriftLyricsCacheRepository(db).forTrack(id);
    expect(cached!.kind, LyricsKind.synced);
    expect(cached.cachedAt, now);
  });

  test(
    '"none" is cached too, so a file without lyrics is opened once',
    () async {
      final id = seedTrackId(3, 2);
      expect((await reader.read(id)).kind, LyricsKind.none);
      expect((await reader.read(id)).kind, LyricsKind.none);
      expect(source.asked, [id]);
    },
  );

  test('a file changed since it was read is read again', () async {
    final id = seedTrackId(3, 3);
    source.lyricsText[id] = 'Old words';
    expect((await reader.read(id)).text, 'Old words');

    final tracks = DriftTrackRepository(db);
    final track = (await tracks.byId(id))!;
    await tracks.save(
      track.copyWith(
        dateModified: track.dateModified.add(const Duration(days: 1)),
      ),
    );
    source.lyricsText[id] = 'New words';
    final again = await reader.read(id);
    expect(again.kind, LyricsKind.plain);
    expect(again.text, 'New words');
    expect(source.asked, [id, id]);
  });

  test('a track the library does not have has none (the file is not '
      'asked)', () async {
    final id = MediaId.mediaStore(999999);
    expect(await reader.read(id), TrackLyricsReader.none);
    expect(source.asked, isEmpty);
  });
}
