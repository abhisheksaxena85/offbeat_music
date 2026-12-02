// WI-041: the handler plays the equalizer settings on the device's
// equalizer (fake), read at the device's bands.
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/data/offbeat_audio_handler.dart';
import 'package:offbeat_music/features/player/domain/eq_band_mapping.dart';
import 'package:offbeat_music/features/player/domain/eq_preset.dart';
import 'package:offbeat_music/features/settings/domain/eq_settings.dart';

import '../support/fake_audio_focus.dart';
import '../support/fake_device_equalizer.dart';
import '../support/fake_playback_engine.dart';
import '../support/fake_source_availability.dart';
import '../support/fake_timers.dart';

final fiveBand = DeviceEqualizerInfo(
  bands: [
    for (final hz in [60, 230, 910, 3600, 14000]) DeviceEqBand(hz * 1.0),
  ],
  minDb: -15,
  maxDb: 15,
);

EqSettings preset(String id, {bool enabled = true}) => EqSettings.preset(
  EqPreset.builtIns.firstWhere((p) => p.id == id),
  enabled: enabled,
);

void main() {
  late FakePlaybackEngine engine;
  late FakeDeviceEqualizer equalizer;
  late OffbeatAudioHandler handler;

  OffbeatAudioHandler handlerWith(FakeDeviceEqualizer? equalizer) =>
      OffbeatAudioHandler(
        engine,
        FakeSourceAvailability(),
        focus: FakeAudioFocus(),
        preferences: FakeInterruptionPreferences(),
        equalizer: equalizer,
        timer: FakeTimers().start,
      );

  setUp(() {
    engine = FakePlaybackEngine();
    equalizer = FakeDeviceEqualizer();
    handler = handlerWith(equalizer);
  });

  tearDown(() async {
    if (!engine.disposed) await handler.dispose();
  });

  test('Bass boost on: device gains at its bands, then turned on', () async {
    equalizer.ready(fiveBand);
    await handler.applyEqualizer(preset('bass-boost'));
    expect(equalizer.calls, [
      'gains(8.00, 4.69, 0.31, 0.00, 0.00)',
      'enabled(true)',
    ]);
    final mapping = await handler.equalizerMapping!;
    expect(mapping.slotOfBand, [0, 1, 3, 4, 6]);
  });

  test('turning on waits for the device bands (first load)', () async {
    var done = false;
    final change = handler
        .applyEqualizer(preset('warm'))
        .then((_) => done = true);
    await pumpEventQueue();
    expect(equalizer.calls, isEmpty);
    expect(done, isFalse);

    equalizer.ready(fiveBand);
    await change;
    expect(equalizer.calls, [
      'gains(4.00, 3.13, 0.21, -0.56, 1.85)',
      'enabled(true)',
    ]);
  });

  test('off does not wait for the bands, and drops a waiting on', () async {
    final on = handler.applyEqualizer(preset('warm'));
    await handler.applyEqualizer(preset('warm', enabled: false));
    expect(equalizer.calls, ['enabled(false)']);

    equalizer.ready(fiveBand);
    await on;
    expect(equalizer.calls, ['enabled(false)'], reason: 'replaced by off');
    expect(equalizer.enabled, isFalse);
  });

  test('changes arrive in order; only the last of a burst applies', () async {
    equalizer.ready(fiveBand);
    await handler.applyEqualizer(preset('flat'));
    equalizer.calls.clear();

    final changes = [
      handler.applyEqualizer(preset('warm')),
      handler.applyEqualizer(preset('vocal')),
      handler.applyEqualizer(preset('bright')),
    ];
    await Future.wait(changes);
    expect(equalizer.calls, [
      'gains(-1.00, -0.56, 0.90, 4.33, 6.92)',
      'enabled(true)',
    ]);
  });

  test('the same settings again send nothing', () async {
    equalizer.ready(fiveBand);
    await handler.applyEqualizer(preset('vocal'));
    equalizer.calls.clear();
    await handler.applyEqualizer(preset('vocal'));
    expect(equalizer.calls, isEmpty);
  });

  test('a refused change fails; the next one tries again', () async {
    equalizer
      ..ready(fiveBand)
      ..refuseWith = StateError('no equalizer');
    await expectLater(
      handler.applyEqualizer(preset('vocal')),
      throwsStateError,
    );

    equalizer.refuseWith = null;
    await handler.applyEqualizer(preset('vocal'));
    expect(equalizer.calls, [
      'gains(-2.00, -0.13, 3.69, 3.11, -0.77)',
      'enabled(true)',
    ]);
  });

  test('bands the device cannot give: on fails, then asked again', () async {
    final first = handler.applyEqualizer(preset('warm'));
    equalizer.fail(StateError('no equalizer'));
    await expectLater(first, throwsStateError);
    expect(equalizer.infoReads, 1);

    // The failed mapping is not kept: the next change asks the device again.
    final second = handler.applyEqualizer(preset('warm'));
    await pumpEventQueue();
    expect(equalizer.infoReads, 2);
    equalizer.ready(fiveBand);
    await second;
    expect(equalizer.calls, [
      'gains(4.00, 3.13, 0.21, -0.56, 1.85)',
      'enabled(true)',
    ]);
    expect(equalizer.infoReads, 2, reason: 'a found mapping is kept');
  });

  test('without a device equalizer nothing happens', () async {
    await handler.dispose();
    engine = FakePlaybackEngine();
    handler = handlerWith(null);
    expect(handler.equalizerMapping, isNull);
    await handler.applyEqualizer(preset('bass-boost'));
  });

  test('a curve set by hand plays each slot on its bands', () async {
    equalizer.ready(fiveBand);
    await handler.applyEqualizer(
      EqSettings(
        enabled: true,
        presetId: null,
        gainsDb: const [1, 2, 3, 4, 5, 6, 7],
      ),
    );
    expect(equalizer.calls, [
      'gains(1.00, 2.00, 4.00, 5.00, 7.00)',
      'enabled(true)',
    ]);
  });
}
