import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/data/drift_track_repository.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/tag_override.dart';
import 'package:offbeat_music/features/library/domain/track.dart';

import '../domain/fixtures.dart';

/// A track with only the required fields set (every nullable one null).
Track minimalTrack(int id) => Track(
  id: MediaId.mediaStore(id),
  uri: 'content://media/external/audio/media/$id',
  title: 'Paper Lanterns',
  artist: 'The Quiet Coast',
  artistId: MediaId.mediaStore(8),
  album: 'Harbour Lights',
  albumId: MediaId.mediaStore(32),
  duration: const Duration(minutes: 4, seconds: 5),
  dateAdded: added,
  dateModified: modified,
);

void main() {
  late AppDatabase db;
  late DriftTrackRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftTrackRepository(db);
  });

  tearDown(() => db.close());

  final track = sampleTrack();
  final edited = DateTime.utc(2026, 11, 30, 20, 15, 7, 250);

  group('tracks (AC1)', () {
    test('create, then read by id', () async {
      await repository.save(track);

      expect(await repository.byId(track.id), track);
    });

    test('reading an unknown id returns null', () async {
      expect(await repository.byId(MediaId.mediaStore(999)), isNull);
    });

    test('all returns every track', () async {
      await repository.save(track);
      await repository.save(minimalTrack(102));

      expect(
        await repository.all(),
        unorderedEquals([track, minimalTrack(102)]),
      );
    });

    test('a track with every optional field null round-trips', () async {
      await repository.save(minimalTrack(102));

      expect(await repository.byId(MediaId.mediaStore(102)), minimalTrack(102));
    });

    test(
      'update replaces every field, including ones that become null',
      () async {
        await repository.save(track);
        final rescanned = minimalTrack(101)
            .copyWith(title: 'Salt in the Wires');

        await repository.save(rescanned);

        expect(await repository.byId(track.id), rescanned);
        expect(await repository.all(), hasLength(1));
      },
    );

    test('delete removes the track and reports whether it existed', () async {
      await repository.save(track);

      expect(await repository.delete(track.id), isTrue);
      expect(await repository.byId(track.id), isNull);
      expect(await repository.delete(track.id), isFalse);
    });

    test('dates come back as the same instant in UTC, whole milliseconds; '
        'durations in whole milliseconds', () async {
      final local = DateTime(2026, 11, 30, 9, 41, 3, 125, 999);
      await repository.save(
        track.copyWith(
          dateAdded: local,
          dateModified: local,
          duration: const Duration(seconds: 222, microseconds: 1500),
        ),
      );

      final read = (await repository.byId(track.id))!;
      final expected = DateTime.fromMillisecondsSinceEpoch(
        local.millisecondsSinceEpoch,
        isUtc: true,
      );
      expect(read.dateAdded, expected);
      expect(read.dateAdded.isUtc, isTrue);
      expect(read.dateAdded.millisecond, local.toUtc().millisecond);
      expect(read.dateAdded.microsecond, 0);
      expect(read.dateModified, expected);
      expect(read.duration, const Duration(seconds: 222, milliseconds: 1));
    });
  });

  group('tag overrides (AC1, AC3)', () {
    TagOverride titleOverride() => TagOverride(
      trackId: track.id,
      title: 'Salt in the Wiring (Live)',
      updatedAt: edited,
    );

    test('watchById follows the track and its override (WI-046, S-54)', () {
      final reads = repository.watchById(track.id);
      expectLater(
        reads,
        emitsInOrder([
          isNull,
          track,
          track.copyWith(title: 'Salt in the Wiring (Live)'),
          track,
          isNull,
        ]),
      );
      return Future(() async {
        Future<void> next() => Future<void>.delayed(Duration.zero);
        await next();
        await repository.save(track);
        await next();
        await repository.saveOverride(titleOverride());
        await next();
        await repository.deleteOverride(track.id);
        await next();
        await repository.delete(track.id);
      });
    });

    test('an overridden title is what a read returns (AC3)', () async {
      await repository.save(track);
      await repository.saveOverride(titleOverride());

      final read = await repository.byId(track.id);
      expect(read!.title, 'Salt in the Wiring (Live)');
      // Every other field still comes from the file.
      expect(read, track.copyWith(title: 'Salt in the Wiring (Live)'));
    });

    test('every overridable field is applied on read', () async {
      await repository.save(track);
      final override = TagOverride(
        trackId: track.id,
        title: 'Wiring',
        artist: 'Mira Solanke & The Tides',
        album: 'Low Tide Radio (Deluxe)',
        year: 2026,
        trackNumber: 9,
        artworkPath: '/data/user/0/offbeat/artwork/override-101.jpg',
        updatedAt: edited,
      );
      await repository.saveOverride(override);

      // ADR-010: no other song has that album or artist, so the song forms
      // its own (app-made ids from its MediaStore id).
      expect(
        await repository.byId(track.id),
        override
            .applyTo(track)
            .copyWith(
              albumId: MediaId(MediaSource.tag, '101'),
              artistId: MediaId(MediaSource.tag, '101'),
            ),
      );
    });

    test('all applies overrides to the tracks that have one', () async {
      await repository.save(track);
      await repository.save(minimalTrack(102));
      await repository.saveOverride(titleOverride());

      expect(
        await repository.all(),
        unorderedEquals([
          track.copyWith(title: 'Salt in the Wiring (Live)'),
          minimalTrack(102),
        ]),
      );
    });

    test('create, then read the override itself', () async {
      expect(await repository.overrideFor(track.id), isNull);

      await repository.saveOverride(titleOverride());

      expect(await repository.overrideFor(track.id), titleOverride());
    });

    test('update replaces the override; fields left null go back to the '
        "file's tags", () async {
      await repository.save(track);
      await repository.saveOverride(titleOverride());
      final artistOnly = TagOverride(
        trackId: track.id,
        artist: 'M. Solanke',
        updatedAt: edited.add(const Duration(minutes: 1)),
      );

      await repository.saveOverride(artistOnly);

      expect(await repository.overrideFor(track.id), artistOnly);
      expect(
        await repository.byId(track.id),
        track.copyWith(
          artist: 'M. Solanke',
          artistId: MediaId(MediaSource.tag, '101'),
        ),
      );
    });

    test('delete (reset to file tags) restores the file values', () async {
      await repository.save(track);
      await repository.saveOverride(titleOverride());

      expect(await repository.deleteOverride(track.id), isTrue);
      expect(await repository.overrideFor(track.id), isNull);
      expect(await repository.byId(track.id), track);
      expect(await repository.deleteOverride(track.id), isFalse);
    });

    test('saving a rescanned track keeps its override', () async {
      await repository.save(track);
      await repository.saveOverride(titleOverride());

      await repository.save(track.copyWith(uri: 'content://moved/101'));

      final read = await repository.byId(track.id);
      expect(read!.title, 'Salt in the Wiring (Live)');
      expect(read.uri, 'content://moved/101');
    });

    test(
      'deleting a track keeps its override for when it comes back',
      () async {
        await repository.save(track);
        await repository.saveOverride(titleOverride());

        await repository.delete(track.id);
        expect(await repository.overrideFor(track.id), titleOverride());

        await repository.save(track);
        expect((await repository.byId(track.id))!.title, titleOverride().title);
      },
    );

    test(
      'the override timestamp is stored in UTC, whole milliseconds',
      () async {
        final local = DateTime(2026, 11, 30, 21, 0, 0, 5, 700);
        await repository.saveOverride(
          TagOverride(trackId: track.id, title: 'x', updatedAt: local),
        );

        final read = (await repository.overrideFor(track.id))!;
        expect(read.updatedAt.isUtc, isTrue);
        expect(
          read.updatedAt,
          DateTime.fromMillisecondsSinceEpoch(
            local.millisecondsSinceEpoch,
            isUtc: true,
          ),
        );
      },
    );
  });
}
