// WI-037 session 1: the queue's source behind Now Playing's "Playing from"
// (owner decision 2026-12-02), the Up Next controller's commands, and the
// reorder ticker. Read through a ProviderContainer on the real
// OffbeatAudioHandler over the fake engine and the seeded library
// (fictional tracks).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/history/domain/play_source.dart';
import 'package:offbeat_music/features/home/presentation/shared/daily_mixes.dart';
import 'package:offbeat_music/features/home/presentation/shared/home_sections_controller.dart';
import 'package:offbeat_music/features/library/data/library_providers.dart';
import 'package:offbeat_music/features/library/domain/track.dart';
import 'package:offbeat_music/features/player/data/playback_providers.dart';
import 'package:offbeat_music/features/player/domain/repeat_mode.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_controller.dart';
import 'package:offbeat_music/features/player/presentation/shared/up_next_controller.dart';
import 'package:offbeat_music/features/player/presentation/shared/up_next_parts.dart';
import 'package:offbeat_music/features/playlists/data/like_providers.dart';
import 'package:offbeat_music/features/playlists/domain/playlist.dart';

import '../../../library/data/seeded_library.dart';
import '../now_playing_support.dart';

void main() {
  late NowPlayingFakes fakes;
  late ProviderContainer container;

  Future<void> start({List<DailyMix> mixes = const []}) async {
    fakes = await NowPlayingFakes.open();
    container = ProviderContainer.test(
      overrides: [
        ...fakes.overrides,
        homeDailyMixesProvider.overrideWith((ref) async => mixes),
        // No artwork store in a unit test (saved queues are queued again).
        albumArtworkFinderProvider.overrideWithValue((_) async => null),
      ],
    );
  }

  tearDown(() async {
    container.dispose();
    await fakes.close();
  });

  Future<void> settle() async {
    for (var i = 0; i < 4; i++) {
      await Future<void>.delayed(Duration.zero);
      await pumpEventQueue();
    }
  }

  T Function() watch<T>(ProviderListenable<T> provider) {
    final subscription = container.listen<T>(provider, (_, _) {});
    return subscription.read;
  }

  /// Queues seeded tracks as [source] would, from the first.
  Future<void> queue(List<(int, int)> tracks, PlaySource source) async {
    await fakes.handler.setQueue([
      for (final (album, n) in tracks) seedItem(album, n),
    ], source: source);
    await settle();
  }

  List<String> upNextTitles() => [
    for (final e in container.read(upNextEntriesProvider)) e.track.title,
  ];

  String title(int album, int n) => seedTrack(album, n).title;

  group('Playing from', () {
    test('queueSourceProvider follows each new queue; edits keep it', () async {
      await start();
      final source = watch(queueSourceProvider);
      expect(source(), PlaySource.other);
      await queue([(0, 0), (0, 1)], const PlaylistPlaySource(3));
      expect(source(), const PlaylistPlaySource(3));
      await fakes.handler.removeQueueItemAt(1);
      await settle();
      expect(source(), const PlaylistPlaySource(3));
      await queue([(1, 0)], PlaySource.liked);
      expect(source(), PlaySource.liked);
    });

    test('an album start, or any other, names the track\'s album', () async {
      await start();
      final source = watch(nowPlayingSourceProvider);
      expect(source(), isNull);
      await queue([(0, 0)], AlbumPlaySource(seedAlbumId(0)));
      expect(source(), NowPlayingAlbumSource(seedAlbums[0], seedAlbumId(0)));
      await queue([(1, 0)], PlaySource.other);
      expect(source(), NowPlayingAlbumSource(seedAlbums[1], seedAlbumId(1)));
    });

    test('a playlist by its name, following a rename; a deleted playlist '
        'falls back to the album', () async {
      await start();
      final playlists = container.read(playlistRepositoryProvider);
      final playlist = await playlists.create(name: 'Night walks');
      final source = watch(nowPlayingSourceProvider);
      await queue([(0, 0)], PlaylistPlaySource(playlist.id));
      expect(source(), NowPlayingPlaylistSource('Night walks', playlist.id));

      final renamed = await playlists.byId(playlist.id);
      await playlists.update(
        Playlist(
          id: renamed!.id,
          name: 'Night walks, slow',
          createdAt: renamed.createdAt,
          updatedAt: renamed.updatedAt,
        ),
      );
      await settle();
      expect(
        source(),
        NowPlayingPlaylistSource('Night walks, slow', playlist.id),
      );

      await playlists.delete(playlist.id);
      await settle();
      expect(source(), NowPlayingAlbumSource(seedAlbums[0], seedAlbumId(0)));
    });

    test('Liked songs', () async {
      await start();
      final source = watch(nowPlayingSourceProvider);
      await queue([(0, 0)], PlaySource.liked);
      expect(source(), const NowPlayingLikedSource());
    });

    test('an artist by name; an unknown artist falls back', () async {
      await start();
      final source = watch(nowPlayingSourceProvider);
      final track = seedTrack(0, 0);
      await queue([(0, 0)], ArtistPlaySource(track.artistId));
      expect(source(), NowPlayingArtistSource(track.artist, track.artistId));
      await queue([(0, 0)], ArtistPlaySource(seedArtistId(999)));
      expect(source(), NowPlayingAlbumSource(seedAlbums[0], seedAlbumId(0)));
    });

    test('today\'s mix by its kind; yesterday\'s mix falls back', () async {
      final tracks = <Track>[seedTrack(0, 0)];
      await start(
        mixes: [
          DailyMix(
            id: 'genre:jazz',
            kind: const GenreMixKind('Jazz'),
            tracks: tracks,
            leadArtists: const [],
          ),
        ],
      );
      final source = watch(nowPlayingSourceProvider);
      await queue([(0, 0)], const DailyMixPlaySource('genre:jazz'));
      expect(
        source(),
        const NowPlayingMixSource(GenreMixKind('Jazz'), 'genre:jazz'),
      );
      await queue([(0, 0)], const DailyMixPlaySource('library:4'));
      expect(source(), NowPlayingAlbumSource(seedAlbums[0], seedAlbumId(0)));
    });
  });

  group('Up Next commands', () {
    test('entries follow the play order; play, move, remove, clear', () async {
      await start();
      watch(upNextEntriesProvider);
      await queue([(0, 0), (0, 1), (0, 2), (0, 3)], PlaySource.other);
      final actions = container.read(upNextActionsProvider);
      expect(upNextTitles(), [title(0, 1), title(0, 2), title(0, 3)]);

      await actions.move(2, 0);
      await settle();
      expect(upNextTitles(), [title(0, 3), title(0, 1), title(0, 2)]);

      final second = container.read(upNextEntriesProvider)[1];
      await actions.remove(second.index);
      await settle();
      expect(upNextTitles(), [title(0, 3), title(0, 2)]);

      await actions.play(container.read(upNextEntriesProvider).last.index);
      await settle();
      expect(container.read(nowPlayingTrackProvider)!.title, title(0, 2));

      await actions.clear();
      await settle();
      expect(upNextTitles(), isEmpty);
      expect(container.read(nowPlayingTrackProvider)!.title, title(0, 2));
    });

    test('shuffle and repeat', () async {
      await start();
      final modes = watch(nowPlayingModesProvider);
      await queue([(0, 0), (0, 1)], PlaySource.other);
      final actions = container.read(upNextActionsProvider);
      await actions.toggleShuffle();
      await settle();
      expect(modes().shuffle, isTrue);
      await actions.cycleRepeat();
      await settle();
      expect(modes().repeat, RepeatMode.all);
    });

    test('a saved queue keeps the play order and plays again', () async {
      await start();
      final saved = watch(upNextSavedQueuesProvider);
      await queue([(0, 0), (0, 1), (0, 2)], const PlaylistPlaySource(1));
      final actions = container.read(upNextActionsProvider);
      await actions.move(1, 0);
      await settle();

      final queue1 = await actions.saveQueue('  Evening  ');
      await settle();
      expect(queue1.name, 'Evening');
      expect(saved().single.name, 'Evening');
      expect(saved().single.trackCount, 3);

      await fakes.handler.setQueue([seedItem(5, 0)]);
      await settle();
      expect(await actions.playSavedQueue(queue1.id), isTrue);
      await settle();
      expect(container.read(nowPlayingTrackProvider)!.title, title(0, 0));
      expect(upNextTitles(), [title(0, 2), title(0, 1)]);
      expect(container.read(queueSourceProvider), PlaySource.other);

      expect(await actions.deleteSavedQueue(queue1.id), isTrue);
      await settle();
      expect(saved(), isEmpty);
    });
  });

  group('UpNextReorderTicker', () {
    test('ticks each time the row passes another, both ways', () {
      final ticker = UpNextReorderTicker()..start(2, count: 5, extent: 60);
      expect(ticker.slot, 2);
      expect(ticker.move(20), isFalse);
      expect(ticker.move(15), isTrue); // 35 → past half a row
      expect(ticker.slot, 3);
      expect(ticker.move(40), isFalse); // 75
      expect(ticker.move(30), isTrue); // 105
      expect(ticker.slot, 4);
      expect(ticker.move(200), isFalse); // the last slot
      expect(ticker.move(-305 - 35), isTrue); // 35 above where it started
      expect(ticker.slot, 1);
    });

    test('a scroll under the finger counts; nothing without a drag', () {
      final ticker = UpNextReorderTicker();
      expect(ticker.move(100), isFalse);
      expect(ticker.slot, isNull);
      ticker.start(0, count: 3, extent: 60);
      expect(ticker.move(-50), isFalse); // the first slot
      expect(ticker.move(50 + 31), isTrue);
      ticker.end();
      expect(ticker.slot, isNull);
      expect(ticker.move(60), isFalse);
    });
  });
}
