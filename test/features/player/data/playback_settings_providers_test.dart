// WI-042: the stored speed, normalise volume and gapless settings reach the
// audio handler at start-up and on every change. Fake store, fake engine.
// WI-043 session 3: crossfade too (Studio's length, Simple's default).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/data/audio_providers.dart';
import 'package:offbeat_music/features/player/data/crossfade_engine.dart';
import 'package:offbeat_music/features/player/data/media_items.dart';
import 'package:offbeat_music/features/player/data/offbeat_audio_handler.dart';
import 'package:offbeat_music/features/player/data/playback_settings_providers.dart';
import 'package:offbeat_music/features/settings/data/settings_providers.dart';
import 'package:offbeat_music/features/settings/domain/settings_repository.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';
import 'package:audio_service/audio_service.dart';

import '../../settings/support.dart';
import '../support/fake_audio_focus.dart';
import '../support/fake_playback_engine.dart';
import '../support/fake_source_availability.dart';
import '../support/fake_timers.dart';

MediaItem item(int n, {double? gainDb}) => MediaItem(
  id: 'ms:$n',
  title: 'Song $n',
  extras: {
    OffbeatMediaItems.uriKey: 'content://media/external/audio/$n',
    OffbeatMediaItems.trackGainKey: ?gainDb,
  },
);

void main() {
  late FakePlaybackEngine engine;
  late FakeTimers timers;
  late OffbeatAudioHandler handler;

  setUp(() {
    engine = FakePlaybackEngine();
    timers = FakeTimers();
    handler = OffbeatAudioHandler(
      engine,
      FakeSourceAvailability(),
      focus: FakeAudioFocus(),
      preferences: FakeInterruptionPreferences(),
      timer: timers.start,
    );
  });

  tearDown(() => handler.dispose());

  ProviderContainer start(SettingsRepository store) {
    final container = ProviderContainer(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(store),
        audioHandlerProvider.overrideWithValue(handler),
      ],
    );
    addTearDown(container.dispose);
    // Read once, as start-up does; nothing listens to it afterwards.
    container.read(playbackSettingsSyncProvider);
    return container;
  }

  Future<void> settle() => pumpEventQueue();

  test('at start-up the defaults change nothing', () async {
    start(await freshStore());
    await settle();
    expect(engine.calls, isEmpty);
    expect(engine.speed, 1);
  });

  test('stored values play from start-up on', () async {
    final store = await freshStore();
    await store.setPlaybackSpeed(1.5);
    await store.setNormaliseVolume(true);
    await store.setGapless(false);
    await handler.updateQueue([item(1, gainDb: -6.0206), item(2)]);

    start(store);
    await settle();

    expect(engine.speed, 1.5);
    expect(engine.volume, closeTo(0.5, 1e-4));
    await handler.play();
    engine.autoAdvance(1);
    await settle();
    expect(engine.snapshot.playing, isFalse);
    expect(handler.playbackState.value.playing, isTrue);
  });

  test('a change in Settings plays at once', () async {
    final c = start(await freshStore());
    await handler.updateQueue([item(1, gainDb: -6.0206)]);
    await settle();

    await c.read(playbackSpeedSettingProvider.notifier).set(0.75);
    await c.read(normaliseVolumeSettingProvider.notifier).set(true);
    await settle();
    expect(engine.speed, 0.75);
    expect(engine.volume, closeTo(0.5, 1e-4));

    await c.read(normaliseVolumeSettingProvider.notifier).set(false);
    await settle();
    expect(engine.volume, 1);
  });

  group('crossfade (WI-043)', () {
    late FakePlaybackEngine second;

    setUp(() async {
      await handler.dispose();
      second = FakePlaybackEngine();
      handler = OffbeatAudioHandler(
        engine,
        FakeSourceAvailability(),
        focus: FakeAudioFocus(),
        preferences: FakeInterruptionPreferences(),
        secondPlayer: CrossfadePlayer(second),
        timer: timers.start,
      );
    });

    test('off by default (ADR-006): the second player gets nothing', () async {
      start(await freshStore());
      await settle();
      expect(handler.crossfade, isNull);
      expect(second.sources, isEmpty);
    });

    test(
      'Studio: on with the stored length; every change plays at once',
      () async {
        final store = await freshStore();
        await store.setAppMode(AppMode.studio);
        await store.setCrossfadeEnabled(true);
        await store.setCrossfadeSeconds(9);
        final c = start(store);
        await settle();
        expect(handler.crossfade, const Duration(seconds: 9));

        await c.read(crossfadeSecondsSettingProvider.notifier).set(3);
        await settle();
        expect(handler.crossfade, const Duration(seconds: 3));
        await c.read(crossfadeEnabledSettingProvider.notifier).set(false);
        await settle();
        expect(handler.crossfade, isNull);
      },
    );

    test('Simple: the switch uses the default length; the mode switch '
        'follows', () async {
      final store = await freshStore();
      await store.setAppMode(AppMode.simple);
      await store.setCrossfadeSeconds(11);
      final c = start(store);
      await c.read(crossfadeEnabledSettingProvider.notifier).set(true);
      await settle();
      expect(
        handler.crossfade,
        const Duration(seconds: SettingsDefaults.crossfadeSeconds),
      );

      await c.read(appModeSettingProvider.notifier).set(AppMode.studio);
      await settle();
      expect(handler.crossfade, const Duration(seconds: 11));
    });
  });
}
