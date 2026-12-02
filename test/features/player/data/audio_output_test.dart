// Where music plays (WI-036): Android's output devices as AudioOutputs and
// the one media goes to. Fictional device names.
// The device API of audio_session 0.2.4 is marked experimental (see
// lib/features/player/data/audio_output_providers.dart).
// ignore_for_file: experimental_member_use
import 'package:audio_session/audio_session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/data/audio_output_providers.dart';
import 'package:offbeat_music/features/player/domain/audio_output.dart';

AudioDevice device(AudioDeviceType type, {String name = 'Device'}) =>
    AudioDevice(
      id: '${type.name}-$name',
      name: name,
      isInput: false,
      isOutput: true,
      type: type,
    );

void main() {
  group('audioOutputOf', () {
    test('speaker, wired, Bluetooth and USB; names only where useful', () {
      expect(
        audioOutputOf(device(AudioDeviceType.builtInSpeaker)),
        AudioOutput.speaker,
      );
      expect(
        audioOutputOf(device(AudioDeviceType.wiredHeadphones)),
        const AudioOutput(AudioOutputKind.wired),
      );
      expect(
        audioOutputOf(device(AudioDeviceType.wiredHeadset)),
        const AudioOutput(AudioOutputKind.wired),
      );
      expect(
        audioOutputOf(
          device(AudioDeviceType.bluetoothA2dp, name: 'Studio Buds'),
        ),
        const AudioOutput(AudioOutputKind.bluetooth, name: 'Studio Buds'),
      );
      expect(
        audioOutputOf(device(AudioDeviceType.bluetoothLe, name: '  ')),
        const AudioOutput(AudioOutputKind.bluetooth),
      );
      expect(
        audioOutputOf(device(AudioDeviceType.usbAudio, name: 'DAC')),
        const AudioOutput(AudioOutputKind.usb, name: 'DAC'),
      );
      expect(
        audioOutputOf(device(AudioDeviceType.hdmi)),
        const AudioOutput(AudioOutputKind.other),
      );
    });

    test('outputs music never goes to are left out', () {
      for (final type in [
        AudioDeviceType.builtInEarpiece,
        AudioDeviceType.telephony,
        AudioDeviceType.bluetoothSco,
        AudioDeviceType.builtInSpeakerSafe,
        AudioDeviceType.remoteSubmix,
        AudioDeviceType.unknown,
      ]) {
        expect(audioOutputOf(device(type)), isNull, reason: type.name);
      }
    });
  });

  group('AudioOutput.choose', () {
    const buds = AudioOutput(AudioOutputKind.bluetooth, name: 'Studio Buds');
    const wired = AudioOutput(AudioOutputKind.wired);
    const usb = AudioOutput(AudioOutputKind.usb, name: 'DAC');
    const hdmi = AudioOutput(AudioOutputKind.other);

    test('Bluetooth, then USB, then wired, then other, then the speaker', () {
      expect(AudioOutput.choose([AudioOutput.speaker, wired, usb, buds]), buds);
      expect(AudioOutput.choose([AudioOutput.speaker, wired, usb]), usb);
      expect(AudioOutput.choose([hdmi, wired, AudioOutput.speaker]), wired);
      expect(AudioOutput.choose([AudioOutput.speaker, hdmi]), hdmi);
      expect(AudioOutput.choose([AudioOutput.speaker]), AudioOutput.speaker);
      expect(AudioOutput.choose([]), AudioOutput.speaker);
    });
  });

  test('route ids: kind, and the name of a Bluetooth or USB device', () {
    expect(AudioOutput.speaker.routeId, 'speaker');
    expect(const AudioOutput(AudioOutputKind.wired).routeId, 'wired');
    expect(
      const AudioOutput(AudioOutputKind.bluetooth, name: 'Studio Buds').routeId,
      'bluetooth:Studio Buds',
    );
    expect(const AudioOutput(AudioOutputKind.bluetooth).routeId, 'bluetooth');
    expect(
      const AudioOutput(AudioOutputKind.usb, name: 'Desk DAC').routeId,
      'usb:Desk DAC',
    );
    expect(const AudioOutput(AudioOutputKind.other).routeId, 'other');
  });
}
