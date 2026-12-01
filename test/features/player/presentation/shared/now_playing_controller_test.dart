// The shared Now Playing controller (WI-036): read through a
// ProviderContainer as both layouts read it, on the real OffbeatAudioHandler
// over the fake engine and the seeded library (fictional tracks).
import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/accent/accent_palette.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/player/domain/repeat_mode.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_controller.dart';
import 'package:offbeat_music/features/playlists/data/like_providers.dart';

import '../../../library/data/seeded_library.dart';
import '../now_playing_support.dart';

void main() {
  late NowPlayingFakes fakes;
  late ProviderContainer container;

  setUp(() async {
    fakes = await NowPlayingFakes.open();
    container = ProviderContainer.test(overrides: fakes.overrides);
  });

  tearDown(() async {
    container.dispose();
    await fakes.close();
  });

  /// Lets the handler's streams and the database reach the providers.
  Future<void> settle() async {
    for (var i = 0; i < 3; i++) {
      await Future<void>.delayed(Duration.zero);
      await pumpEventQueue();
    }
  }

  /// Keeps [provider] listened to (auto-dispose providers stay alive) and
  /// returns a reader of its current value.
  T Function() watch<T>(ProviderListenable<T> provider) {
    final subscription = container.listen<T>(provider, (_, _) {});
    return subscription.read;
  }

  NowPlayingActions actions() => container.read(nowPlayingActionsProvider);

  group('NowPlayingTrack', () {
    test('shows a queue item: title, artist, album, length, local sleeve', () {
      final item = MediaItem(
        id: 'ms:7',
        title: 'Salt in the Wiring',
        artist: 'Mira Solanke',
        album: 'Low Tide',
        duration: const Duration(minutes: 3, seconds: 42),
        artUri: Uri.file('/artwork/large/ms_101'),
      );
      final track = NowPlayingTrack.of(item);
      expect(track.id, 'ms:7');
      expect(track.trackId, MediaId.mediaStore(7));
      expect(track.title, 'Salt in the Wiring');
      expect(track.artist, 'Mira Solanke');
      expect(track.album, 'Low Tide');
      expect(track.duration, const Duration(minutes: 3, seconds: 42));
      expect(track.artwork, Uri.file('/artwork/large/ms_101'));
      expect(track.image, isNotNull);
      expect(track, NowPlayingTrack.of(item));
    });

    test('missing tags read as empty; no sleeve from a non-file URI; an id '
        'that is not a library id cannot be liked or linked', () {
      final track = NowPlayingTrack.of(
        MediaItem(
          id: 'tone-1',
          title: 'Tone',
          artUri: Uri.parse('https://example.invalid/cover.jpg'),
        ),
      );
      expect(track.artist, isEmpty);
      expect(track.album, isEmpty);
      expect(track.duration, Duration.zero);
      expect(track.artwork, isNull);
      expect(track.image, isNull);
      expect(track.trackId, isNull);
    });
  });

  group('the current and the next track', () {
    test('nothing queued: no track, no next, not liked, Brass', () async {
      final track = watch(nowPlayingTrackProvider);
      final next = watch(nowPlayingNextProvider);
      final liked = watch(nowPlayingLikedProvider);
      final accent = watch(nowPlayingAccentProvider);
      await settle();
      expect(track(), isNull);
      expect(next(), isNull);
      expect(liked(), isFalse);
      expect(accent(), AccentPalette.fallback);
      expect(
        await container.read(nowPlayingLibraryTrackProvider.future),
        isNull,
      );
    });

    test(
      'follow the queue and skips; next wraps only with repeat all',
      () async {
        final track = watch(nowPlayingTrackProvider);
        final next = watch(nowPlayingNextProvider);
        await fakes.queue([(0, 0), (0, 1), (1, 0)]);
        await settle();
        expect(track()!.id, seedTrackId(0, 0).value);
        expect(track()!.title, seedTrack(0, 0).title);
        expect(next()!.id, seedTrackId(0, 1).value);

        await actions().next();
        await actions().next();
        await settle();
        expect(track()!.id, seedTrackId(1, 0).value);
        expect(next(), isNull, reason: 'the last track, repeat off');

        await actions().cycleRepeat(); // all
        await settle();
        expect(next()!.id, seedTrackId(0, 0).value);
      },
    );

    test('the library track gives the album and artist to link to', () async {
      final read = watch(nowPlayingLibraryTrackProvider);
      await fakes.queue([(4, 2)]);
      await settle();
      final track = read().value!;
      expect(track.albumId, seedAlbumId(4));
      expect(track.artistId, seedTrack(4, 2).artistId);
    });
  });

  group('actions', () {
    test('play / pause, next, previous and seek reach the player', () async {
      final playing = watch(nowPlayingPlayingProvider);
      final progress = watch(nowPlayingProgressProvider);
      final track = watch(nowPlayingTrackProvider);
      await fakes.queue([(0, 0), (0, 1), (0, 2)]);
      await settle();
      expect(playing(), isFalse);

      await actions().playPause();
      await settle();
      expect(playing(), isTrue);
      await actions().playPause();
      await settle();
      expect(playing(), isFalse);

      await actions().seek(const Duration(seconds: 80));
      await settle();
      expect(progress().position, const Duration(seconds: 80));
      expect(progress().duration, seedTrack(0, 0).duration);

      await actions().next();
      await settle();
      expect(track()!.id, seedTrackId(0, 1).value);
      await actions().previous();
      await settle();
      expect(track()!.id, seedTrackId(0, 0).value);
    });

    test('shuffle toggles; repeat goes off → all → one → off', () async {
      final modes = watch(nowPlayingModesProvider);
      await fakes.queue([(0, 0), (0, 1), (0, 2)]);
      await settle();
      expect(modes(), (shuffle: false, repeat: RepeatMode.off));

      await actions().toggleShuffle();
      await settle();
      expect(modes().shuffle, isTrue);
      await actions().toggleShuffle();
      await settle();
      expect(modes().shuffle, isFalse);

      final seen = <RepeatMode>[];
      for (var i = 0; i < 3; i++) {
        await actions().cycleRepeat();
        await settle();
        seen.add(modes().repeat);
      }
      expect(seen, [RepeatMode.all, RepeatMode.one, RepeatMode.off]);
    });

    test('like toggles the current track and is stored', () async {
      final liked = watch(nowPlayingLikedProvider);
      await fakes.queue([(2, 3)]);
      await settle();
      final id = seedTrackId(2, 3);
      final before = await container.read(isLikedProvider(id).future);
      expect(liked(), before);

      expect(await actions().toggleLike(), !before);
      await settle();
      expect(liked(), !before);
      expect(
        await container.read(likeRepositoryProvider).forTrack(id),
        before ? isNull : isNotNull,
      );

      expect(await actions().toggleLike(), before);
      await settle();
      expect(liked(), before);
    });

    test('like does nothing with nothing playing', () async {
      expect(await actions().toggleLike(), isNull);
    });
  });

  group('accent', () {
    test('follows the track change (fake palette per album)', () async {
      final accent = watch(nowPlayingAccentProvider);
      await fakes.queue([(0, 0), (1, 0)]);
      await settle();
      expect(accent(), fakePaletteOf(seedAlbums[0]));

      await actions().next();
      await settle();
      expect(accent(), fakePaletteOf(seedAlbums[1]));
      expect(accent(), isNot(fakePaletteOf(seedAlbums[0])));
    });
  });
}
