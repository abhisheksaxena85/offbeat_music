// WI-046 session 3: Select mode's rules (S-75), without a widget: what is
// selected (a song twice in a playlist counts twice), Select all, the
// count and length, songs that leave the list, the length text, when Like
// becomes Unlike, and what the bulk bar's actions do (queue, likes, Add
// songs). Fictional tracks in an in-memory database; the player runs on the
// fake engine.
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/data/drift_track_repository.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/track.dart';
import 'package:offbeat_music/features/library/presentation/shared/select_mode.dart';
import 'package:offbeat_music/features/player/data/drift_saved_queue_repository.dart';
import 'package:offbeat_music/features/player/data/offbeat_audio_handler.dart';
import 'package:offbeat_music/features/player/data/queue_controls.dart';
import 'package:offbeat_music/features/playlists/data/drift_like_repository.dart';
import 'package:offbeat_music/features/playlists/data/drift_playlist_repository.dart';
import 'package:offbeat_music/features/playlists/data/like_providers.dart';
import 'package:offbeat_music/features/playlists/domain/like.dart';
import 'package:offbeat_music/l10n/app_localizations_en.dart';

import '../../../player/support/fake_audio_focus.dart';
import '../../../player/support/fake_playback_engine.dart';
import '../../../player/support/fake_source_availability.dart';
import '../../domain/fixtures.dart';

/// Fictional song [n], [seconds] long.
Track _song(int n, {int seconds = 200}) => sampleTrack().copyWith(
  id: MediaId.mediaStore(n),
  uri: 'content://media/external/audio/media/$n',
  title: 'Song $n',
  duration: Duration(seconds: seconds),
);

SelectItem _item(String key, Track track) => SelectItem(key: key, track: track);

void main() {
  final l10n = AppLocalizationsEn();
  final a = _song(1, seconds: 222); // 3:42
  final b = _song(2, seconds: 200); // 3:20
  final c = _song(3, seconds: 284); // 4:44
  // A playlist with song 1 twice (entries 10 and 13).
  final items = [
    _item('entry:10', a),
    _item('entry:11', b),
    _item('entry:12', c),
    _item('entry:13', a),
  ];

  group('SongSelection', () {
    test('a tap selects a row, a second tap clears it; rows are told apart '
        'by key, so a song twice in a playlist is two rows', () {
      var selection = const SongSelection();
      expect(selection.countIn(items), 0);
      selection = selection.toggle('entry:10');
      expect(selection.contains('entry:10'), isTrue);
      expect(selection.contains('entry:13'), isFalse);
      expect(selection.countIn(items), 1);
      selection = selection.toggle('entry:13');
      expect(selection.tracksIn(items), [a, a]);
      selection = selection.toggle('entry:10');
      expect(selection.tracksIn(items), [a]);
    });

    test('the selected songs come in the list\'s order, whatever the order '
        'of the taps', () {
      final selection = const SongSelection()
          .toggle('entry:12')
          .toggle('entry:10')
          .toggle('entry:11');
      expect(selection.tracksIn(items), [a, b, c]);
    });

    test('Select all, then Select none; an empty list is never "all"', () {
      final all = const SongSelection().allOf(items);
      expect(all.coversAll(items), isTrue);
      expect(all.countIn(items), 4);
      expect(all.clear().countIn(items), 0);
      expect(SongSelection.of('entry:11').coversAll(items), isFalse);
      expect(all.coversAll(const []), isFalse);
    });

    test('the count, songs and length follow the list as it is now: a row '
        'that left it leaves the selection', () {
      final selection = const SongSelection().allOf(items);
      final shorter = items.sublist(0, 2);
      expect(selection.countIn(shorter), 2);
      expect(selection.tracksIn(shorter), [a, b]);
      expect(selection.lengthIn(shorter), const Duration(seconds: 422));
      expect(selection.coversAll(shorter), isTrue);
    });

    test('the selected length adds up the selected rows (B-S75: 3:42 + '
        '4:44 + 3:12 = 11 min 38 s)', () {
      final d = _song(4, seconds: 192);
      final list = [...items, _item('entry:14', d)];
      final selection = const SongSelection()
          .toggle('entry:10')
          .toggle('entry:12')
          .toggle('entry:14');
      final length = selection.lengthIn(list);
      expect(length, const Duration(minutes: 11, seconds: 38));
      expect(selectLengthText(length, l10n), '11 min 38 s');
    });

    test('equal when the same rows are selected, whatever the order', () {
      expect(
        const SongSelection().toggle('x').toggle('y'),
        const SongSelection().toggle('y').toggle('x'),
      );
      expect(SongSelection.of('x'), isNot(SongSelection.of('y')));
    });
  });

  test('the length text: seconds, minutes and seconds, hours and minutes', () {
    expect(selectLengthText(Duration.zero, l10n), '0 s');
    expect(selectLengthText(const Duration(seconds: 42), l10n), '42 s');
    expect(
      selectLengthText(const Duration(minutes: 3, seconds: 5), l10n),
      '3 min 5 s',
    );
    expect(
      selectLengthText(
        const Duration(hours: 1, minutes: 12, seconds: 30),
        l10n,
      ),
      '1 hr 12 min',
    );
    expect(l10n.selectLength('11 min 38 s'), '11 min 38 s selected');
    expect(l10n.selectCount(3), '3 selected');
  });

  test('Like becomes Unlike only when every selected song is liked', () {
    final liked = {a.id, b.id};
    expect(selectAllLiked([a, b], liked), isTrue);
    expect(selectAllLiked([a, b, a], liked), isTrue);
    expect(selectAllLiked([a, c], liked), isFalse);
    expect(selectAllLiked(const [], liked), isFalse);
    expect(distinctSongs([a, b, a]), [a.id, b.id]);
  });

  group('SelectModeActions', () {
    late AppDatabase db;
    late FakePlaybackEngine engine;
    late OffbeatAudioHandler handler;
    late DriftLikeRepository likes;
    late DriftPlaylistRepository playlists;
    late SelectModeActions actions;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      final tracks = DriftTrackRepository(db);
      for (final t in [a, b, c, _song(4)]) {
        await tracks.save(t);
      }
      engine = FakePlaybackEngine();
      handler = OffbeatAudioHandler(
        engine,
        FakeSourceAvailability(),
        focus: FakeAudioFocus(),
        preferences: FakeInterruptionPreferences(),
      );
      likes = DriftLikeRepository(db);
      playlists = DriftPlaylistRepository(
        db,
        clock: () => DateTime.utc(2026, 12, 2, 9),
      );
      actions = SelectModeActions(
        queue: QueueControls(
          handler: handler,
          trackById: tracks.byId,
          albumArtwork: (_) async => null,
          savedQueues: DriftSavedQueueRepository(db),
          unknownArtist: 'Unknown artist',
        ),
        likes: LikeControls(likes, clock: () => DateTime.utc(2026, 12, 2, 10)),
        addToPlaylist: playlists.insert,
      );
    });

    tearDown(() async {
      if (!engine.disposed) await handler.dispose();
      await db.close();
    });

    List<String> queueIds() => [for (final i in handler.queue.value) i.id];

    test('Play next puts the songs after the current one, in order; Add to '
        'queue puts them at the end', () async {
      final queue = QueueControls(
        handler: handler,
        trackById: DriftTrackRepository(db).byId,
        albumArtwork: (_) async => null,
        savedQueues: DriftSavedQueueRepository(db),
        unknownArtist: 'Unknown artist',
      );
      await queue.playTracks([_song(4), a]);
      await actions.playNext([b, c]);
      expect(queueIds(), [
        _song(4).id.value,
        b.id.value,
        c.id.value,
        a.id.value,
      ]);
      await actions.addToQueue([c]);
      expect(queueIds().last, c.id.value);
      expect(queueIds(), hasLength(5));
    });

    test('Like likes each song once; a song liked before keeps its date '
        '(its place in Liked songs)', () async {
      final before = DateTime.utc(2026, 11, 1);
      await likes.save(Like(trackId: b.id, likedAt: before));
      final count = await actions.like([a, b, a], {b.id});
      expect(count, 2);
      final stored = {for (final l in await likes.all()) l.trackId: l.likedAt};
      expect(stored.keys, unorderedEquals([a.id, b.id]));
      expect(stored[b.id], before);
      expect(stored[a.id], DateTime.utc(2026, 12, 2, 10));
    });

    test('Unlike unlikes every selected song', () async {
      await actions.like([a, b, c], const {});
      expect(await actions.unlike([a, c, a]), 2);
      expect([for (final l in await likes.all()) l.trackId], [b.id]);
    });

    test('Add to <playlist> adds the songs at its end, in order (a song '
        'already there is added again, as Add to playlist does)', () async {
      final made = await playlists.create(name: 'Monday, gently');
      await playlists.insert(made.id, [c.id]);
      await actions.addTo(made.id, [a, c]);
      expect(
        [for (final e in await playlists.entries(made.id)) e.trackId],
        [c.id, a.id, c.id],
      );
    });
  });
}
