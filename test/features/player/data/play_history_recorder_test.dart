// WI-025 AC3 (as the music plays): the recorder counts time heard, records
// a play once at 30 s or half the track, starts a new play on a restart,
// and writes the heard time when the play ends. Real handler over the fake
// engine, fake clock, a recording history (fictional items).
import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/history/domain/play_event.dart';
import 'package:offbeat_music/features/history/domain/play_event_repository.dart';
import 'package:offbeat_music/features/history/domain/play_source.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/player/data/media_items.dart';
import 'package:offbeat_music/features/player/data/offbeat_audio_handler.dart';
import 'package:offbeat_music/features/player/data/play_history_recorder.dart';
import 'package:offbeat_music/features/player/domain/playback_engine.dart';

import '../support/fake_audio_focus.dart';
import '../support/fake_playback_clock.dart';
import '../support/fake_playback_engine.dart';
import '../support/fake_source_availability.dart';

/// Fictional track n with the given length.
MediaItem item(int n, {Duration? length = const Duration(minutes: 3)}) =>
    MediaItem(
      id: 'ms:$n',
      title: 'Song $n',
      duration: length,
      extras: {
        OffbeatMediaItems.uriKey: 'content://media/external/audio/media/$n',
      },
    );

const s = Duration(seconds: 1);

void main() {
  late FakePlaybackClock clock;
  late FakePlaybackEngine engine;
  late OffbeatAudioHandler handler;
  late RecordingHistory history;
  late PlayHistoryRecorder recorder;
  late DateTime start;

  setUp(() {
    clock = FakePlaybackClock();
    start = clock.now;
    engine = FakePlaybackEngine()..now = () => clock.now;
    handler = OffbeatAudioHandler(
      engine,
      FakeSourceAvailability(),
      focus: FakeAudioFocus(),
      preferences: FakeInterruptionPreferences(),
    );
    history = RecordingHistory();
    recorder = PlayHistoryRecorder(handler, history, clock: clock.clock)
      ..start();
  });

  tearDown(() async {
    await recorder.dispose();
    if (!engine.disposed) await handler.dispose();
  });

  Future<void> settle() async {
    await pumpEventQueue();
    await recorder.flush();
  }

  /// Plays on for [by]: the clock moves, and so does the engine's position
  /// (as a real engine's would; the fake's does not move on its own).
  Future<void> advance(Duration by) async {
    clock.elapse(by);
    if (handler.playbackState.value.playing) engine.position += by;
    await settle();
  }

  Future<void> playing(List<MediaItem> items) async {
    await handler.setQueue(items);
    await handler.play();
    await settle();
  }

  group('the threshold (AC3 boundaries)', () {
    test('a 3-minute track: not at 29 s, recorded at 30 s, once', () async {
      await playing([item(1)]);
      await advance(s * 29);
      expect(history.recorded, isEmpty);

      await advance(s);
      final play = history.recorded.single;
      expect(play.trackId, MediaId.mediaStore(1));
      expect(play.playedAt, start, reason: 'when the play started');
      expect(play.listened, s * 30);

      await advance(const Duration(minutes: 2));
      expect(history.recorded, hasLength(1), reason: 'one play, one record');
    });

    test('a 40 s track: not at 19 s, recorded at 20 s', () async {
      await playing([item(1, length: s * 40)]);
      await advance(s * 19);
      expect(history.recorded, isEmpty);
      await advance(s);
      expect(history.recorded.single.listened, s * 20);
    });

    test('unknown length: 30 s', () async {
      await playing([item(1, length: null)]);
      await advance(s * 29);
      expect(history.recorded, isEmpty);
      await advance(s);
      expect(history.recorded, hasLength(1));
    });
  });

  group('time heard, not position', () {
    test('paused time does not count', () async {
      await playing([item(1)]);
      await advance(s * 20);
      await handler.pause();
      await advance(const Duration(minutes: 5));
      await handler.play();
      await settle();
      await advance(s * 9);
      expect(history.recorded, isEmpty, reason: '29 s heard');
      await advance(s);
      expect(history.recorded, hasLength(1));
    });

    test('a seek forward does not count', () async {
      await playing([item(1)]);
      await advance(s * 5);
      await handler.seek(const Duration(minutes: 2));
      await settle();
      await advance(s * 24);
      expect(history.recorded, isEmpty, reason: '29 s heard');
      await advance(s);
      expect(history.recorded, hasLength(1));
    });

    test('buffering does not count', () async {
      await playing([item(1)]);
      await advance(s * 25);
      engine.push(
        EngineSnapshot(
          playing: true,
          processing: EngineProcessing.buffering,
          index: 0,
          updatePosition: engine.position,
          updateTime: clock.now,
        ),
      );
      await settle();
      await advance(s * 10);
      expect(history.recorded, isEmpty);
    });
  });

  group('plays', () {
    test('skipped before the threshold: not recorded; the next track is its '
        'own play', () async {
      await playing([item(1), item(2)]);
      await advance(s * 25);
      await handler.skipToNext();
      engine.position = Duration.zero;
      await settle();
      await advance(s * 29);
      expect(history.recorded, isEmpty);
      await advance(s);
      expect(history.recorded.single.trackId, MediaId.mediaStore(2));
      expect(history.recorded.single.playedAt, start.add(s * 25));
    });

    test('when a counted play ends, its heard time is written', () async {
      await playing([item(1), item(2)]);
      await advance(s * 45);
      expect(history.recorded.single.listened, s * 30);
      await handler.skipToNext();
      await settle();
      expect(history.updated.single.listened, s * 45);
      expect(history.updated.single.id, history.recorded.single.id);
    });

    test('repeat one: each time round is a play', () async {
      await handler.setRepeatMode(AudioServiceRepeatMode.one);
      await playing([item(1, length: s * 40)]);
      await advance(s * 40);
      // The engine starts the item again on its own.
      engine.position = Duration.zero;
      engine.push(
        EngineSnapshot(
          playing: true,
          processing: EngineProcessing.ready,
          index: 0,
          updateTime: clock.now,
        ),
      );
      await settle();
      expect(history.recorded, hasLength(1));
      expect(history.updated.single.listened, s * 40);

      await advance(s * 20);
      expect(history.recorded, hasLength(2));
      expect(history.recorded.last.playedAt, start.add(s * 40));
    });

    test('previous restarting the item starts a new play', () async {
      await playing([item(1)]);
      await advance(s * 35);
      await handler.skipToPrevious(); // more than 3 s: restarts
      await settle();
      await advance(s * 30);
      expect(history.recorded, hasLength(2));
    });

    test('a short seek back is the same play', () async {
      await playing([item(1)]);
      await advance(s * 20);
      await handler.seek(const Duration(seconds: 10));
      await settle();
      await advance(s * 10);
      expect(history.recorded, hasLength(1), reason: '30 s heard in one play');
    });

    test('an item that is not from the library is not recorded', () async {
      await playing([
        const MediaItem(
          id: 'test:a',
          title: 'Harness tone',
          duration: Duration(minutes: 1),
          extras: {OffbeatMediaItems.uriKey: 'file:///tmp/a.wav'},
        ),
      ]);
      await advance(const Duration(minutes: 1));
      expect(history.recorded, isEmpty);
    });

    test('a failed record is tried again on the next tick', () async {
      history.failNext = true;
      await playing([item(1)]);
      await advance(s * 30);
      expect(history.recorded, isEmpty);
      await advance(s);
      expect(history.recorded.single.listened, s * 31);
    });

    test('dispose ends the play and writes its heard time', () async {
      await playing([item(1)]);
      await advance(s * 50);
      await recorder.dispose();
      expect(history.updated.single.listened, s * 50);
    });
  });

  group('where the play started (WI-055)', () {
    const playlist = PlaylistPlaySource(4);
    final album = AlbumPlaySource(MediaId.mediaStore(104));

    test('a counted play is recorded with its queue\'s source, and the heard '
        'time update keeps it', () async {
      await handler.setQueue([item(1), item(2)], source: playlist);
      await handler.play();
      await settle();
      await advance(s * 45);
      expect(history.recorded.single.source, playlist);

      await handler.skipToNext();
      await settle();
      expect(history.updated.single.source, playlist);
    });

    test('the same rule counts: not at 29 s', () async {
      await handler.setQueue([item(1)], source: album);
      await handler.play();
      await settle();
      await advance(s * 29);
      expect(history.recorded, isEmpty);
      await advance(s);
      expect(history.recorded.single.source, album);
    });

    test('no source given: other', () async {
      await playing([item(1)]);
      await advance(s * 30);
      expect(history.recorded.single.source, PlaySource.other);
    });

    test('play next, add to queue and shuffle keep the source; the tracks '
        'they add play with it', () async {
      await handler.setQueue([item(1)], source: playlist);
      await handler.play();
      await settle();
      await handler.playNext([item(2)]);
      await handler.addToQueue([item(3)]);
      await handler.setShuffleMode(AudioServiceShuffleMode.all);
      await settle();
      expect(handler.queueSource, playlist);

      await handler.skipToNext();
      await settle();
      await advance(s * 30);
      expect(history.recorded.single.source, playlist);
    });

    test('a new queue plays with its own source; the play under way when it '
        'came keeps the old one', () async {
      await handler.setQueue([item(1)], source: playlist);
      await handler.play();
      await settle();
      await advance(s * 45);

      await handler.setQueue([item(2)], source: album);
      await handler.play();
      await settle();
      await advance(s * 30);
      expect([for (final e in history.recorded) e.source], [playlist, album]);
      expect(history.updated.single.source, playlist);
    });
  });
}

/// A [PlayEventRepository] that records what the recorder writes.
final class RecordingHistory implements PlayEventRepository {
  final recorded = <PlayEvent>[];
  final updated = <PlayEvent>[];
  bool failNext = false;

  @override
  Future<PlayEvent> record({
    required MediaId trackId,
    required DateTime playedAt,
    required Duration listened,
    PlaySource source = PlaySource.other,
  }) async {
    if (failNext) {
      failNext = false;
      throw StateError('disk full');
    }
    final event = PlayEvent(
      id: recorded.length + 1,
      trackId: trackId,
      playedAt: playedAt,
      listened: listened,
      source: source,
    );
    recorded.add(event);
    return event;
  }

  @override
  Future<bool> update(PlayEvent event) async {
    updated.add(event);
    return true;
  }

  @override
  Future<PlayEvent?> byId(int id) async => null;

  @override
  Future<List<PlayEvent>> all() async => recorded;

  @override
  Stream<int> watchPlayCount(MediaId trackId) => const Stream.empty();

  @override
  Stream<DateTime?> watchLastPlayed(MediaId trackId) => const Stream.empty();

  @override
  Future<bool> delete(int id) async => false;

  @override
  Future<int> clear() async => 0;
}
