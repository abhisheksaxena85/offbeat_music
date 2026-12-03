// WI-058 session 1 (AC1): Bass boost and Wider stereo are stored per
// output, played from start-up (with the equalizer's sync, before
// playback), restored after a restart, applied to both crossfade players,
// and hidden (never applied) when the phone lacks them. Fake store, fake
// outputs (fictional device names), fake device effects.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/data/audio_output_providers.dart';
import 'package:offbeat_music/features/player/data/audio_providers.dart';
import 'package:offbeat_music/features/player/data/crossfade_engine.dart';
import 'package:offbeat_music/features/player/data/effects_providers.dart';
import 'package:offbeat_music/features/player/data/equalizer_providers.dart';
import 'package:offbeat_music/features/player/data/offbeat_audio_handler.dart';
import 'package:offbeat_music/features/player/domain/audio_output.dart';
import 'package:offbeat_music/features/player/domain/sound_effects.dart';
import 'package:offbeat_music/features/settings/data/settings_providers.dart';
import 'package:offbeat_music/features/settings/domain/effect_settings.dart';
import 'package:offbeat_music/features/settings/domain/settings_repository.dart';

import '../../settings/support.dart';
import '../presentation/now_playing_support.dart' show FakeOutputs;
import '../support/fake_audio_focus.dart';
import '../support/fake_device_effects.dart';
import '../support/fake_playback_engine.dart';
import '../support/fake_source_availability.dart';

const buds = AudioOutput(AudioOutputKind.bluetooth, name: 'Studio Buds');
const bass = SoundEffect.bassBoost;
const wide = SoundEffect.widerStereo;

void main() {
  late FakeOutputs outputs;
  late FakeDeviceEffects first;
  late FakeDeviceEffects second;
  late OffbeatAudioHandler handler;

  OffbeatAudioHandler crossfadeHandler() => OffbeatAudioHandler(
    FakePlaybackEngine(),
    FakeSourceAvailability(),
    focus: FakeAudioFocus(),
    preferences: FakeInterruptionPreferences(),
    effects: first,
    secondPlayer: CrossfadePlayer(FakePlaybackEngine(), effects: second),
  );

  setUp(() {
    outputs = FakeOutputs();
    first = FakeDeviceEffects();
    second = FakeDeviceEffects();
    handler = crossfadeHandler();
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
    // Start-up reads the equalizer's sync once; the effects start with it.
    container.read(equalizerSyncProvider);
    return container;
  }

  Future<void> settle() => pumpEventQueue();

  Future<void> store(
    ProviderContainer c,
    AudioOutput output,
    EffectSettings effects,
  ) => c.read(effectSettingProvider(output.routeId).notifier).set(effects);

  test('at start-up the speaker\'s effects play: both off at first', () async {
    start(await freshStore());
    await settle();
    expect(first.on, isEmpty);
    expect(second.on, isEmpty);
  });

  test('a switch plays at once on both crossfade players', () async {
    final c = start(await freshStore());
    await settle();
    await store(c, AudioOutput.speaker, const EffectSettings(bassBoost: true));
    await settle();
    expect(first.on, {bass});
    expect(second.on, {bass}, reason: 'the standby player gets it too');

    await store(
      c,
      AudioOutput.speaker,
      const EffectSettings(bassBoost: true, widerStereo: true),
    );
    await settle();
    expect(first.on, {bass, wide});
    expect(second.on, {bass, wide});
  });

  test(
    'stored per output: headphones in, their own; out, the speaker\'s',
    () async {
      final c = start(await freshStore());
      await settle();
      await store(
        c,
        AudioOutput.speaker,
        const EffectSettings(widerStereo: true),
      );
      await store(c, buds, const EffectSettings(bassBoost: true));
      await settle();
      expect(first.on, {wide});

      outputs.set([AudioOutput.speaker, buds]);
      await settle();
      expect(
        c.read(currentEffectsProvider),
        const EffectSettings(bassBoost: true),
      );
      expect(first.on, {bass});
      expect(second.on, {bass});

      outputs.set([AudioOutput.speaker]);
      await settle();
      expect(first.on, {wide});
    },
  );

  test(
    'after a restart each output\'s effects come back at start-up',
    () async {
      final before = start(await freshStore());
      await settle();
      await store(
        before,
        AudioOutput.speaker,
        const EffectSettings(bassBoost: true),
      );
      await store(before, buds, const EffectSettings(widerStereo: true));
      before.dispose();

      await handler.dispose();
      first = FakeDeviceEffects();
      second = FakeDeviceEffects();
      handler = crossfadeHandler();
      outputs.set([buds]);
      final after = start(await restartApp());
      await settle();
      expect(
        after.read(currentEffectsProvider),
        const EffectSettings(widerStereo: true),
      );
      // The speaker's effects may play until the first output reading, as
      // the equalizer's do (WI-041); then the buds' stay.
      expect(first.on, {wide}, reason: 'played from start-up, no playback');
      expect(second.on, {wide});
    },
  );

  group('a phone without an effect', () {
    test('lists only what it has, so its switch is hidden', () async {
      first.has = {bass};
      final c = start(await freshStore());
      expect(await c.read(availableEffectsProvider.future), {bass});
    });

    test('never gets the missing effect applied', () async {
      first.has = {bass};
      final c = start(await freshStore());
      await settle();
      await store(
        c,
        AudioOutput.speaker,
        const EffectSettings(bassBoost: true, widerStereo: true),
      );
      await settle();
      expect(first.on, {bass});
      expect(second.on, {bass});
    });

    test('a phone that cannot be asked shows no switches', () async {
      first.availableError = StateError('no effects');
      final c = start(await freshStore());
      expect(await c.read(availableEffectsProvider.future), isEmpty);
    });
  });

  test('a refused change is logged; the next one plays', () async {
    final c = start(await freshStore());
    await settle();
    first.refuseWith = StateError('refused');
    await store(c, AudioOutput.speaker, const EffectSettings(bassBoost: true));
    await settle();
    first.refuseWith = null;
    await store(
      c,
      AudioOutput.speaker,
      const EffectSettings(widerStereo: true),
    );
    await settle();
    expect(first.on, {wide});
  });

  test('without device effects nothing is available or applied', () async {
    final plain = OffbeatAudioHandler(
      FakePlaybackEngine(),
      FakeSourceAvailability(),
      focus: FakeAudioFocus(),
      preferences: FakeInterruptionPreferences(),
    );
    addTearDown(plain.dispose);
    await plain.applyEffects({bass});
    expect(await plain.availableEffects, isEmpty);
  });

  group('system Mono', () {
    test('reads the phone\'s state, null when it cannot', () async {
      final mono = FakeSystemMono(true);
      final c = ProviderContainer(
        overrides: [systemMonoProvider.overrideWithValue(mono)],
      );
      addTearDown(c.dispose);
      final listen = c.listen(monoAudioProvider, (_, _) {});
      addTearDown(listen.close);
      expect(await c.read(monoAudioProvider.future), isTrue);

      mono.state = false; // changed in Accessibility settings
      c.invalidate(monoAudioProvider);
      expect(await c.read(monoAudioProvider.future), isFalse);

      mono.error = StateError('no plugin');
      c.invalidate(monoAudioProvider);
      expect(await c.read(monoAudioProvider.future), isNull);
    });
  });
}
