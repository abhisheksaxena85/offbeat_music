// The widgets' data bridge (WI-050) on the real OffbeatAudioHandler over
// the fake engine, the real settings store (mock preferences) and a fake
// widget store: what the widgets get when nothing plays, on a track
// change, play / pause, in each mode, and the Studio progress tick.
import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/accent/accent_palette.dart';
import 'package:offbeat_music/features/player/data/audio_providers.dart';
import 'package:offbeat_music/features/player/data/media_items.dart';
import 'package:offbeat_music/features/player/data/offbeat_audio_handler.dart';
import 'package:offbeat_music/features/player/data/playback_providers.dart';
import 'package:offbeat_music/features/settings/data/settings_providers.dart';
import 'package:offbeat_music/features/settings/domain/settings_repository.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';
import 'package:offbeat_music/features/widgets/data/widget_providers.dart';
import 'package:offbeat_music/features/widgets/domain/widget_snapshot.dart';

import '../../player/support/fake_audio_focus.dart';
import '../../player/support/fake_playback_clock.dart';
import '../../player/support/fake_playback_engine.dart';
import '../../player/support/fake_source_availability.dart';
import '../../settings/support.dart';
import '../support/fake_widget_store.dart';

/// Fictional queue items (no real music); item n lasts n minutes; odd items
/// have artwork (a local file, never opened here: thumbnails are faked).
MediaItem item(int n) => MediaItem(
  id: 'ms:$n',
  title: 'Song $n',
  artist: 'Artist $n',
  duration: Duration(minutes: n),
  artUri: n.isOdd ? Uri.file('/art/cover$n.jpg') : null,
  extras: {OffbeatMediaItems.uriKey: 'content://media/external/audio/media/$n'},
);

void main() {
  late FakePlaybackEngine engine;
  late FakePlaybackClock clock;
  late OffbeatAudioHandler handler;
  late SettingsRepository settings;
  late FakeWidgetStore store;
  late FakeThumbnails thumbnails;
  late ProviderContainer container;
  final items = [for (var n = 1; n <= 5; n++) item(n)];
  final fallback = AccentPalette.fallback;

  Future<void> start({AppMode mode = AppMode.simple}) async {
    settings = await freshStore();
    await settings.setAppMode(mode);
    container = ProviderContainer.test(
      overrides: [
        audioHandlerProvider.overrideWithValue(handler),
        playbackClockProvider.overrideWithValue(clock.clock),
        settingsRepositoryProvider.overrideWithValue(settings),
        homeWidgetStoreProvider.overrideWithValue(store),
        widgetThumbnailsProvider.overrideWithValue(thumbnails),
        widgetProcessIdProvider.overrideWithValue(777),
      ],
    );
    // Read once, as start-up's appReady leaves it: after S-01 nothing
    // listens (Riverpod pauses an unlistened provider's own listeners).
    container.read(homeWidgetSyncProvider);
    await pumpEventQueue();
  }

  setUp(() {
    clock = FakePlaybackClock();
    engine = FakePlaybackEngine()..now = () => clock.now;
    handler = OffbeatAudioHandler(
      engine,
      FakeSourceAvailability(),
      focus: FakeAudioFocus(),
      preferences: FakeInterruptionPreferences(),
    );
    store = FakeWidgetStore();
    thumbnails = FakeThumbnails();
  });

  tearDown(() async {
    container.dispose();
    if (!engine.disposed) await handler.dispose();
  });

  test('nothing played yet: the widgets show "Nothing playing"', () async {
    await start();

    expect(store.redraws, 1);
    expect(store.values[WidgetKeys.hasTrack], false);
    expect(store.values[WidgetKeys.playing], false);
    expect(store.values[WidgetKeys.title], '');
    expect(store.values[WidgetKeys.studio], false);
    expect(store.values[WidgetKeys.processId], 777);
    expect(
      store.values[WidgetKeys.accent],
      widgetColor(fallback.accentDark.toARGB32()),
    );
    expect(
      store.values[WidgetKeys.onAccent],
      widgetColor(fallback.onAccent.toARGB32()),
    );
  });

  test('a restored session shows paused, with its song and artwork', () async {
    await start();
    // As start-up restores it (WI-025): queue set, not playing.
    await handler.setQueue(items, startIndex: 2);
    await pumpEventQueue();

    expect(store.values[WidgetKeys.hasTrack], true);
    expect(store.values[WidgetKeys.title], 'Song 3');
    expect(store.values[WidgetKeys.artist], 'Artist 3');
    expect(store.values[WidgetKeys.artwork], '/thumbs/cover3.jpg-432.png');
    expect(store.values[WidgetKeys.playing], false);
  });

  test('AC2: a track change reaches the widgets well within 2 s', () async {
    await start();
    await handler.setQueue(items);
    await handler.play();
    await pumpEventQueue();
    expect(store.values[WidgetKeys.title], 'Song 1');

    final watch = Stopwatch()..start();
    final redraws = store.redraws;
    await handler.skipToNext();
    while (store.values[WidgetKeys.title] != 'Song 2') {
      if (watch.elapsed > const Duration(seconds: 2)) break;
      await pumpEventQueue(times: 1);
    }
    watch.stop();

    expect(store.values[WidgetKeys.title], 'Song 2');
    expect(store.values[WidgetKeys.artwork], '');
    expect(store.values[WidgetKeys.playing], true);
    expect(store.redraws, greaterThan(redraws));
    expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
  });

  test('play and pause flip the button', () async {
    await start();
    await handler.setQueue(items);
    await handler.play();
    await pumpEventQueue();
    expect(store.values[WidgetKeys.playing], true);

    await handler.pause();
    await pumpEventQueue();
    expect(store.values[WidgetKeys.playing], false);
  });

  test('Simple: no progress, no up next, and no progress timer', () async {
    await start();
    await handler.setQueue(items);
    await handler.play();
    await pumpEventQueue();

    expect(store.values[WidgetKeys.progress], -1);
    expect(store.values[WidgetKeys.upNextCount], 0);
    expect(store.values[WidgetKeys.upNextTitle(0)], '');
    expect(clock.active, 0);
  });

  test('Studio: the next three songs in play order, with thumbnails', () async {
    await start(mode: AppMode.studio);
    await handler.setQueue(items, startIndex: 1);
    await pumpEventQueue();

    expect(store.values[WidgetKeys.studio], true);
    expect(store.values[WidgetKeys.upNextCount], 3);
    expect(
      [for (var i = 0; i < 3; i++) store.values[WidgetKeys.upNextTitle(i)]],
      ['Song 3', 'Song 4', 'Song 5'],
    );
    expect(
      store.values[WidgetKeys.upNextArtwork(0)],
      '/thumbs/cover3.jpg-108.png',
    );
    expect(store.values[WidgetKeys.upNextArtwork(1)], '');
  });

  test(
    'Studio: progress moves every 10 s while playing, stops when paused',
    () async {
      await start(mode: AppMode.studio);
      await handler.setQueue(items); // Song 1: 1 minute
      await pumpEventQueue();
      expect(store.values[WidgetKeys.progress], 0);
      expect(clock.active, 0);

      await handler.play();
      await pumpEventQueue();
      expect(clock.active, 1);
      expect(clock.periods.last, widgetProgressTick);

      clock.elapse(widgetProgressTick);
      await pumpEventQueue();
      // 10 s of 60.
      expect(store.values[WidgetKeys.progress], 167);

      clock.elapse(widgetProgressTick);
      await pumpEventQueue();
      expect(store.values[WidgetKeys.progress], 333);

      await handler.pause();
      await pumpEventQueue();
      expect(clock.active, 0);
    },
  );

  test('switching mode updates the widgets', () async {
    await start();
    await handler.setQueue(items);
    await pumpEventQueue();
    expect(store.values[WidgetKeys.studio], false);

    await container.read(appModeSettingProvider.notifier).set(AppMode.studio);
    await pumpEventQueue();
    expect(store.values[WidgetKeys.studio], true);
    expect(store.values[WidgetKeys.upNextCount], 3);
  });

  test('a snapshot that changes nothing shown does not redraw', () async {
    await start();
    await handler.setQueue(items);
    await pumpEventQueue();
    final redraws = store.redraws;

    // A seek changes the handler's state but nothing Simple shows.
    await handler.seek(const Duration(seconds: 20));
    await pumpEventQueue();
    expect(store.redraws, redraws);
  });
}
