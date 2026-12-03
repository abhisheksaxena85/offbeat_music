// WI-044 session 1: Output (S-37, `B-S37-OutputDevice`), Studio only, in
// the app on fakes (opened from Now Playing's output chip) and alone at
// two phone sizes × two text sizes: the connected outputs with the one in
// use checked, live; no cast targets (Cast is not available in tests, as
// on a phone without it; WI-063's `studio_output_cast_test.dart` has them);
// the phone's media volume;
// Close. Session 2: "Choose another device" opens Android's output switcher.
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/data/audio_output_providers.dart';
import 'package:offbeat_music/features/player/data/output_volume_providers.dart';
import 'package:offbeat_music/features/player/domain/audio_output.dart';
import 'package:offbeat_music/features/player/domain/output_volume.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_page.dart';
import 'package:offbeat_music/features/player/presentation/shared/output_controller.dart';
import 'package:offbeat_music/features/player/presentation/shared/output_sheet.dart';
import 'package:offbeat_music/features/player/presentation/studio/studio_output_view.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../now_playing_app.dart';
import '../now_playing_support.dart';

const _buds = AudioOutput(AudioOutputKind.bluetooth, name: 'Studio Buds');

/// Studio's Now Playing with the Output sheet opened from its output chip.
Future<NowPlayingApp> _open(WidgetTester tester) async {
  useScreen(tester, artboardPhone);
  final app = await NowPlayingApp.launch(tester, AppMode.studio);
  await app.open();
  await tester.tap(find.byKey(const ValueKey('StudioNowPlayingChips.output')));
  await app.settleAll();
  expect(find.byType(OutputSheet), findsOneWidget);
  return app;
}

/// [text] in the sheet (Now Playing's output chip behind may say it too).
Finder _inSheet(String text) =>
    find.descendant(of: find.byType(OutputSheet), matching: find.text(text));

Finder _row(String name) =>
    find.ancestor(of: _inSheet(name), matching: find.byType(OutputDeviceRow));

OutputRow _rowOf(WidgetTester tester, String name) =>
    tester.widget<OutputDeviceRow>(_row(name)).row;

Finder get _slider => find.byType(OutputVolumeSlider);

Finder get _chooseAnother => find.byType(OutputChooseAnotherRow);

void main() {
  testWidgets('the output chip opens the sheet over Now Playing: "Play on", '
      'the phone\'s speaker in use, the volume; no cast targets', (
    tester,
  ) async {
    final app = await _open(tester);
    expect(app.location(), '/x/home/now-playing/output');
    expect(find.text('Play on'), findsOneWidget);
    expect(find.text('This phone'), findsOneWidget);
    expect(find.text('Speaker'), findsOneWidget);
    expect(_rowOf(tester, 'This phone').current, isTrue);
    expect(find.byType(OutputDeviceRow), findsOneWidget);
    for (final cast in ['Cast', 'Wi-Fi speaker', 'Living room']) {
      expect(find.text(cast), findsNothing, reason: cast);
    }
    expect(
      tester.getSemantics(_row('This phone')),
      matchesSemantics(
        label: 'This phone\nSpeaker',
        hasSelectedState: true,
        isSelected: true,
      ),
    );
    expect(
      tester.getSemantics(_slider),
      matchesSemantics(
        label: 'Volume',
        value: '60%',
        increasedValue: '67%',
        decreasedValue: '53%',
        isSlider: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasFocusAction: true,
        hasIncreaseAction: true,
        hasDecreaseAction: true,
      ),
    );
  });

  testWidgets('outputs follow the phone live: headphones connect and the '
      'check moves to them; they go and it moves back', (tester) async {
    final app = await _open(tester);
    app.outputs.set(const [AudioOutput.speaker, _buds]);
    await app.settleAll();
    expect(_inSheet('Studio Buds'), findsOneWidget);
    expect(_inSheet('Bluetooth'), findsOneWidget);
    expect(_rowOf(tester, 'Studio Buds').current, isTrue);
    expect(_rowOf(tester, 'This phone').current, isFalse);
    expect(
      find.descendant(of: _row('Studio Buds'), matching: find.byType(Icon)),
      findsNWidgets(2),
      reason: 'its icon and the check',
    );

    app.outputs.set(const [AudioOutput.speaker]);
    await app.settleAll();
    expect(_inSheet('Studio Buds'), findsNothing);
    expect(_rowOf(tester, 'This phone').current, isTrue);
  });

  testWidgets('volume: a tap sets it, a drag sets it step by step as the '
      'finger moves, screen-reader steps move it by one; the phone\'s '
      'buttons move the slider', (tester) async {
    final app = await _open(tester);
    final box = tester.getRect(_slider);

    await tester.tapAt(box.centerRight - const Offset(1, 0));
    await app.settleAll();
    expect(app.volume.asked, [15]);
    expect(tester.getSemantics(_slider).value, '100%');

    app.volume.asked.clear();
    final drag = await tester.startGesture(
      box.centerRight - const Offset(1, 0),
    );
    for (var i = 1; i <= 5; i++) {
      await drag.moveBy(Offset(-box.width / 10, 0));
      await tester.pump();
    }
    await drag.up();
    await app.settleAll();
    expect(app.volume.asked.length, greaterThan(2), reason: 'live');
    expect(app.volume.asked.last, closeTo(8, 1));
    for (var i = 1; i < app.volume.asked.length; i++) {
      expect(app.volume.asked[i], lessThan(app.volume.asked[i - 1]));
    }

    app.volume.press(9);
    await app.settleAll();
    app.volume.asked.clear();
    void act(SemanticsAction action) {
      final node = tester.getSemantics(_slider);
      node.owner!.performAction(node.id, action);
    }

    act(SemanticsAction.increase);
    await app.settleAll();
    expect(app.volume.asked, [10]);
    act(SemanticsAction.decrease);
    await app.settleAll();
    expect(app.volume.asked, [10, 9]);

    app.volume.press(3);
    await app.settleAll();
    expect(tester.getSemantics(_slider).value, '20%');
  });

  testWidgets('"Choose another device" sits under the outputs, above the '
      'volume, is a button, and opens Android\'s output switcher once a '
      'tap; the sheet stays open under it', (tester) async {
    final app = await _open(tester);
    app.outputs.set(const [AudioOutput.speaker, _buds]);
    await app.settleAll();
    expect(_inSheet('Choose another device'), findsOneWidget);
    final row = tester.getRect(_chooseAnother);
    expect(
      row.top,
      greaterThanOrEqualTo(tester.getRect(_row('Studio Buds')).bottom),
    );
    expect(row.bottom, lessThanOrEqualTo(tester.getRect(_slider).top));
    expect(row.height, greaterThanOrEqualTo(48));
    expect(
      tester.getSemantics(_chooseAnother),
      matchesSemantics(
        label: 'Choose another device',
        isButton: true,
        hasTapAction: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasFocusAction: true,
      ),
    );

    await tester.tap(_chooseAnother);
    await app.settleAll();
    expect(app.switcher.shown, 1);
    expect(find.byType(OutputSheet), findsOneWidget);
    expect(app.location(), '/x/home/now-playing/output');

    // The output chosen there comes back as the phone's outputs change.
    app.outputs.set(const [AudioOutput.speaker]);
    await app.settleAll();
    expect(_rowOf(tester, 'This phone').current, isTrue);
  });

  testWidgets('"Choose another device" on a phone with no switcher: '
      'nothing breaks, the sheet stays', (tester) async {
    final app = await _open(tester);
    app.switcher.fail = true;
    await tester.tap(_chooseAnother);
    await app.settleAll();
    expect(tester.takeException(), isNull);
    expect(app.switcher.shown, 1);
    expect(find.byType(OutputSheet), findsOneWidget);
  });

  testWidgets('Close goes back to Now Playing', (tester) async {
    final app = await _open(tester);
    await tester.tap(find.bySemanticsLabel('Close'));
    await app.settleAll();
    expect(find.byType(OutputSheet), findsNothing);
    expect(find.byType(NowPlayingPage), findsOneWidget);
    expect(app.location(), '/x/home/now-playing');
  });

  testWidgets('the volume is disabled until the phone answers', (tester) async {
    await tester.pumpWidget(
      nowPlayingHost(
        const Align(alignment: Alignment.bottomCenter, child: OutputSheet()),
        overrides: [
          audioOutputsSourceProvider.overrideWithValue(FakeOutputs().stream),
          outputVolumeControlProvider.overrideWithValue(_NeverVolume()),
        ],
      ),
    );
    await tester.pump();
    expect(
      tester.getSemantics(_slider),
      matchesSemantics(label: 'Volume', isSlider: true, hasEnabledState: true),
    );
  });

  for (final size in const [Size(360, 640), Size(430, 932)]) {
    for (final scale in const [1.0, 2.0]) {
      testWidgets('lays out at ${size.width.toInt()} × '
          '${size.height.toInt()}, text × $scale, with long names', (
        tester,
      ) async {
        useScreen(tester, size);
        final outputs = FakeOutputs()
          ..now = const [
            AudioOutput.speaker,
            AudioOutput(AudioOutputKind.wired),
            AudioOutput(
              AudioOutputKind.bluetooth,
              name: 'A rather long Bluetooth headphone name, Mk II',
            ),
            AudioOutput(AudioOutputKind.usb, name: 'Desk DAC'),
          ];
        await tester.pumpWidget(
          nowPlayingHost(
            const Align(
              alignment: Alignment.bottomCenter,
              child: OutputSheet(),
            ),
            size: size,
            textScale: scale,
            overrides: [
              audioOutputsSourceProvider.overrideWithValue(outputs.stream),
              outputVolumeControlProvider.overrideWithValue(FakeOutputVolume()),
            ],
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(OutputDeviceRow), findsNWidgets(4));
        expect(find.text('Play on'), findsOneWidget);
        // Every target at least 48 × 48.
        expect(tester.getSize(_slider).height, greaterThanOrEqualTo(48));
        expect(_inSheet('Choose another device'), findsOneWidget);
        expect(tester.getSize(_chooseAnother).height, greaterThanOrEqualTo(48));
        final close = tester.getSize(find.bySemanticsLabel('Close'));
        expect(close.width, greaterThanOrEqualTo(48));
        expect(close.height, greaterThanOrEqualTo(48));
      });
    }
  }
}

/// A phone that never answers.
final class _NeverVolume implements OutputVolumeControl {
  @override
  Stream<OutputVolume> watch() => const Stream.empty();

  @override
  Future<void> set(int step) async {}
}
