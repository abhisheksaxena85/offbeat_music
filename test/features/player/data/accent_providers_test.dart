// AC4 of WI-025: the accent palette provider follows the current track and
// is cached per album. The accent engine is WI-016's with a fake decoder and
// palette computer (the real extraction is tested in
// test/design/accent/); the artwork reader is a fake over fictional bytes.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Color;

import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/accent/accent_engine.dart';
import 'package:offbeat_music/design/accent/accent_palette.dart';
import 'package:offbeat_music/features/player/data/accent_providers.dart';
import 'package:offbeat_music/features/player/data/audio_providers.dart';
import 'package:offbeat_music/features/player/data/media_items.dart';
import 'package:offbeat_music/features/player/data/offbeat_audio_handler.dart';
import 'package:offbeat_music/features/settings/data/settings_providers.dart';
import 'package:offbeat_music/features/settings/domain/fixed_accent.dart';
import 'package:offbeat_music/features/settings/domain/settings_repository.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../settings/support.dart';
import '../support/fake_audio_focus.dart';
import '../support/fake_playback_engine.dart';
import '../support/fake_source_availability.dart';

/// Track [n] of album [album] (fictional), showing the album's artwork as
/// `OffbeatMediaItems.fromTrack` builds it.
MediaItem track(int n, {required int album}) => MediaItem(
  id: 'ms:$n',
  title: 'Song $n',
  album: 'Album $album',
  artUri: Uri.file('/artwork/large/ms_$album'),
  extras: {
    OffbeatMediaItems.uriKey: 'content://media/external/audio/media/$n',
    OffbeatMediaItems.artworkIdKey: 'ms:$album',
  },
);

/// A distinct palette per album: [AccentPalette.fallback] with its dark
/// accent set from the artwork's first byte.
AccentPalette paletteOf(int album) =>
    AccentPalette.fallback.copyWith(accentDark: Color(0xFF000000 + album));

/// Reads fictional artwork: one byte, the album number, per album file.
final class FakeArtwork {
  /// Albums whose artwork cannot be read.
  Set<int> unreadable = {};

  /// Every URI read, in order.
  final reads = <Uri>[];

  /// When set, reads wait for it.
  Completer<void>? hold;

  Future<Uint8List?> read(Uri artwork) async {
    reads.add(artwork);
    await hold?.future;
    final album = int.parse(artwork.pathSegments.last.split('_').last);
    if (unreadable.contains(album)) return null;
    return Uint8List.fromList([album]);
  }
}

void main() {
  late FakePlaybackEngine engine;
  late OffbeatAudioHandler handler;
  late FakeArtwork artwork;
  late List<int> computed;
  late AccentEngine accent;
  late ProviderContainer container;
  late SettingsRepository settings;

  setUp(() async {
    // WI-039: the accent source and fixed colour come from the store.
    settings = await freshStore();
    engine = FakePlaybackEngine();
    handler = OffbeatAudioHandler(
      engine,
      FakeSourceAvailability(),
      focus: FakeAudioFocus(),
      preferences: FakeInterruptionPreferences(),
    );
    artwork = FakeArtwork();
    computed = [];
    accent = AccentEngine(
      decode: (bytes) async => bytes,
      compute: (rgba) async {
        computed.add(rgba.first);
        return paletteOf(rgba.first);
      },
    );
    container = ProviderContainer.test(
      overrides: [
        audioHandlerProvider.overrideWithValue(handler),
        accentEngineProvider.overrideWithValue(accent),
        artworkReaderProvider.overrideWithValue(artwork.read),
        settingsRepositoryProvider.overrideWithValue(settings),
      ],
    );
    // Kept alive and listened to, as the app theme will.
    container.listen(accentPaletteProvider, (_, _) {});
  });

  tearDown(() async {
    container.dispose();
    if (!engine.disposed) await handler.dispose();
  });

  /// The palette once the provider has settled.
  Future<AccentPalette> palette() async {
    await pumpEventQueue();
    return container.read(accentPaletteProvider.future);
  }

  test('nothing playing: Brass', () async {
    expect(await palette(), AccentPalette.fallback);
    expect(artwork.reads, isEmpty);
  });

  test('updates on track change; cached per album', () async {
    final queue = [
      track(1, album: 11),
      track(2, album: 11),
      track(3, album: 22),
      track(4, album: 11),
    ];
    await handler.setQueue(queue);
    expect(await palette(), paletteOf(11));

    // The next track of the same album: nothing read or computed again.
    await handler.skipToNext();
    expect(await palette(), paletteOf(11));
    expect(computed, [11]);
    expect(artwork.reads, hasLength(1));

    // Another album: its own palette.
    await handler.skipToNext();
    expect(await palette(), paletteOf(22));
    expect(computed, [11, 22]);

    // Back to the first album: from the cache, the file is not read.
    await handler.skipToNext();
    expect(await palette(), paletteOf(11));
    expect(computed, [11, 22]);
    expect(artwork.reads, [
      Uri.file('/artwork/large/ms_11'),
      Uri.file('/artwork/large/ms_22'),
    ]);
    expect(accent.isCached('ms:11'), isTrue);
    expect(accent.isCached('ms:22'), isTrue);
  });

  test(
    'the palette is also kept across queues (one engine for the app)',
    () async {
      await handler.setQueue([track(1, album: 11)]);
      expect(await palette(), paletteOf(11));
      await handler.setQueue([track(9, album: 33), track(8, album: 11)]);
      expect(await palette(), paletteOf(33));
      await handler.skipToNext();
      expect(await palette(), paletteOf(11));
      expect(computed, [11, 33]);
    },
  );

  test(
    'the previous palette stays the value while the next one is read',
    () async {
      await handler.setQueue([track(1, album: 11), track(2, album: 22)]);
      expect(await palette(), paletteOf(11));

      artwork.hold = Completer<void>();
      await handler.skipToNext();
      await pumpEventQueue();
      final loading = container.read(accentPaletteProvider);
      expect(loading.isLoading, isTrue);
      expect(loading.value, paletteOf(11), reason: 'cross-fades from it');

      artwork.hold!.complete();
      expect(await palette(), paletteOf(22));
    },
  );

  test('a track without artwork, or a queue emptied: Brass', () async {
    await handler.setQueue([
      track(1, album: 11),
      const MediaItem(
        id: 'ms:5',
        title: 'No artwork',
        extras: {
          OffbeatMediaItems.uriKey: 'content://media/external/audio/media/5',
        },
      ),
    ]);
    expect(await palette(), paletteOf(11));
    await handler.skipToNext();
    expect(await palette(), AccentPalette.fallback);

    await handler.setQueue(const []);
    expect(await palette(), AccentPalette.fallback);
  });

  test('artwork that cannot be read: Brass, not cached (it may appear '
      'after a scan)', () async {
    artwork.unreadable = {11};
    await handler.setQueue([track(1, album: 11), track(2, album: 22)]);
    expect(await palette(), AccentPalette.fallback);
    expect(accent.isCached('ms:11'), isFalse);
    expect(computed, isEmpty);

    artwork.unreadable = {};
    await handler.skipToNext();
    expect(await palette(), paletteOf(22));
    await handler.skipToPrevious();
    expect(await palette(), paletteOf(11), reason: 'read again, now there');
  });

  test('WI-039: "One fixed colour" gives the chosen swatch whatever plays; '
      'back to "From the artwork" gives the artwork\'s again', () async {
    await handler.setQueue([track(1, album: 11), track(2, album: 22)]);
    await handler.skipToNext();
    expect(await palette(), paletteOf(22));

    await container
        .read(accentSourceSettingProvider.notifier)
        .set(AccentSource.fixed);
    expect(await palette(), AccentPalette.fallback, reason: 'Brass');
    await container
        .read(fixedAccentSettingProvider.notifier)
        .set(FixedAccent.coral);
    expect(await palette(), FixedAccent.coral.palette);
    await handler.skipToPrevious();
    expect(await palette(), FixedAccent.coral.palette);

    await container
        .read(accentSourceSettingProvider.notifier)
        .set(AccentSource.artwork);
    expect(await palette(), paletteOf(11));
  });

  group('readLocalArtwork', () {
    test(
      'reads a local file; a missing one or another scheme gives null',
      () async {
        final folder = await Directory.systemTemp.createTemp('offbeat_art');
        addTearDown(() => folder.delete(recursive: true));
        final file = File('${folder.path}/ms_11');
        await file.writeAsBytes([1, 2, 3]);

        expect(await readLocalArtwork(file.uri), [1, 2, 3]);
        expect(await readLocalArtwork(Uri.file('${folder.path}/gone')), isNull);
        expect(
          await readLocalArtwork(Uri.parse('https://example.com/cover.jpg')),
          isNull,
          reason: 'the app makes no network calls',
        );
      },
    );
  });
}
