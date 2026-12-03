import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/library/data/source/music_source.dart';
import 'package:offbeat_music/features/library/domain/lyrics_cache_entry.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';

import 'fake_music_source.dart';

void main() {
  group('MusicAccess (AC3)', () {
    test('four distinct results; only granted and limited can read', () {
      expect(MusicAccess.values, hasLength(4));
      expect(
        {for (final a in MusicAccess.values) a: a.canRead},
        {
          MusicAccess.granted: true,
          MusicAccess.limited: true,
          MusicAccess.denied: false,
          MusicAccess.revoked: false,
        },
      );
    });
  });

  test('ArtworkSize: two sizes, small below large', () {
    expect(ArtworkSize.values, hasLength(2));
    expect(ArtworkSize.small.maxEdge, lessThan(ArtworkSize.large.maxEdge));
  });

  group('SourceLyrics.fromText', () {
    test('null or blank is none', () {
      expect(SourceLyrics.fromText(null), SourceLyrics.none);
      expect(SourceLyrics.fromText(' \n\t'), SourceLyrics.none);
      expect(SourceLyrics.none.kind, LyricsKind.none);
      expect(SourceLyrics.none.text, '');
    });

    test('text without time tags is plain, trimmed, with \\n line ends', () {
      final lyrics = SourceLyrics.fromText('\r\nSalt in the wiring\r\nhum\r');
      expect(lyrics.kind, LyricsKind.plain);
      expect(lyrics.text, 'Salt in the wiring\nhum');
    });

    test('a line starting with an LRC time tag makes it synced', () {
      for (final tag in [
        '[00:12]',
        '[00:12.34]',
        '[01:02:345]',
        '[123:59.9]',
      ]) {
        final lyrics = SourceLyrics.fromText('[ar:Mira Solanke]\n$tag Hum');
        expect(lyrics.kind, LyricsKind.synced, reason: tag);
        expect(lyrics.text, '[ar:Mira Solanke]\n$tag Hum');
      }
    });

    test('metadata tags or a time tag mid-line alone stay plain', () {
      expect(
        SourceLyrics.fromText('[ar:Mira Solanke]\n[ti:Low Tide]\nHum').kind,
        LyricsKind.plain,
      );
      expect(
        SourceLyrics.fromText('at [00:12] we sing').kind,
        LyricsKind.plain,
      );
    });
  });

  group('source events', () {
    test('SourceTracks keeps an unmodifiable copy of its tracks', () {
      final list = [sourceTrack(1)];
      final event = SourceTracks(list, skipped: 2, total: 3);
      list.add(sourceTrack(2));

      expect(event.tracks, hasLength(1));
      expect(() => event.tracks.add(sourceTrack(3)), throwsUnsupportedError);
      expect((event.skipped, event.total), (2, 3));
    });

    test('SourceScanEnd keeps an unmodifiable set of ids', () {
      final event = SourceScanEnd([
        MediaId.mediaStore(1),
        MediaId.mediaStore(1),
      ]);

      expect(event.presentIds, {MediaId.mediaStore(1)});
      expect(
        () => event.presentIds.add(MediaId.mediaStore(2)),
        throwsUnsupportedError,
      );
    });
  });

  test('MusicSourceException names its cause', () {
    expect(
      const MusicSourceException('Query failed').toString(),
      'MusicSourceException: Query failed',
    );
    expect(
      const MusicSourceException(
        'Query failed',
        'SecurityException',
      ).toString(),
      'MusicSourceException: Query failed (SecurityException)',
    );
  });

  group('ScanBaseline.needsRead', () {
    final id = MediaId.mediaStore(7);
    final modified = DateTime.utc(2026, 6, 1, 8);
    const volume = 'external_primary';
    const mark = VolumeMark(version: 'v1', generation: 40);
    final baseline = ScanBaseline(
      dateModified: {id: modified},
      marks: {volume: mark},
    );

    bool needs(
      DateTime date, {
      ScanBaseline? base,
      int? generation,
      VolumeMark? markNow = mark,
      String? on = volume,
    }) => (base ?? baseline).needsRead(
      id,
      date,
      volume: generation == null ? null : on,
      generation: generation,
      markNow: generation == null ? null : markNow,
    );

    test('a stored item whose ReplayGain tags were never read is read '
        'once more, generations or not (WI-042)', () {
      final unread = ScanBaseline(
        dateModified: {id: modified},
        marks: {volume: mark},
        gainUnread: {id},
      );
      expect(needs(modified, base: unread), isTrue);
      expect(needs(modified, base: unread, generation: 39), isTrue);
      expect(needs(modified), isFalse);
      expect(ScanBaseline.empty.gainUnread, isEmpty);
    });

    test('an item that is not stored is read', () {
      expect(needs(modified, base: ScanBaseline.empty), isTrue);
      expect(ScanBaseline.empty.isEmpty, isTrue);
      expect(baseline.isEmpty, isFalse);
    });

    test('a later or an earlier date is read; the same date is not', () {
      expect(needs(modified.add(const Duration(seconds: 1))), isTrue);
      expect(needs(modified.subtract(const Duration(days: 9))), isTrue);
      expect(needs(modified), isFalse);
      // The same moment in another time zone is the same date.
      expect(needs(modified.toLocal()), isFalse);
    });

    test('same date: read when the generation passed the mark', () {
      expect(needs(modified, generation: 41), isTrue);
      expect(needs(modified, generation: 40), isFalse);
      expect(needs(modified, generation: 12), isFalse);
    });

    test('same date: read when the mark cannot be trusted', () {
      // No mark for the volume (first scan with generations, or a new card).
      expect(needs(modified, generation: 3, on: 'abcd-1234'), isTrue);
      expect(needs(modified, generation: 3, markNow: null), isTrue);
    });

    test('a rebuilt index (new version): the date alone decides (WI-052)', () {
      const rebuilt = VolumeMark(version: 'v2', generation: 5);
      expect(needs(modified, generation: 3, markNow: rebuilt), isFalse);
      expect(needs(modified, generation: 99, markNow: rebuilt), isFalse);
      expect(
        needs(
          modified.add(const Duration(seconds: 1)),
          generation: 3,
          markNow: rebuilt,
        ),
        isTrue,
      );
    });
  });

  test('VolumeMark: equal by version and generation', () {
    expect(
      const VolumeMark(version: 'v1', generation: 4),
      const VolumeMark(version: 'v1', generation: 4),
    );
    expect(
      const VolumeMark(version: 'v1', generation: 4),
      isNot(const VolumeMark(version: 'v2', generation: 4)),
    );
  });

  group('FakeMusicSource keeps the MusicSource.scan contract', () {
    test('ascending id, then one end listing every item', () async {
      final source = FakeMusicSource(batchSize: 2)
        ..put(sourceTrack(3))
        ..put(sourceTrack(1))
        ..put(sourceTrack(2));

      final events = await source.scan().toList();

      expect(events.last, isA<SourceScanEnd>());
      expect(
        events
            .whereType<SourceTracks>()
            .expand((e) => e.tracks)
            .map((t) => t.id.sourceId),
        ['1', '2', '3'],
      );
      expect((events.last as SourceScanEnd).presentIds, hasLength(3));
    });

    test('a baseline leaves out items whose date is unchanged', () async {
      final source = FakeMusicSource()
        ..put(sourceTrack(1))
        ..put(sourceTrack(2))
        ..put(sourceTrack(3));
      final baseline = ScanBaseline(
        dateModified: {
          MediaId.mediaStore(1): sourceTrack(1).dateModified,
          MediaId.mediaStore(2): libraryStart,
        },
      );

      final events = await source.scan(baseline: baseline).toList();

      expect(
        events
            .whereType<SourceTracks>()
            .expand((e) => e.tracks)
            .map((t) => t.id.sourceId),
        ['2', '3'],
      );
      expect((events.last as SourceScanEnd).presentIds, hasLength(3));
      expect((events.last as SourceScanEnd).marks, isEmpty);
    });

    test('with generations, the end carries the volume mark', () async {
      final source = FakeMusicSource(generations: true)
        ..put(sourceTrack(1))
        ..put(sourceTrack(2));

      final end = (await source.scan().toList()).last as SourceScanEnd;

      expect(end.marks, {
        FakeMusicSource.volume: const VolumeMark(version: 'v1', generation: 2),
      });
    });

    test('artwork and lyrics', () async {
      final id = MediaId.mediaStore(1);
      final source = FakeMusicSource()..lyricsText[id] = '[00:01.00] Hum';

      expect(await source.artwork(id, ArtworkSize.small), isNull);
      source.pictures[id] = picture('Cover');
      expect(
        String.fromCharCodes((await source.artwork(id, ArtworkSize.large))!),
        'Cover large',
      );
      expect((await source.lyrics(id)).kind, LyricsKind.synced);
      expect(await source.lyrics(MediaId.mediaStore(2)), SourceLyrics.none);
    });
  });
}
