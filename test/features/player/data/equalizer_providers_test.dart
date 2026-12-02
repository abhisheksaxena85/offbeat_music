// WI-041: the equalizer follows the output music plays to (settings kept
// per output, WI-021) and is played on the device's equalizer from
// start-up on; after a restart each output's settings come back. Fake
// store, fake outputs (fictional device names), fake device equalizer.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/data/audio_output_providers.dart';
import 'package:offbeat_music/features/player/data/audio_providers.dart';
import 'package:offbeat_music/features/player/data/equalizer_providers.dart';
import 'package:offbeat_music/features/player/data/offbeat_audio_handler.dart';
import 'package:offbeat_music/features/player/domain/audio_output.dart';
import 'package:offbeat_music/features/player/domain/eq_band_mapping.dart';
import 'package:offbeat_music/features/player/domain/eq_preset.dart';
import 'package:offbeat_music/features/settings/data/settings_providers.dart';
import 'package:offbeat_music/features/settings/domain/eq_settings.dart';
import 'package:offbeat_music/features/settings/domain/settings_repository.dart';

import '../../settings/support.dart';
import '../presentation/now_playing_support.dart' show FakeOutputs;
import '../support/fake_audio_focus.dart';
import '../support/fake_device_equalizer.dart';
import '../support/fake_playback_engine.dart';
import '../support/fake_source_availability.dart';

final fiveBand = DeviceEqualizerInfo(
  bands: [
    for (final hz in [60, 230, 910, 3600, 14000]) DeviceEqBand(hz * 1.0),
  ],
  minDb: -15,
  maxDb: 15,
);

const buds = AudioOutput(AudioOutputKind.bluetooth, name: 'Studio Buds');

EqSettings preset(String id) => EqSettings.preset(
  EqPreset.builtIns.firstWhere((p) => p.id == id),
  enabled: true,
);

void main() {
  late FakeOutputs outputs;
  late FakeDeviceEqualizer equalizer;
  late OffbeatAudioHandler handler;

  setUp(() {
    outputs = FakeOutputs();
    equalizer = FakeDeviceEqualizer()..ready(fiveBand);
    handler = OffbeatAudioHandler(
      FakePlaybackEngine(),
      FakeSourceAvailability(),
      focus: FakeAudioFocus(),
      preferences: FakeInterruptionPreferences(),
      equalizer: equalizer,
    );
  });

  tearDown(() => handler.dispose());

  ProviderContainer start(SettingsRepository store) {
    final container = ProviderContainer(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(store),
        audioHandlerProvider.overrideWithValue(handler),
        audioOutputsSourceProvider.overrideWithValue(outputs.stream),
      ],
    );
    addTearDown(container.dispose);
    // Read once, as start-up does; nothing listens to it afterwards (after
    // S-01 nothing listens to appReady either).
    container.read(equalizerSyncProvider);
    return container;
  }

  Future<void> settle() => pumpEventQueue();

  Future<void> store(ProviderContainer c, AudioOutput output, EqSettings eq) =>
      c.read(eqSettingProvider(output.routeId).notifier).set(eq);

  test(
    'at start-up the speaker\'s settings play (off, flat at first)',
    () async {
      start(await freshStore());
      await settle();
      expect(equalizer.calls, ['enabled(false)']);
    },
  );

  test('a change to the current output plays at once', () async {
    final c = start(await freshStore());
    await settle();
    await store(c, AudioOutput.speaker, preset('bass-boost'));
    await settle();
    expect(equalizer.calls.last, 'enabled(true)');
    expect(equalizer.gains, [
      8,
      closeTo(4.69, 0.01),
      closeTo(0.31, 0.01),
      0,
      0,
    ]);
  });

  test(
    'headphones in: their own settings; out: the speaker\'s again',
    () async {
      final c = start(await freshStore());
      await settle();
      await store(c, AudioOutput.speaker, preset('vocal'));
      await store(c, buds, preset('bass-boost'));
      await settle();
      expect(c.read(equalizerOutputProvider), AudioOutput.speaker);
      expect(equalizer.gains!.first, -2, reason: 'Vocal on the speaker');

      outputs.set([AudioOutput.speaker, buds]);
      await settle();
      expect(c.read(equalizerOutputProvider), buds);
      expect(c.read(currentEqProvider), preset('bass-boost'));
      expect(equalizer.gains!.first, 8, reason: 'Bass boost on the buds');

      outputs.set([AudioOutput.speaker]);
      await settle();
      expect(c.read(currentEqProvider), preset('vocal'));
      expect(equalizer.gains!.first, -2);
    },
  );

  test('after a restart each output\'s settings come back', () async {
    final first = start(await freshStore());
    await settle();
    await store(first, AudioOutput.speaker, preset('warm'));
    await store(first, buds, preset('bright'));
    first.dispose();

    equalizer.calls.clear();
    outputs.set([buds]);
    final second = start(await restartApp());
    await settle();
    expect(second.read(currentEqProvider), preset('bright'));
    expect(equalizer.calls.last, 'enabled(true)');
    expect(equalizer.gains!.last, closeTo(6.92, 0.01));
  });

  test('without a device equalizer the sync does nothing', () async {
    final plain = OffbeatAudioHandler(
      FakePlaybackEngine(),
      FakeSourceAvailability(),
      focus: FakeAudioFocus(),
      preferences: FakeInterruptionPreferences(),
    );
    addTearDown(plain.dispose);
    final container = ProviderContainer(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(await freshStore()),
        audioHandlerProvider.overrideWithValue(plain),
      ],
    );
    addTearDown(container.dispose);
    container.read(equalizerSyncProvider);
    await settle();
    expect(await container.read(equalizerMappingProvider.future), isNull);
  });

  test('the device mapping, once known', () async {
    final c = start(await freshStore());
    final mapping = await c.read(equalizerMappingProvider.future);
    expect(mapping!.slotOfBand, [0, 1, 3, 4, 6]);
  });
}
