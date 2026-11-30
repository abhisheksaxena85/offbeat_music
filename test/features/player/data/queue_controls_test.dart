// WI-025: QueueControls turns library tracks into queue items (album
// artwork looked up once per album) and keeps Studio's saved queues.
// Fictional tracks in an in-memory database; the handler runs on the fake
// engine.
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/data/drift_track_repository.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/track.dart';
import 'package:offbeat_music/features/player/data/drift_saved_queue_repository.dart';
import 'package:offbeat_music/features/player/data/media_items.dart';
import 'package:offbeat_music/features/player/data/offbeat_audio_handler.dart';
import 'package:offbeat_music/features/player/data/queue_controls.dart';

import '../../library/domain/fixtures.dart';
import '../support/fake_audio_focus.dart';
import '../support/fake_playback_engine.dart';
import '../support/fake_source_availability.dart';

/// Fictional track [n] of album [album].
Track track(int n, {int album = 30}) => sampleTrack().copyWith(
  id: MediaId.mediaStore(n),
  uri: 'content://media/external/audio/media/$n',
  title: 'Song $n',
  albumId: MediaId.mediaStore(album),
);

void main() {
  late AppDatabase db;
  late FakePlaybackEngine engine;
  late OffbeatAudioHandler handler;
  late DriftTrackRepository tracks;
  late List<MediaId> artworkLookups;
  late QueueControls controls;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    tracks = DriftTrackRepository(db);
    for (final t in [track(1), track(2), track(3, album: 31), track(4)]) {
      await tracks.save(t);
    }
    engine = FakePlaybackEngine();
    handler = OffbeatAudioHandler(
      engine,
      FakeSourceAvailability(),
      focus: FakeAudioFocus(),
      preferences: FakeInterruptionPreferences(),
    );
    artworkLookups = [];
    controls = QueueControls(
      handler: handler,
      trackById: tracks.byId,
      albumArtwork: (album) async {
        artworkLookups.add(album);
        return album == MediaId.mediaStore(30)
            ? File('/artwork/large/ms_30')
            : null;
      },
      savedQueues: DriftSavedQueueRepository(
        db,
        clock: () => DateTime.utc(2026, 12, 1, 9),
      ),
    );
  });

  tearDown(() async {
    if (!engine.disposed) await handler.dispose();
    await db.close();
  });

  List<String> queueIds() => [for (final i in handler.queue.value) i.id];

  test('playTracks: items with their album artwork, each album looked up '
      'once; plays from the start index', () async {
    await controls.playTracks([
      track(1),
      track(2),
      track(3, album: 31),
    ], startIndex: 1);

    expect(queueIds(), ['ms:1', 'ms:2', 'ms:3']);
    expect(artworkLookups, [MediaId.mediaStore(30), MediaId.mediaStore(31)]);
    final first = handler.queue.value.first;
    expect(first.artUri, Uri.file('/artwork/large/ms_30'));
    expect(OffbeatMediaItems.artworkOf(first)?.id, 'ms:30');
    expect(handler.queue.value[2].artUri, isNull);
    expect(handler.mediaItem.value?.id, 'ms:2');
    expect(handler.playbackState.value.playing, isTrue);
  });

  test('play next and add to queue take tracks', () async {
    await controls.playTracks([track(1), track(2)]);
    await controls.playNext([track(4)]);
    await controls.addToQueue([track(3, album: 31)]);
    expect(queueIds(), ['ms:1', 'ms:4', 'ms:2', 'ms:3']);

    await controls.moveUpNext(0, 2);
    expect(queueIds(), ['ms:1', 'ms:2', 'ms:3', 'ms:4']);
    await controls.remove(3);
    await controls.clearUpNext();
    expect(queueIds(), ['ms:1']);
  });

  group('saved queues', () {
    test('saves the queue in the order it plays (shuffle on)', () async {
      await controls.playTracks([track(1), track(2), track(3), track(4)]);
      await handler.setShuffleMode(AudioServiceShuffleMode.all);
      expect(handler.playOrder, [0, 3, 2, 1], reason: "the fake's shuffle");

      final saved = await controls.saveQueue('Road trip');
      expect(saved.trackCount, 4);
      expect(await DriftSavedQueueRepository(db).trackIds(saved.id), [
        for (final n in [1, 4, 3, 2]) MediaId.mediaStore(n),
      ]);
    });

    test(
      'playing a saved queue leaves out tracks gone from the library',
      () async {
        await controls.playTracks([track(4), track(2), track(1)]);
        final saved = await controls.saveQueue('Mix');
        await tracks.delete(MediaId.mediaStore(2));

        await controls.playTracks([track(3)]);
        expect(await controls.playSavedQueue(saved.id), isTrue);
        expect(queueIds(), ['ms:4', 'ms:1']);
        expect(handler.playbackState.value.playing, isTrue);
      },
    );

    test('nothing left of it: false, the queue stays', () async {
      await controls.playTracks([track(1)]);
      final saved = await controls.saveQueue('One');
      await tracks.delete(MediaId.mediaStore(1));
      await controls.playTracks([track(2)]);

      expect(await controls.playSavedQueue(saved.id), isFalse);
      expect(queueIds(), ['ms:2']);
    });

    test('an empty queue cannot be saved; rename and delete', () async {
      expect(() => controls.saveQueue('Nothing'), throwsStateError);
      await controls.playTracks([track(1)]);
      final saved = await controls.saveQueue('Old name');
      await controls.renameSavedQueue(saved.id, 'New name');
      expect(
        (await DriftSavedQueueRepository(db).watchAll().first).single.name,
        'New name',
      );
      expect(await controls.deleteSavedQueue(saved.id), isTrue);
    });
  });
}
