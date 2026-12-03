// WI-041 session 2: the Equalizer (S-50 `B-S50-Equalizer`, Studio only) on
// the app's fakes: the artboard's copy, presets, on / off, bands, reset and
// the output link, each stored for the output music plays to now; layouts
// at two phone sizes and two text sizes; 48 px band targets. WI-058: Bass
// boost and Wider stereo switches (until then hidden, ADR-008), stored per
// output and played on the device; only the effects the phone has. A 5-band device's bands in the seven slots
// (ADR-006). The iOS "Not available on iPhone" state is N/A (ADR-009).
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/controls/chips.dart';
import 'package:offbeat_music/design/components/controls/rows.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/features/player/domain/eq_band_mapping.dart';
import 'package:offbeat_music/features/player/domain/eq_preset.dart';
import 'package:offbeat_music/features/player/domain/sound_effects.dart';
import 'package:offbeat_music/features/player/presentation/shared/equalizer_controller.dart';
import 'package:offbeat_music/features/player/presentation/shared/equalizer_page.dart';
import 'package:offbeat_music/features/player/presentation/studio/studio_equalizer_view.dart';
import 'package:offbeat_music/features/settings/data/settings_providers.dart';
import 'package:offbeat_music/features/settings/domain/effect_settings.dart';
import 'package:offbeat_music/features/settings/domain/eq_settings.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../../../design/components/controls/harness.dart';
import '../../../library/presentation/library_app.dart';

const String _location = '/x/studio/equalizer';

Future<LibraryApp> _open(
  WidgetTester tester, {
  Set<SoundEffect>? phoneHas,
}) async {
  final s = await LibraryApp.launch(tester, AppMode.studio);
  if (phoneHas != null) s.app.effects.has = phoneHas;
  s.router.go(_location);
  await s.settleData();
  expect(find.byType(EqualizerPage), findsOneWidget);
  return s;
}

EqSettings _speaker(LibraryApp s) =>
    s.container.read(eqSettingProvider('speaker'));

EqPreset _preset(String id) =>
    EqPreset.builtIns.firstWhere((preset) => preset.id == id);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await LibraryApp.settle(tester);
}

Finder _chip(String label) => find.widgetWithText(OffbeatChip, label);

Finder _effect(String label) => find.widgetWithText(OffbeatSwitchRow, label);

void main() {
  testWidgets("the artboard's copy, with the effect switches (WI-058)", (
    tester,
  ) async {
    setScreen(tester, const Size(390, 844), 1);
    await _open(tester);

    expect(find.text('Equalizer'), findsOneWidget);
    expect(tester.widget<Text>(find.text('Equalizer')).style?.fontSize, 26);
    expect(find.text('Saved for Phone speaker'), findsOneWidget);
    expect(find.bySemanticsLabel('Equalizer on'), findsOneWidget);
    for (final label in ['Flat', 'Warm', 'Bass boost', 'Vocal', 'Bright']) {
      expect(_chip(label), findsOneWidget, reason: label);
    }
    for (final text in ['+12', '0', '-12']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    for (final hz in ['60', '150', '400', '1k', '2.4k', '6k', '15k']) {
      expect(find.text(hz), findsOneWidget, reason: hz);
    }
    expect(find.text('Equalizer is off'), findsOneWidget);
    expect(find.text('Reset to flat'), findsOneWidget);
    // Under the summary, above Reset: Bass boost, then Wider stereo with
    // its sub-line; both off on a fresh output.
    expect(_effect('Bass boost'), findsOneWidget);
    expect(_effect('Wider stereo'), findsOneWidget);
    expect(find.text('For headphones'), findsOneWidget);
    double top(Finder f) => tester.getTopLeft(f).dy;
    expect(
      top(find.text('Equalizer is off')),
      lessThan(top(_effect('Bass boost'))),
    );
    expect(top(_effect('Bass boost')), lessThan(top(_effect('Wider stereo'))));
    expect(
      top(_effect('Wider stereo')),
      lessThan(top(find.text('Reset to flat'))),
    );
    for (final label in ['Bass boost', 'Wider stereo']) {
      expect(tester.widget<OffbeatSwitchRow>(_effect(label)).value, isFalse);
      expect(tester.getSize(_effect(label)).height, greaterThanOrEqualTo(56));
    }
  });

  testWidgets('an effect switch is stored for the output and played', (
    tester,
  ) async {
    final s = await _open(tester);
    await _tap(tester, _effect('Bass boost'));
    expect(
      s.container.read(effectSettingProvider('speaker')),
      const EffectSettings(bassBoost: true),
    );
    expect(
      tester.widget<OffbeatSwitchRow>(_effect('Bass boost')).value,
      isTrue,
    );
    await LibraryApp.settle(tester);
    expect(s.app.effects.on, {SoundEffect.bassBoost});

    await _tap(tester, _effect('Wider stereo'));
    await _tap(tester, _effect('Bass boost'));
    expect(
      s.container.read(effectSettingProvider('speaker')),
      const EffectSettings(widerStereo: true),
    );
    await LibraryApp.settle(tester);
    expect(s.app.effects.on, {SoundEffect.widerStereo});
    // The equalizer is untouched, and Reset to flat leaves the effects.
    expect(_speaker(s), EqSettings.initial);
    await _tap(tester, find.text('Reset to flat'));
    expect(
      s.container.read(effectSettingProvider('speaker')),
      const EffectSettings(widerStereo: true),
    );
  });

  testWidgets('only the effects the phone has are shown', (tester) async {
    await _open(tester, phoneHas: {SoundEffect.bassBoost});
    expect(_effect('Bass boost'), findsOneWidget);
    expect(_effect('Wider stereo'), findsNothing);
    expect(find.text('For headphones'), findsNothing);
  });

  testWidgets('a phone with neither shows no effect group', (tester) async {
    await _open(tester, phoneHas: {});
    expect(find.byType(OffbeatSwitchRow), findsNothing);
    expect(find.text('Reset to flat'), findsOneWidget);
  });

  testWidgets('a preset is stored for the speaker and turns it on', (
    tester,
  ) async {
    final s = await _open(tester);
    await _tap(tester, _chip('Warm'));
    expect(_speaker(s), EqSettings.preset(_preset('warm'), enabled: true));
    expect(find.text('Warm: up to +4 dB'), findsOneWidget);
    expect(tester.widget<OffbeatChip>(_chip('Warm')).selected, isTrue);
    expect(tester.widget<OffbeatChip>(_chip('Flat')).selected, isFalse);

    await _tap(tester, find.bySemanticsLabel('Equalizer on'));
    expect(_speaker(s).enabled, isFalse);
    expect(_speaker(s).presetId, 'warm', reason: 'the curve stays');
    expect(find.text('Equalizer is off'), findsOneWidget);

    await _tap(tester, find.text('Reset to flat'));
    expect(_speaker(s), EqSettings.preset(_preset('flat'), enabled: false));
  });

  testWidgets('a band dragged or stepped: a custom curve, on', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    final s = await _open(tester);
    final band = find.bySemanticsLabel('1k hertz');
    expect(band, findsOneWidget);
    final rect = tester.getRect(band);
    // The top of the track is +12 dB.
    await tester.tapAt(Offset(rect.center.dx, rect.top + 1));
    await LibraryApp.settle(tester);
    expect(_speaker(s).presetId, isNull);
    expect(_speaker(s).enabled, isTrue);
    expect(_speaker(s).gainsDb, [0, 0, 0, 12, 0, 0, 0]);
    expect(find.text('Custom: up to +12 dB'), findsOneWidget);

    // From the middle (0 dB) to the bottom (-12 dB).
    await tester.drag(band, const Offset(0, 88));
    await LibraryApp.settle(tester);
    expect(_speaker(s).gainsDb[3], -12);

    final semantics = tester.getSemantics(band);
    expect(semantics.value, '-12 decibels');
    expect(semantics.increasedValue, '-11 decibels');
    semantics.owner!.performAction(semantics.id, SemanticsAction.increase);
    await LibraryApp.settle(tester);
    expect(_speaker(s).gainsDb[3], -11);
  });

  testWidgets('"Saved for …" opens Output below the Studio tab', (
    tester,
  ) async {
    final s = await _open(tester);
    await _tap(tester, find.text('Saved for Phone speaker'));
    expect(s.location(), '/x/studio/output');
  });

  for (final size in screenSizes) {
    testWidgets('band targets are at least 48 wide and the track tall '
        '($size)', (tester) async {
      setScreen(tester, size, 1);
      await _open(tester);
      for (final hz in ['60', '150', '400', '1k', '2.4k', '6k', '15k']) {
        final rect = tester.getRect(find.bySemanticsLabel('$hz hertz'));
        expect(rect.width, greaterThanOrEqualTo(48), reason: hz);
        expect(rect.height, EqualizerBands.trackHeight);
      }
    });
  }

  for (final size in screenSizes) {
    for (final scale in textScales) {
      testWidgets('lays out at $size, text ×$scale', (tester) async {
        setScreen(tester, size, scale);
        await _open(tester);
        expect(tester.takeException(), isNull);
        // The frequencies never run into each other: at least 4 px apart
        // (WI-051: at 2.0 on a 360 px phone "150" and "400" read
        // "150400").
        const bands = ['60', '150', '400', '1k', '2.4k', '6k', '15k'];
        final names = [for (final hz in bands) tester.getRect(find.text(hz))];
        for (var i = 1; i < names.length; i++) {
          expect(
            names[i].left - names[i - 1].right,
            greaterThanOrEqualTo(4 - 1e-9),
            reason: '${bands[i - 1]} | ${bands[i]}',
          );
        }
        final reset = find.text('Reset to flat');
        await tester.scrollUntilVisible(
          reset,
          100,
          scrollable: find
              .descendant(
                of: find.byType(StudioEqualizerView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();
        expect(reset.hitTestable(), findsOneWidget);
        expect(_effect('Wider stereo').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets("a 5-band device: its bands in their slots, two empty", (
    tester,
  ) async {
    final mapping = EqBandMapping(
      DeviceEqualizerInfo(
        bands: [
          for (final hz in [60, 230, 910, 3600, 14000]) DeviceEqBand(hz * 1.0),
        ],
        minDb: -15,
        maxDb: 15,
      ),
    );
    final eq = EqSettings.preset(_preset('bass-boost'), enabled: true);
    final slots = equalizerSlots(eq, mapping);
    final moved = <(int, int)>[];
    await pumpControl(
      tester,
      StudioEqualizerView(
        values: EqualizerValues(
          enabled: true,
          presetId: 'bass-boost',
          slots: slots,
          output: 'Studio Buds',
          outputIsSpeaker: false,
          summary: 'Bass boost: up to +8 dB',
        ),
        actions: EqualizerActions(
          onBack: () {},
          onEnabled: (_) {},
          onPreset: (_) {},
          onSlot: (slot, gain) => moved.add((slot, gain)),
          onReset: () {},
          onOutput: () {},
        ),
      ),
      theme: OffbeatTheme.dark,
    );
    for (final hz in ['60', '230', '910', '3.6k', '14k']) {
      expect(find.text(hz), findsOneWidget, reason: hz);
    }
    for (final hz in ['150', '400', '6k']) {
      expect(find.text(hz), findsNothing, reason: hz);
    }
    expect(find.bySemanticsLabel(RegExp(r'hertz$')), findsNWidgets(5));
    expect(
      tester.getSemantics(find.bySemanticsLabel('230 hertz')).value,
      '+5 decibels',
    );
    expect(find.text('Saved for Studio Buds'), findsOneWidget);

    // The 3.6k band sits in the fifth slot (2.4k).
    final rect = tester.getRect(find.bySemanticsLabel('3.6k hertz'));
    await tester.tapAt(Offset(rect.center.dx, rect.bottom - 1));
    expect(moved, [(4, -12)]);
  });
}
