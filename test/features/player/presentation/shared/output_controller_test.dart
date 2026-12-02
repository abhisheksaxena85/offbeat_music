// WI-044 session 1: the Output sheet's rows (S-37) from the outputs
// Android lists, and their words. Session 2: "Choose another device".
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/icons/offbeat_icons.dart';
import 'package:offbeat_music/features/player/data/output_volume_providers.dart';
import 'package:offbeat_music/features/player/domain/audio_output.dart';
import 'package:offbeat_music/features/player/domain/output_switcher.dart';
import 'package:offbeat_music/features/player/presentation/shared/output_controller.dart';
import 'package:offbeat_music/l10n/app_localizations_en.dart';

void main() {
  final l10n = AppLocalizationsEn();
  const buds = AudioOutput(AudioOutputKind.bluetooth, name: 'Studio Buds');
  const wired = AudioOutput(AudioOutputKind.wired);
  const dac = AudioOutput(AudioOutputKind.usb, name: 'Desk DAC');

  group('outputRowsOf', () {
    test('nothing listed yet: the phone, in use', () {
      expect(outputRowsOf(const []), const [
        OutputRow(AudioOutput.speaker, current: true),
      ]);
    });

    test('the speaker first, then the others in Android\'s order; the one '
        'Android plays on is current', () {
      expect(outputRowsOf(const [wired, AudioOutput.speaker, buds]), const [
        OutputRow(AudioOutput.speaker, current: false),
        OutputRow(wired, current: false),
        OutputRow(buds, current: true),
      ]);
      expect(outputRowsOf(const [AudioOutput.speaker, wired]), const [
        OutputRow(AudioOutput.speaker, current: false),
        OutputRow(wired, current: true),
      ]);
    });

    test('each output once (a headset is listed as two devices)', () {
      expect(outputRowsOf(const [wired, wired, AudioOutput.speaker]), const [
        OutputRow(AudioOutput.speaker, current: false),
        OutputRow(wired, current: true),
      ]);
    });

    test('two Bluetooth devices: both shown, the first one current', () {
      const car = AudioOutput(AudioOutputKind.bluetooth, name: 'Car');
      expect(outputRowsOf(const [AudioOutput.speaker, buds, car]), const [
        OutputRow(AudioOutput.speaker, current: false),
        OutputRow(buds, current: true),
        OutputRow(car, current: false),
      ]);
    });
  });

  test('names, kinds and icons', () {
    expect(outputName(l10n, AudioOutput.speaker), 'This phone');
    expect(outputKindText(l10n, AudioOutput.speaker), 'Speaker');
    expect(outputIcon(AudioOutput.speaker), OffbeatIcons.smartphone);

    expect(outputName(l10n, wired), 'Headphones');
    expect(outputKindText(l10n, wired), 'Wired');
    expect(outputIcon(wired), OffbeatIcons.headphones);

    expect(outputName(l10n, buds), 'Studio Buds');
    expect(outputKindText(l10n, buds), 'Bluetooth');
    expect(outputIcon(buds), OffbeatIcons.headphones);
    expect(
      outputName(l10n, const AudioOutput(AudioOutputKind.bluetooth)),
      'Bluetooth device',
    );

    expect(outputName(l10n, dac), 'Desk DAC');
    expect(outputKindText(l10n, dac), 'USB');
    expect(outputIcon(dac), OffbeatIcons.speaker);
    expect(
      outputName(l10n, const AudioOutput(AudioOutputKind.usb)),
      'USB audio',
    );

    const other = AudioOutput(AudioOutputKind.other);
    expect(outputName(l10n, other), 'Other output');
    expect(outputKindText(l10n, other), 'Connected');
    expect(outputIcon(other), OffbeatIcons.speaker);
  });

  group('OutputActions.chooseAnotherDevice', () {
    OutputActions actionsWith(OutputSwitcher switcher) {
      final container = ProviderContainer(
        overrides: [outputSwitcherProvider.overrideWithValue(switcher)],
      );
      addTearDown(container.dispose);
      return container.read(outputActionsProvider);
    }

    test('opens the switcher and answers how', () async {
      final switcher = _Switcher(() async => OutputSwitcherPath.settingsPanel);
      expect(
        await actionsWith(switcher).chooseAnotherDevice(),
        OutputSwitcherPath.settingsPanel,
      );
      expect(switcher.shown, 1);
    });

    test('a phone with no switcher, or an unknown answer: null, no '
        'error', () async {
      expect(
        await actionsWith(
          _Switcher(() => throw PlatformException(code: 'unavailable')),
        ).chooseAnotherDevice(),
        isNull,
      );
      expect(
        await actionsWith(_Switcher(() => throw StateError('not a path')))
            .chooseAnotherDevice(),
        isNull,
      );
    });
  });
}

final class _Switcher implements OutputSwitcher {
  _Switcher(this._answer);

  final Future<OutputSwitcherPath> Function() _answer;
  int shown = 0;

  @override
  Future<OutputSwitcherPath> show() {
    shown++;
    return _answer();
  }
}
